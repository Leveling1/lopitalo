import { type Json } from "./protocol.ts";

type Rpc = (name: string, params: Json) => Promise<Json>;
type Send = (token: string) => Promise<"accepted" | "invalid" | "retry">;

// Aucun nom, identifiant de patient ou de résultat ne passe par Firebase.
export function syncMessage(token: string) {
  return {
    message: {
      fid: token,
      data: { kind: "sync_v1" },
      android: {
        priority: "high",
        ttl: "3600s",
        collapse_key: "lopitalo_sync",
      },
      apns: {
        headers: {
          "apns-push-type": "background",
          "apns-priority": "5",
          "apns-collapse-id": "lopitalo_sync",
        },
        payload: { aps: { "content-available": 1 } },
      },
    },
  };
}

export async function processPush(
  rpc: Rpc,
  device: string,
  nonce: string,
  token: unknown,
  send?: Send,
) {
  if (token === undefined && !send) return;
  const result = await rpc("sync_push", {
    p_device: device,
    p_nonce: nonce,
    p_token: typeof token === "string" ? token : null,
    p_send: !!send,
  });
  if (!send) return;
  const jobs = result.jobs as { id: string; token: string }[];
  await Promise.allSettled(jobs.map(async (job) => {
    const status = await send(job.token);
    if (status !== "retry") {
      await rpc("finish_push", {
        p_job: job.id,
        p_token: job.token,
        p_invalid: status === "invalid",
      });
    }
  }));
}

const encode = (value: string) =>
  btoa(value).replaceAll("+", "-").replaceAll("/", "_").replace(/=+$/, "");
const binary = (bytes: Uint8Array) => String.fromCharCode(...bytes);
const text = new TextEncoder();
const json = (v: Json) => encode(binary(text.encode(JSON.stringify(v))));

// Compte de service uniquement côté serveur. Aucun secret n'est écrit dans les traces.
export function firebaseSender(
  credentials: string,
  http: typeof fetch = fetch,
): Send {
  const config = JSON.parse(credentials);
  const project = config.project_id;
  if (!/^[a-z][a-z0-9-]{4,29}$/.test(project)) {
    throw new Error("Invalid project");
  }
  let cached: Promise<string> | undefined;
  let validUntil = 0;
  async function authorize() {
    const now = Math.floor(Date.now() / 1000);
    const endpoint = "https://oauth2.googleapis.com/token";
    const data = json({ alg: "RS256", typ: "JWT" }) + "." + json({
      iss: config.client_email,
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      aud: endpoint,
      iat: now,
      exp: now + 3600,
    });
    const pem = config.private_key.replace(/-----[^-]+-----|\s/g, "");
    const key = await crypto.subtle.importKey(
      "pkcs8",
      Uint8Array.from(atob(pem), (c) => c.charCodeAt(0)),
      { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
      false,
      ["sign"],
    );
    const sig = await crypto.subtle.sign(
      "RSASSA-PKCS1-v1_5",
      key,
      text.encode(data),
    );
    const response = await http(endpoint, {
      method: "POST",
      signal: AbortSignal.timeout(8000),
      body: new URLSearchParams({
        grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
        assertion: data + "." + encode(binary(new Uint8Array(sig))),
      }),
    });
    if (!response.ok) throw new Error("Authorization failed");
    const auth = await response.json();
    if (!auth.access_token) throw new Error("Missing token");
    validUntil = Date.now() + Math.max(0, Number(auth.expires_in) - 120) * 1000;
    return String(auth.access_token);
  }
  return async (token) => {
    if (!cached || Date.now() >= validUntil) {
      validUntil = Date.now() + 10000;
      cached = authorize().catch((e) => {
        cached = undefined;
        throw e;
      });
    }
    const bearer = await cached;
    const response = await http(
      "https://fcm.googleapis.com/v1/projects/" + project + "/messages:send",
      {
        method: "POST",
        signal: AbortSignal.timeout(8000),
        headers: {
          Authorization: "Bearer " + bearer,
          "Content-Type": "application/json",
        },
        body: JSON.stringify(syncMessage(token)),
      },
    );
    if (response.ok) return "accepted";
    if (response.status === 401) cached = undefined;
    const error = (await response.json()).error;
    return error?.details?.some((d: Json) => d.errorCode === "UNREGISTERED")
      ? "invalid"
      : "retry";
  };
}

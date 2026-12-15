import { firebaseSender, processPush, syncMessage } from "./push.ts";
import type { Json } from "./protocol.ts";
function assert(value: unknown): asserts value {
  if (!value) throw new Error("Échec");
}
Deno.test("aucun transport par défaut et dissociation explicite", async () => {
  const calls: Json[] = [];
  const rpc = (_name: string, params: Json) => {
    calls.push(params);
    return Promise.resolve({ jobs: [] });
  };
  await processPush(rpc, "d", "n", undefined);
  await processPush(rpc, "d", "n", "");
  assert(
    calls.length === 1 && calls[0].p_token === "" && calls[0].p_send === false,
  );
});
Deno.test("seuls les appareils sélectionnés sont ciblés, les erreurs temporaires restent en file", async () => {
  const receipts: Json[] = [];
  const sent: string[] = [];
  await processPush(
    (name, args) => {
      if (name === "sync_push") {
        assert(args.p_token === "source" && args.p_send === true);
        return Promise.resolve({
          jobs: ["a", "b", "c"].map((token) => ({ token, id: token })),
        });
      }
      receipts.push(args);
      return Promise.resolve({});
    },
    "d",
    "n",
    "source",
    (token) => {
      sent.push(token);
      return Promise.resolve(
        token === "a" ? "accepted" : token === "b" ? "invalid" : "retry",
      );
    },
  );
  assert(sent.join() === "a,b,c" && receipts.length === 2);
  assert(receipts[1].p_job === "b" && receipts[1].p_invalid === true);
});
Deno.test("FCM simulé sans réseau : authentification, contenu minimal, jeton périmé", async () => {
  const pair = await crypto.subtle.generateKey(
    {
      name: "RSASSA-PKCS1-v1_5",
      modulusLength: 2048,
      publicExponent: new Uint8Array([1, 0, 1]),
      hash: "SHA-256",
    },
    true,
    ["sign", "verify"],
  );
  const key = await crypto.subtle.exportKey("pkcs8", pair.privateKey);
  let calls = 0;
  const fake = (_url: unknown, init?: RequestInit) => {
    calls++;
    if (calls === 1) {
      return Promise.resolve(
        Response.json({ access_token: "fictif", expires_in: 3600 }),
      );
    }
    const { message } = JSON.parse(String(init?.body));
    assert(message.fid === "cible" && !message.token);
    assert(
      JSON.stringify(message) === JSON.stringify(syncMessage("cible").message),
    );
    assert(
      Object.keys(message.data).length === 1 && message.data.kind === "sync_v1",
    );
    assert(
      !message.notification &&
        message.apns.payload.aps["content-available"] === 1,
    );
    return Promise.resolve(
      calls === 2 ? Response.json({ name: "fictif" }) : Response.json(
        { error: { details: [{ errorCode: "UNREGISTERED" }] } },
        {
          status: 404,
        },
      ),
    );
  };
  const send = firebaseSender(
    JSON.stringify({
      project_id: "fictif",
      client_email: "test@example.invalid",
      private_key: btoa(String.fromCharCode(...new Uint8Array(key))),
    }),
    fake as typeof fetch,
  );
  assert(await send("cible") === "accepted");
  assert(await send("cible") === "invalid");
  assert(calls === 3);
});

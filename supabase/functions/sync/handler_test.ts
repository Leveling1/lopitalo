import { createHandler } from "./handler.ts";
import { bytes, type Json, operation, SyncError } from "./protocol.ts";
function assert(value: unknown, message = "Assertion failed"): asserts value {
  if (!value) throw new Error(message);
}
const b64 = (a: ArrayBuffer) => btoa(String.fromCharCode(...new Uint8Array(a)));
const ids = {
  device: "10000000-0000-0000-0000-000000000001",
  account: "10000000-0000-0000-0000-000000000002",
  tenant: "10000000-0000-0000-0000-000000000003",
  op: "10000000-0000-0000-0000-000000000004",
  row: "10000000-0000-0000-0000-000000000005",
};
async function fixture() {
  const key = await crypto.subtle.generateKey("Ed25519", true, [
    "sign",
    "verify",
  ]) as CryptoKeyPair;
  const pub = b64(await crypto.subtle.exportKey("raw", key.publicKey));
  const sign = async (data: Uint8Array<ArrayBuffer>) =>
    b64(await crypto.subtle.sign("Ed25519", key.privateKey, data));
  const op: Json = {
    id: ids.op,
    establishment_id: ids.tenant,
    device_id: ids.device,
    account_id: ids.account,
    table: "vital_values",
    row_id: ids.row,
    action: "insert",
    hlc: `001700000000000-0001-${ids.device}`,
    changes: { number_value: 1.0 },
    changes_json: '{"number_value":1.0}',
    schema_version: 3,
  };
  op.signature = await sign(
    bytes([
      op.id,
      op.establishment_id,
      op.hlc,
      op.device_id,
      op.account_id,
      op.table,
      op.row_id,
      op.action,
      op.changes_json,
      op.schema_version,
    ]),
  );
  const request = async (
    overrides: Json = {},
    envelopeOverrides: Json = {},
  ) => {
    const payload = JSON.stringify({
      protocol_version: 1,
      device_id: ids.device,
      account_id: ids.account,
      establishment_id: ids.tenant,
      cursor: null,
      limit: 100,
      operations: [op],
      ...overrides,
    });
    const timestamp = new Date().toISOString();
    const nonce = crypto.randomUUID();
    return new Request("https://example.invalid/sync", {
      method: "POST",
      body: JSON.stringify({
        payload,
        timestamp,
        nonce,
        public_key: pub,
        signature: await sign(bytes([payload, timestamp, nonce])),
        ...envelopeOverrides,
      }),
    });
  };
  const calls: string[] = [];
  const registrations: unknown[] = [];
  const handler = createHandler({
    afterExchange: (_device, _nonce, token) => registrations.push(token),
    owner: async () => null,
    rpc: async (name, params) => {
      calls.push(name);
      if (name === "sync_identity") {
        return {
          establishment_id: ids.tenant,
          account_id: ids.account,
          devices: [{
            id: ids.device,
            account_id: ids.account,
            public_key: pub,
          }],
        };
      }
      return {
        protocol_version: 1,
        cursor: "1",
        acknowledged_ids: [ids.op],
        received: params.p_operations,
      };
    },
  });
  return { key, pub, sign, op, request, handler, calls, registrations };
}
Deno.test("signature compatible avec le JSON Dart des nombres décimaux", async () => {
  const f = await fixture();
  await operation(f.op, f.pub);
  const response = await f.handler(await f.request());
  assert(response.status === 200);
  assert(f.calls.join(",") === "sync_identity,sync_exchange");
});
Deno.test("enveloppe altérée refusée avant tout accès base", async () => {
  const f = await fixture();
  const response = await f.handler(await f.request({}, { payload: "{}" }));
  assert(response.status === 403);
  assert(f.calls.length === 0);
});
Deno.test("opération falsifiée refusée sans appel de matérialisation", async () => {
  const f = await fixture();
  f.op.changes = { number_value: 99 };
  const response = await f.handler(await f.request());
  assert(response.status === 422);
  assert(!f.calls.includes("sync_exchange"));
});
Deno.test("signature de modification invalide refusée", async () => {
  const f = await fixture();
  f.op.signature = b64(new Uint8Array(64).buffer);
  const response = await f.handler(await f.request());
  assert(response.status === 403);
  assert(!f.calls.includes("sync_exchange"));
});
Deno.test("établissement falsifié refusé", async () => {
  const f = await fixture();
  const response = await f.handler(
    await f.request({ establishment_id: crypto.randomUUID() }),
  );
  assert(response.status === 403);
  assert(!f.calls.includes("sync_exchange"));
});
Deno.test("enveloppe expirée et taille excessive refusées", async () => {
  const f = await fixture();
  assert(
    (await f.handler(
      await f.request({}, { timestamp: "2000-01-01T00:00:00Z" }),
    )).status === 400,
  );
  assert(
    (await f.handler(
      new Request("https://example.invalid", {
        method: "POST",
        body: "x".repeat(524289),
      }),
    )).status === 413,
  );
  assert(f.calls.length === 0);
});
Deno.test("erreurs serveur expurgées des détails SQL et cliniques", async () => {
  const f = await fixture();
  const handler = createHandler({
    owner: async () => null,
    rpc: () => {
      throw new Error("secret clinique fictif");
    },
  });
  const response = await handler(await f.request());
  assert(response.status === 503);
  assert(!(await response.text()).includes("secret"));
  const refused = createHandler({
    owner: async () => null,
    rpc: () => {
      throw new SyncError(403, "access_denied");
    },
  });
  assert((await refused(await f.request())).status === 403);
});
Deno.test("auteur absent du registre refusé", async () => {
  const f = await fixture();
  f.op.device_id = crypto.randomUUID();
  const response = await f.handler(await f.request());
  assert(response.status === 403);
  assert(!f.calls.includes("sync_exchange"));
});

Deno.test("enrôlement local transmis hors de la première page du journal", async () => {
  const owner = await fixture();
  const clientId = crypto.randomUUID();
  const clientKey = await crypto.subtle.generateKey("Ed25519", true, [
    "sign",
    "verify",
  ]) as CryptoKeyPair;
  const clientPub = b64(
    await crypto.subtle.exportKey("raw", clientKey.publicKey),
  );
  const changes = {
    account_id: ids.account,
    public_key: clientPub,
    platform: "android",
  };
  const proof: Json = {
    ...owner.op,
    table: "devices",
    row_id: clientId,
    changes,
    changes_json: JSON.stringify(changes),
  };
  proof.signature = await owner.sign(
    bytes([
      proof.id,
      proof.establishment_id,
      proof.hlc,
      proof.device_id,
      proof.account_id,
      proof.table,
      proof.row_id,
      proof.action,
      proof.changes_json,
      proof.schema_version,
    ]),
  );
  const payload = JSON.stringify({
    protocol_version: 1,
    device_id: clientId,
    account_id: ids.account,
    establishment_id: ids.tenant,
    cursor: null,
    limit: 100,
    operations: [],
    enrollment: proof,
  });
  const timestamp = new Date().toISOString();
  const nonce = crypto.randomUUID();
  const signature = b64(
    await crypto.subtle.sign(
      "Ed25519",
      clientKey.privateKey,
      bytes([payload, timestamp, nonce]),
    ),
  );
  const calls: string[] = [];
  const handler = createHandler({
    owner: async () => null,
    rpc: async (name, params) => {
      calls.push(name);
      if (name === "sync_enrollment_key") return { public_key: owner.pub };
      if (name === "sync_identity") {
        if (!params.p_enrollment) throw new SyncError(403, "Enrollment needed");
        assert((params.p_enrollment as Json).row_id === clientId);
        return {
          establishment_id: ids.tenant,
          account_id: ids.account,
          devices: [],
        };
      }
      return { cursor: "1" };
    },
  });
  const response = await handler(
    new Request("https://example.invalid/sync", {
      method: "POST",
      body: JSON.stringify({
        payload,
        timestamp,
        nonce,
        signature,
        public_key: clientPub,
      }),
    }),
  );
  assert(response.status === 200);
  assert(
    calls.join(",") ===
      "sync_identity,sync_enrollment_key,sync_identity,sync_exchange",
  );
});
Deno.test("un appareil déjà enregistré ne dépend plus de son ancien reçu", async () => {
  const f = await fixture();
  const response = await f.handler(
    await f.request({ enrollment: { ancien_recu: true } }),
  );
  assert(response.status === 200);
  assert(!f.calls.includes("sync_enrollment_key"));
});

Deno.test("le jeton doit être dans la charge signée et ne revient pas dans la réponse", async () => {
  const f = await fixture();
  const response = await f.handler(
    await f.request({ push_token: "jeton-fictif" }, { push_token: "intrus" }),
  );
  assert(response.status === 200 && f.registrations.join() === "jeton-fictif");
  assert(!(await response.text()).includes("jeton-fictif"));
  const invalid = await f.handler(
    await f.request({ push_token: "modifié" }, { signature: "invalide" }),
  );
  assert(invalid.status !== 200 && f.registrations.length === 1);
});

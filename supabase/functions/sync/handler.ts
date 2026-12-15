import {
  bytes,
  identifier,
  type Json,
  object,
  operation,
  SyncError,
  verify,
} from "./protocol.ts";
export interface SyncServices {
  rpc(name: string, params: Json): Promise<Json>;
  owner(authorization: string | null): Promise<string | null>;
  now?: () => number;
  afterExchange?: (device: string, nonce: string, token: unknown) => void;
}
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization,apikey,content-type,x-client-info",
  "Access-Control-Allow-Methods": "POST,OPTIONS",
};
export function createHandler(services: SyncServices) {
  return async (request: Request): Promise<Response> => {
    const reply = (value: unknown, status = 200) =>
      Response.json(value, { status, headers: cors });
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: cors });
    }
    if (request.method !== "POST") {
      return reply({ error: "method_not_allowed" }, 405);
    }
    try {
      // Lecture bornée, même sans Content-Length (requête chunked).
      const reader = request.body?.getReader();
      if (!reader) throw new SyncError(400, "Missing body");
      const chunks: Uint8Array[] = [];
      let size = 0;
      try {
        for (;;) {
          const { value, done } = await reader.read();
          if (done) break;
          size += value.byteLength;
          if (size > 524288) {
            await reader.cancel();
            throw new SyncError(413, "Batch too large");
          }
          chunks.push(value);
        }
      } finally {
        reader.releaseLock();
      }
      const raw = new Uint8Array(size);
      let offset = 0;
      for (const chunk of chunks) {
        raw.set(chunk, offset);
        offset += chunk.length;
      }
      const envelope = object(JSON.parse(new TextDecoder().decode(raw)));
      if (
        typeof envelope.payload !== "string" ||
        typeof envelope.timestamp !== "string" ||
        !Number.isFinite(Date.parse(envelope.timestamp)) ||
        Math.abs(
            (services.now?.() ?? Date.now()) - Date.parse(envelope.timestamp),
          ) > 300000
      ) {
        throw new SyncError(400, "Expired envelope");
      }
      const nonce = identifier(envelope.nonce);
      await verify(
        bytes([envelope.payload, envelope.timestamp, nonce]),
        envelope.signature,
        envelope.public_key,
      );
      const payload = object(JSON.parse(envelope.payload));
      const device = identifier(payload.device_id);
      const account = identifier(payload.account_id);
      const tenant = identifier(payload.establishment_id);
      if (
        payload.protocol_version !== 1 || !Array.isArray(payload.operations) ||
        payload.operations.length > 100 ||
        !Number.isInteger(payload.limit) || Number(payload.limit) < 1 ||
        Number(payload.limit) > 100 ||
        (payload.cursor !== null &&
          (typeof payload.cursor !== "string" ||
            !/^[0-9]{1,19}$/.test(payload.cursor)))
      ) {
        throw new SyncError(400, "Invalid protocol");
      }
      const enrollment = payload.enrollment
        ? object(payload.enrollment)
        : payload.operations.map(object).find((op) =>
          op.table === "devices" && op.action === "insert" &&
          op.row_id === device && op.device_id !== device &&
          object(op.changes).account_id === account &&
          object(op.changes).public_key === envelope.public_key
        );
      const identityParams = {
        p_device_id: device,
        p_account_id: account,
        p_public_key: envelope.public_key,
        p_owner_uid: await services.owner(request.headers.get("authorization")),
        p_claim_id: envelope.claim_id ? identifier(envelope.claim_id) : null,
        p_enrollment: null as Json | null,
      };
      let identity: Json;
      try {
        identity = await services.rpc("sync_identity", identityParams);
      } catch (error) {
        if (
          !(error instanceof SyncError) || error.status !== 403 || !enrollment
        ) throw error;
        const author = await services.rpc("sync_enrollment_key", {
          p_device_id: identifier(enrollment.device_id),
        });
        if (!author?.public_key) {
          throw new SyncError(403, "Unknown enrollment author");
        }
        await operation(enrollment, author.public_key);
        identity = await services.rpc("sync_identity", {
          ...identityParams,
          p_enrollment: enrollment,
        });
      }
      if (
        identity.establishment_id !== tenant || identity.account_id !== account
      ) throw new SyncError(403, "Tenant mismatch");
      const known = new Map((identity.devices as Json[]).map((d) => [d.id, d]));
      for (const value of payload.operations) {
        const op = object(value);
        const author = known.get(op.device_id);
        if (
          !author || author.account_id !== op.account_id ||
          op.establishment_id !== tenant
        ) throw new SyncError(403, "Unknown author");
        await operation(op, author.public_key);
        // Une clé enrôlée par une opération déjà vérifiée peut signer la suite
        // du lot. PostgreSQL contrôle ensuite les droits de cet enrôlement.
        if (op.table === "devices" && op.action === "insert") {
          const changes = object(op.changes);
          if (
            known.has(op.row_id) &&
            known.get(op.row_id)!.public_key !== changes.public_key
          ) throw new SyncError(403, "Immutable key");
          known.set(op.row_id, {
            id: op.row_id,
            account_id: changes.account_id,
            public_key: changes.public_key,
          });
        }
      }
      const page = await services.rpc("sync_exchange", {
        p_device_id: device,
        p_nonce: nonce,
        p_cursor: payload.cursor,
        p_operations: payload.operations,
        p_limit: payload.limit,
      });
      // L'identité et le nonce ont été vérifiés. Ne jamais renvoyer les jetons.
      try {
        services.afterExchange?.(device, nonce, payload.push_token);
      } catch {
        // Une panne de notification ne doit pas invalider la synchronisation.
      }
      return reply(page);
    } catch (error) {
      if (error instanceof SyncError) {
        return reply({ error: error.message }, error.status);
      }
      if (error instanceof SyntaxError || error instanceof TypeError) {
        return reply({ error: "invalid_payload" }, 400);
      }
      // Ne jamais renvoyer ni journaliser de donnée clinique, clé ou SQL.
      return reply({ error: "sync_unavailable" }, 503);
    }
  };
}

// Protocole Lopitalo v1 : aucune dépendance à Supabase dans la validation.
export type Json = Record<string, unknown>;
export class SyncError extends Error {
  constructor(public status: number, message: string) {
    super(message);
  }
}
const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
const encoder = new TextEncoder();
export const bytes = (value: unknown) => encoder.encode(JSON.stringify(value));
export function object(value: unknown): Json {
  if (!value || typeof value !== "object" || Array.isArray(value)) {
    throw new SyncError(400, "Invalid object");
  }
  return value as Json;
}
export function identifier(value: unknown): string {
  if (typeof value !== "string" || !uuid.test(value)) {
    throw new SyncError(400, "Invalid identifier");
  }
  return value;
}
export function base64(
  value: unknown,
  length: number,
): Uint8Array<ArrayBuffer> {
  try {
    if (typeof value !== "string" || value.length > 128) throw new Error();
    const result = Uint8Array.from(atob(value), (c) => c.charCodeAt(0));
    if (result.length !== length) throw new Error();
    return result;
  } catch {
    throw new SyncError(400, "Invalid signature encoding");
  }
}
export async function verify(
  data: Uint8Array<ArrayBuffer>,
  signature: unknown,
  publicKey: unknown,
) {
  const key = await crypto.subtle.importKey(
    "raw",
    base64(publicKey, 32),
    "Ed25519",
    false,
    ["verify"],
  );
  if (
    !await crypto.subtle.verify("Ed25519", key, base64(signature, 64), data)
  ) throw new SyncError(403, "Invalid signature");
}
export async function operation(op: Json, publicKey: unknown) {
  identifier(op.id);
  identifier(op.row_id);
  identifier(op.device_id);
  identifier(op.account_id);
  identifier(op.establishment_id);
  if (
    !Number.isInteger(op.schema_version) || Number(op.schema_version) < 1 ||
    Number(op.schema_version) > 3 ||
    typeof op.table !== "string" || typeof op.hlc !== "string" ||
    !["insert", "update", "delete"].includes(String(op.action))
  ) throw new SyncError(422, "Invalid operation");
  const canonical = op.changes_json;
  if (typeof canonical !== "string" || canonical.length > 262144) {
    throw new SyncError(422, "Missing canonical changes");
  }
  const changes = object(JSON.parse(canonical));
  // Le JSON canonique original conserve aussi les doubles Dart (1.0).
  const normalize = (value: unknown): unknown =>
    Array.isArray(value)
      ? value.map(normalize)
      : value && typeof value === "object"
      ? Object.fromEntries(
        Object.entries(value).sort(([a], [b]) => a.localeCompare(b)).map((
          [k, v],
        ) => [k, normalize(v)]),
      )
      : value;
  if (
    JSON.stringify(normalize(changes)) !== JSON.stringify(normalize(op.changes))
  ) throw new SyncError(422, "Changed canonical payload");
  await verify(
    bytes([
      op.id,
      op.establishment_id,
      op.hlc,
      op.device_id,
      op.account_id,
      op.table,
      op.row_id,
      op.action,
      canonical,
      op.schema_version,
    ]),
    op.signature,
    publicKey,
  );
}

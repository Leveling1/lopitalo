import { createHandler } from "./handler.ts";
import { type Json, SyncError } from "./protocol.ts";

// Les secrets restent exclusivement dans l'environnement serveur.
const url = Deno.env.get("SUPABASE_URL")!;
const secret = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const handler = createHandler({
  async rpc(name: string, params: Json) {
    const response = await fetch(`${url}/rest/v1/rpc/${name}`, {
      method: "POST",
      headers: {
        apikey: secret,
        Authorization: `Bearer ${secret}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(params),
    });
    if (!response.ok) {
      const error = await response.json();
      if (error.code === "42501") throw new SyncError(403, "access_denied");
      if (["23505", "23503", "23514", "22023", "22P02"].includes(error.code)) {
        throw new SyncError(422, "batch_refused");
      }
      throw new SyncError(503, "server_unavailable");
    }
    return await response.json();
  },
  async owner(authorization: string | null) {
    if (!authorization?.startsWith("Bearer ")) return null;
    const response = await fetch(`${url}/auth/v1/user`, {
      headers: { apikey: secret, Authorization: authorization },
    });
    if (!response.ok) return null;
    const user = await response.json();
    return user.email_confirmed_at && !user.is_anonymous ? user.id : null;
  },
});
Deno.serve(handler);

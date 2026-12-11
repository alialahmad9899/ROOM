// Supabase Edge Function "turn" (2026-11-25): short-lived relay (TURN)
// passwords for in-app calls, so a call connects even on strict networks.
// Cloudflare Realtime TURN, free tier (owner opens the free account).
//
// Secrets (Supabase > Edge Functions > Secrets, typed by the owner):
//   CF_TURN_KEY_ID      the TURN key id from the Cloudflare dashboard
//   CF_TURN_API_TOKEN   that key's API token
// Without them it answers { iceServers: [] } and the app uses only the
// public STUN helpers (as before). Only signed-in users.
// The relay passes encrypted voice only; it never sees the content.
//
// Full check 2026-11-26: "Verify JWT" at the gateway let a visitor through
// with only the public sb_publishable_ key (POST with apikey header ->
// 200). With the Cloudflare secrets set, anyone could then draw relay
// passwords from the owner's free quota. So the function checks the
// sign-in itself (auth.getUser), like delete-account.
import { createClient } from 'npm:@supabase/supabase-js@2';

type Ice = { urls: string | string[]; username?: string; credential?: string };

function serverKey(): string {
  try {
    const keys = JSON.parse(Deno.env.get('SUPABASE_SECRET_KEYS') ?? '{}');
    const k = keys.default ?? Object.values(keys)[0];
    if (typeof k === 'string' && k) return k;
  } catch (_) { /* fall back */ }
  return Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response(null, {
      headers: {
        'access-control-allow-origin': '*',
        'access-control-allow-headers': 'authorization, x-client-info, apikey, content-type',
      },
    });
  }
  const headers = { 'content-type': 'application/json', 'access-control-allow-origin': '*' };
  const jwt = (req.headers.get('authorization') ?? '').replace(/^Bearer\s+/i, '');
  if (!jwt) return new Response('not signed in', { status: 401, headers });
  const { data: u, error } = await createClient(Deno.env.get('SUPABASE_URL')!, serverKey()).auth.getUser(jwt);
  if (error || !u?.user) return new Response('not signed in', { status: 401, headers });
  const keyId = Deno.env.get('CF_TURN_KEY_ID');
  const token = Deno.env.get('CF_TURN_API_TOKEN');
  if (!keyId || !token) return new Response(JSON.stringify({ iceServers: [] }), { headers });
  try {
    const res = await fetch(
      `https://rtc.live.cloudflare.com/v1/turn/keys/${keyId}/credentials/generate-ice-servers`,
      {
        method: 'POST',
        headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json' },
        body: JSON.stringify({ ttl: 4 * 3600 }), // longer than any call
      },
    );
    if (!res.ok) return new Response(JSON.stringify({ iceServers: [] }), { headers });
    const j = await res.json();
    // Newer answer: { iceServers: [...] }; older: { iceServers: {...} }.
    const list: Ice[] = Array.isArray(j.iceServers) ? j.iceServers : j.iceServers ? [j.iceServers] : [];
    return new Response(JSON.stringify({ iceServers: list }), { headers });
  } catch (_) {
    return new Response(JSON.stringify({ iceServers: [] }), { headers });
  }
});

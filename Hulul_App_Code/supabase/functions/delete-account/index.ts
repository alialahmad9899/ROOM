// Supabase Edge Function "delete-account" (2026-11-24): a client deletes
// their own account from inside the app (Google Play + Apple rule).
// Verify JWT: OFF in the dashboard (the legacy check rejects new tokens);
// the function checks the sign-in itself (auth.getUser) -> 401 otherwise.
// Deletes: their files in storage, then the auth user; every table row that
// belongs to them goes with it (ON DELETE CASCADE from profiles).
// Staff and admins cannot delete themselves here (office access must be
// removed by the owner on purpose).
import { createClient } from 'npm:@supabase/supabase-js@2';

function serverKey(): string {
  try {
    const keys = JSON.parse(Deno.env.get('SUPABASE_SECRET_KEYS') ?? '{}');
    const k = keys.default ?? Object.values(keys)[0];
    if (typeof k === 'string' && k) return k;
  } catch (_) { /* fall back */ }
  return Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
}

const cors = {
  'access-control-allow-origin': '*',
  'access-control-allow-headers': 'authorization, x-client-info, apikey, content-type',
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  const admin = createClient(Deno.env.get('SUPABASE_URL')!, serverKey());
  const jwt = (req.headers.get('authorization') ?? '').replace(/^Bearer\s+/i, '');
  const { data: u, error } = await admin.auth.getUser(jwt);
  if (error || !u?.user) return new Response('not signed in', { status: 401, headers: cors });
  const uid = u.user.id;

  const { data: me } = await admin.from('profiles').select('role').eq('id', uid).maybeSingle();
  if (me && me.role !== 'client') {
    return new Response('office accounts are removed by the owner', { status: 403, headers: cors });
  }

  // Files first (storage does not cascade): everything in their folder.
  const { data: rows } = await admin.from('files').select('path').eq('user_id', uid);
  const paths = new Set((rows ?? []).map((r) => r.path as string));
  // Also files in their folder without a row (upload done, row insert failed).
  for (let off = 0; ; off += 100) {
    const { data: objs } = await admin.storage.from('files').list(uid, { limit: 100, offset: off });
    if (!objs?.length) break;
    for (const o of objs) paths.add(`${uid}/${o.name}`);
    if (objs.length < 100) break;
  }
  const all = [...paths];
  for (let i = 0; i < all.length; i += 100) {
    await admin.storage.from('files').remove(all.slice(i, i + 100));
  }

  const { error: delErr } = await admin.auth.admin.deleteUser(uid);
  if (delErr) return new Response('delete failed', { status: 500, headers: cors });
  return Response.json({ deleted: true }, { headers: cors });
});

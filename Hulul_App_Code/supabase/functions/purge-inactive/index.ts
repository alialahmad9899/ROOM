// Supabase Edge Function "purge-inactive" (2026-11-26): monthly, called by
// pg_cron (migration 0027) with the x-hook secret (same PUSH_HOOK_SECRET as
// push). Verify JWT: OFF (no user calls it; x-hook guards it).
// 1) inactive_warn(): notice line in the client's chat (push goes out by the
//    normal messages trigger). 2) inactive_due(): delete files + account,
//    the same way as delete-account. Clients only.
import { createClient } from 'npm:@supabase/supabase-js@2';

function serverKey(): string {
  try {
    const keys = JSON.parse(Deno.env.get('SUPABASE_SECRET_KEYS') ?? '{}');
    const k = keys.default ?? Object.values(keys)[0];
    if (typeof k === 'string' && k) return k;
  } catch (_) { /* fall back */ }
  return Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
}

Deno.serve(async (req) => {
  const secret = Deno.env.get('PUSH_HOOK_SECRET');
  if (!secret || req.headers.get('x-hook') !== secret) {
    return new Response('forbidden', { status: 403 });
  }
  const db = createClient(Deno.env.get('SUPABASE_URL')!, serverKey());

  const { data: warned, error: wErr } = await db.rpc('inactive_warn');
  if (wErr) return new Response('warn failed', { status: 500 });

  const { data: due, error: dErr } = await db.rpc('inactive_due');
  if (dErr) return new Response('due failed', { status: 500 });

  let deleted = 0;
  for (const row of (due ?? []) as unknown[]) {
    const uid = typeof row === 'string' ? row : (row as Record<string, string>).inactive_due;
    if (!uid) continue;
    const { data: me } = await db.from('profiles').select('role').eq('id', uid).maybeSingle();
    if (!me || me.role !== 'client') continue;
    const { data: rows } = await db.from('files').select('path').eq('user_id', uid);
    const paths = new Set((rows ?? []).map((r) => r.path as string));
    // Also files in their folder without a row (upload done, row insert failed).
    for (let off = 0; ; off += 100) {
      const { data: objs } = await db.storage.from('files').list(uid, { limit: 100, offset: off });
      if (!objs?.length) break;
      for (const o of objs) paths.add(`${uid}/${o.name}`);
      if (objs.length < 100) break;
    }
    const all = [...paths];
    for (let i = 0; i < all.length; i += 100) {
      await db.storage.from('files').remove(all.slice(i, i + 100));
    }
    const { error } = await db.auth.admin.deleteUser(uid);
    if (!error) deleted++;
  }
  return Response.json({ warned, deleted });
});

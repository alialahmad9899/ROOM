// Round 20: why staff could not download shared profile files (0035) and
// that 0042 fixes it. Needs @electric-sql/pglite (C:\VideoLab\TOOLS_SEC).
// Run: node --experimental-default-type=module ... or copy next to node_modules.
import { PGlite } from '@electric-sql/pglite';
import fs from 'node:fs';
const mig = (f) => fs.readFileSync(new URL(`../migrations/${f}`, import.meta.url), 'utf8');
const db = new PGlite();
await db.exec(`
create role authenticated nologin; create role anon nologin;
create schema auth; create table auth.users (id uuid primary key);
create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
create schema storage;
create table storage.objects (id uuid default gen_random_uuid(), bucket_id text, name text);
alter table storage.objects enable row level security;
create function storage.foldername(name text) returns text[] language sql as $$ select string_to_array(name, '/') $$;
create function storage.filename(name text) returns text language sql as $$ select (string_to_array(name, '/'))[array_length(string_to_array(name, '/'), 1)] $$;
create table public.profiles (id uuid primary key, role text);
create function public.is_staff() returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role in ('staff','admin')); $$;
create table public.profile_shares (client_id uuid primary key, data jsonb default '[]');
alter table public.profile_shares enable row level security;
create policy own_read on public.profile_shares for select using (client_id = auth.uid());
alter table public.profiles enable row level security;
create policy pr on public.profiles for select using (id = auth.uid());
grant usage on schema public, storage, auth to authenticated;
grant select on all tables in schema public to authenticated; grant select on storage.objects to authenticated;
grant execute on all functions in schema public to authenticated;
insert into auth.users values ('11111111-1111-1111-1111-111111111111'), ('22222222-2222-2222-2222-222222222222');
insert into public.profiles values ('11111111-1111-1111-1111-111111111111','client'), ('22222222-2222-2222-2222-222222222222','staff');
insert into public.profile_shares (client_id) values ('11111111-1111-1111-1111-111111111111');
insert into storage.objects (bucket_id, name) values ('files','11111111-1111-1111-1111-111111111111/profile-abc-passport.jpg');
`);
// the policy of 0035 only (the part under test)
const p35 = mig('0035_profile_share.sql');
const pol35 = p35.slice(p35.indexOf('drop policy if exists files_read_profile'));
await db.exec(pol35);
async function count(uid) {
  await db.exec(`set role authenticated; select set_config('request.jwt.claim.sub','${uid}',false);`);
  const r = await db.query(`select count(*)::int n from storage.objects`);
  await db.exec('reset role');
  return r.rows[0].n;
}
const staff = '22222222-2222-2222-2222-222222222222', client = '11111111-1111-1111-1111-111111111111';
const before = await count(staff);
await db.exec(mig('0042_profile_files_staff_read.sql'));
await db.exec(mig('0042_profile_files_staff_read.sql')); // twice = idempotent
const after = await count(staff);
console.log(JSON.stringify({ staffSeesFileBefore0042: before, staffSeesFileAfter0042: after }));
if (before !== 0 || after !== 1) { console.log('FAIL'); process.exit(1); }
// share switched off -> staff sees nothing
await db.exec(`delete from public.profile_shares`);
if ((await count(staff)) !== 0) { console.log('FAIL off'); process.exit(1); }
console.log('PASS');

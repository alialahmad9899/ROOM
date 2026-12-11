-- 0035 (owner 2026-12-06): "خلّي المكتب يشوف ملفي".
-- The wallet (numbers + papers) stays on the phone. When the client turns the
-- switch on, the app keeps ONE copy for the Hulul office here: text lines in
-- public.profile_shares, photos/PDFs in bucket "files" as
-- <client id>/profile-<...> (top folder = client, so delete-account and the
-- client's own delete policy cover them). Switch off = the app deletes the row
-- and the files.
-- Staff never read the table directly: office_open_profile() checks the role,
-- writes a line into public.profile_access_log and returns the copy. The
-- client sees that log. Staff may read the profile files only while the
-- switch is on.
-- Re-runnable.

create table if not exists public.profile_shares (
  client_id uuid primary key references auth.users (id) on delete cascade,
  data jsonb not null default '[]'::jsonb,   -- [{person, text}]
  files jsonb not null default '[]'::jsonb,  -- [{path, name, person, doc}]
  updated_at timestamptz not null default now()
);
alter table public.profile_shares enable row level security;

drop policy if exists own_read on public.profile_shares;
drop policy if exists own_add on public.profile_shares;
drop policy if exists own_change on public.profile_shares;
drop policy if exists own_remove on public.profile_shares;
create policy own_read on public.profile_shares for select using (client_id = auth.uid());
create policy own_add on public.profile_shares for insert with check (client_id = auth.uid());
create policy own_change on public.profile_shares for update
  using (client_id = auth.uid()) with check (client_id = auth.uid());
create policy own_remove on public.profile_shares for delete using (client_id = auth.uid());

create table if not exists public.profile_access_log (
  id bigint generated always as identity primary key,
  client_id uuid not null references auth.users (id) on delete cascade,
  staff_id uuid references auth.users (id) on delete set null,
  staff_name text not null default '',
  at timestamptz not null default now()
);
create index if not exists profile_access_log_client on public.profile_access_log (client_id, at desc);
alter table public.profile_access_log enable row level security;
drop policy if exists own_log on public.profile_access_log;
create policy own_log on public.profile_access_log for select using (client_id = auth.uid());
-- No insert/update/delete policies: only office_open_profile() writes.

-- Office: open a client's shared file (logged). Null when the switch is off.
create or replace function public.office_open_profile(p_client uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare r public.profile_shares;
begin
  if not public.is_staff() then raise exception 'not allowed'; end if;
  select * into r from public.profile_shares where client_id = p_client;
  if not found then return null; end if;
  insert into public.profile_access_log (client_id, staff_id, staff_name)
  values (p_client, auth.uid(),
          coalesce((select name from public.profiles where id = auth.uid()), ''));
  return jsonb_build_object('data', r.data, 'files', r.files, 'updated_at', r.updated_at);
end $$;
revoke all on function public.office_open_profile(uuid) from public, anon;
grant execute on function public.office_open_profile(uuid) to authenticated;

-- Office: which clients share their file (no content, no log line).
create or replace function public.office_profile_flags(p_clients uuid[]) returns setof uuid
language sql stable security definer set search_path = public as $$
  select client_id from public.profile_shares
   where public.is_staff() and client_id = any (p_clients);
$$;
revoke all on function public.office_profile_flags(uuid[]) from public, anon;
grant execute on function public.office_profile_flags(uuid[]) to authenticated;

-- Profile files: staff may read them only while the switch is on.
drop policy if exists files_read_profile on storage.objects;
create policy files_read_profile on storage.objects for select using (
  bucket_id = 'files'
  and storage.filename(name) like 'profile-%'
  and public.is_staff()
  and exists (select 1 from public.profile_shares p
              where p.client_id::text = (storage.foldername(name))[1]));

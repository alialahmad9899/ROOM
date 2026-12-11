-- 0042 (owner round 20, 2026-12-11): NOT APPLIED. Run in the Supabase SQL editor.
-- Admin app: opening a client's shared papers (passport ...) failed with
-- "ما زبط، تأكد من الانترنت" although the internet works.
--
-- CAUSE: policy files_read_profile (0035) checks
--   exists (select 1 from public.profile_shares p where p.client_id::text = <folder>)
-- inside the storage policy. That sub-select runs with the CALLER's rights,
-- and public.profile_shares has only own_read (client_id = auth.uid()) - staff
-- never read the table directly (office_open_profile() is security definer).
-- So for staff the EXISTS is always false, the policy never allows, and the
-- download answers "Object not found" (400/404). Fix: ask through a small
-- security-definer function (same pattern as is_staff()).
-- Re-runnable.

create or replace function public.profile_share_is_on(p_client text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profile_shares p where p.client_id::text = p_client);
$$;
revoke all on function public.profile_share_is_on(text) from public, anon;
grant execute on function public.profile_share_is_on(text) to authenticated;

drop policy if exists files_read_profile on storage.objects;
create policy files_read_profile on storage.objects for select using (
  bucket_id = 'files'
  and storage.filename(name) like 'profile-%'
  and public.is_staff()
  and public.profile_share_is_on((storage.foldername(name))[1]));

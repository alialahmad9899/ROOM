-- 0007 (2026-11-24): the first admin could not be set. keep_role() blocked
-- EVERY role change without a staff login, also the owner's own update in
-- the Supabase SQL editor (role postgres, no auth.uid()). Now only requests
-- from the app (roles anon / authenticated) are checked; the dashboard and
-- the service role may set roles. Clients still cannot change their role.
create or replace function public.keep_role() returns trigger
language plpgsql as $$
begin
  if new.role <> old.role
     and current_user in ('anon', 'authenticated')
     and not public.is_staff() then
    raise exception 'role change not allowed';
  end if;
  return new;
end $$;

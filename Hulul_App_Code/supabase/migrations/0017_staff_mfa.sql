-- 0017 (2026-11-24): two-step sign-in for staff and admin (owner "ابني").
-- The privacy text promises it, so the database enforces it: office rights
-- (seeing every client, answering, changing roles) only count in a session
-- that passed the second step (authenticator code, JWT claim aal = aal2).
-- A staff member who signed in with the password only is treated like a
-- client until the code is entered. Clients are not affected.
create or replace function public.is_staff() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(auth.jwt() ->> 'aal', 'aal1') = 'aal2'
     and exists (select 1 from public.profiles where id = auth.uid() and role in ('staff', 'admin'));
$$;

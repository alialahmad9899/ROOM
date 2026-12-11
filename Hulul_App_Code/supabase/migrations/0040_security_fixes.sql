-- 0040 (2026-12-11, full security check, owner "إيه، صلّحهن").
-- Safe to run now (payments still off). Idempotent: can be run twice.
--
-- 1. CRITICAL: own_profile was FOR ALL. A signed-in client could DELETE his
--    profile row and INSERT it again with role 'admin' (keep_role only fires
--    on UPDATE). Staff could also delete any client's profile (cascade wipe).
--    The app only SELECTs and UPDATEs profiles; rows are created by the
--    handle_new_user trigger (security definer) and removed by the
--    delete-account / purge-inactive functions (service key). So app users
--    get no INSERT and no DELETE on profiles at all.
drop policy if exists own_profile on public.profiles;
drop policy if exists profiles_read on public.profiles;
drop policy if exists profiles_change on public.profiles;
-- (select ...) form as in 0026_speed (evaluated once per query).
create policy profiles_read on public.profiles
  for select using (id = (select auth.uid()) or (select public.is_staff()));
create policy profiles_change on public.profiles
  for update using (id = (select auth.uid()) or (select public.is_staff()))
  with check (id = (select auth.uid()) or (select public.is_staff()));
revoke insert, delete on public.profiles from anon, authenticated;

-- Second lock: a profile created through the API is always a client.
create or replace function public.new_profile_is_client() returns trigger
language plpgsql as $$
begin
  if current_user in ('anon', 'authenticated') and new.role <> 'client' then
    raise exception 'role not allowed';
  end if;
  return new;
end $$;
drop trigger if exists profiles_new_is_client on public.profiles;
create trigger profiles_new_is_client before insert on public.profiles
  for each row execute function public.new_profile_is_client();

-- 2. HIGH: a client could write paid_at / payment_ref / stripe_session on
--    his own booking (a fake "paid"). These are written only by the server
--    (stripe-webhook) or by the office, same rule as price offers (0019).
drop policy if exists add_own on public.bookings;
create policy add_own on public.bookings for insert with check (
  user_id = (select auth.uid()) and status in ('awaitingPayment', 'confirmed') and starts_at > now()
  and paid_at is null and stripe_session is null and payment_ref = '');

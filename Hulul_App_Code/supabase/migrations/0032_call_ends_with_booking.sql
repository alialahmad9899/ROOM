-- 0032 (2026-12-02, owner round 11): a call consultation lasts only the
-- booked time (was: until end + 10 minutes). Both apps open the call button
-- 1 minute before the start (owner 2026-12-03) and hang up at the booked
-- end; the server allows 2 minutes so a slightly wrong phone clock works.

create or replace function public.call_booking_now(p_client uuid) returns uuid
language sql stable security definer set search_path = public as $$
  select id from public.bookings
   where user_id = p_client and mode = 'call' and status = 'confirmed'
     and now() >= starts_at - interval '2 minutes' and now() < ends_at
   order by starts_at limit 1;
$$;
revoke all on function public.call_booking_now(uuid) from public, anon;
grant execute on function public.call_booking_now(uuid) to authenticated;

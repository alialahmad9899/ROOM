-- 0028 (owner 2026-12-01: "calls are open, anyone can call").
-- Calls only inside a CONFIRMED call consultation (5 min before start until
-- 10 min after the end), for the client AND for the office. Unconfirmed
-- (awaitingPayment) bookings no longer open the line.

create or replace function public.call_booking_now(p_client uuid) returns uuid
language sql stable security definer set search_path = public as $$
  select id from public.bookings
   where user_id = p_client and mode = 'call' and status = 'confirmed'
     and now() between starts_at - interval '5 minutes' and ends_at + interval '10 minutes'
   order by starts_at limit 1;
$$;
revoke all on function public.call_booking_now(uuid) from public, anon;
grant execute on function public.call_booking_now(uuid) to authenticated;

create or replace function public.call_start(p_client uuid, p_offer text, p_booking uuid default null)
returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid; b uuid; office boolean;
begin
  if auth.uid() is null then
    raise exception 'not signed in' using errcode = '42501';
  end if;
  office := public.is_staff();
  if not exists (select 1 from public.profiles where id = p_client and role = 'client') then
    raise exception 'unknown client' using errcode = 'P0002';
  end if;
  if not office and p_client <> auth.uid() then
    raise exception 'only the office starts calls' using errcode = '42501';
  end if;
  b := public.call_booking_now(p_client);
  if b is null then
    raise exception 'no call consultation now' using errcode = '42501';
  end if;
  perform public.calls_close_stale();
  if exists (select 1 from public.calls where client_id = p_client and status in ('ringing', 'active')) then
    raise exception 'client is already in a call' using errcode = 'P0001';
  end if;
  insert into public.calls (client_id, staff_id, booking_id, caller, offer)
    values (p_client, case when office then auth.uid() end, b,
            case when office then 'office' else 'client' end, p_offer)
    returning id into v;
  return v;
end $$;

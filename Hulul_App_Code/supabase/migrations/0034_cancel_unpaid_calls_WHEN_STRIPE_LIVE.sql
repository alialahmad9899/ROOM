-- 0034 – apply ONLY when Stripe payments are live (owner OK 2026-12-04):
-- a call booking paid online and still unpaid 12 hours before its start is
-- cancelled by itself. Bookings made later than that get one hour to pay.
-- Office bookings (pay at the office) are never touched. The office can mark
-- a booking as paid by hand (paid_at), e.g. bank transfer.
create or replace function public.cancel_unpaid_calls() returns int
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  update public.bookings
     set status = 'cancelled'
   where status = 'confirmed'
     and pay_method = 'online'
     and paid_at is null
     and starts_at - now() < interval '12 hours'
     and created_at < now() - interval '1 hour';
  get diagnostics n = row_count;
  return n;
end $$;
revoke all on function public.cancel_unpaid_calls() from public, anon, authenticated;

select cron.schedule('cancel-unpaid-calls', '*/15 * * * *', 'select public.cancel_unpaid_calls()');

-- Security check 2026-12-11: a call opens ONLY for a PAID booking (online
-- payment via stripe-webhook, or marked paid by the office by hand, e.g. a
-- bank transfer or a subscription that covers it). Without this a booking
-- made less than one hour before its start was never cancelled and the call
-- still worked unpaid. Same body as 0032 plus "paid_at is not null".
create or replace function public.call_booking_now(p_client uuid) returns uuid
language sql stable security definer set search_path = public as $$
  select id from public.bookings
   where user_id = p_client and mode = 'call' and status = 'confirmed'
     and paid_at is not null
     and now() >= starts_at - interval '2 minutes' and now() < ends_at
   order by starts_at limit 1;
$$;
revoke all on function public.call_booking_now(uuid) from public, anon;
grant execute on function public.call_booking_now(uuid) to authenticated;

-- 0011 (2026-11-24): consultation booking and "احجزلي موعد" on the server.
-- (1) A client must see which consultation times are taken, but never whose
--     booking it is: only start and end of every active booking in a range.
create function public.busy_slots(from_ts timestamptz, to_ts timestamptz)
returns table (starts_at timestamptz, ends_at timestamptz)
language sql stable security definer set search_path = public as $$
  select b.starts_at, b.ends_at from public.bookings b
  where b.status <> 'cancelled' and b.starts_at < to_ts and b.ends_at > from_ts
  order by b.starts_at;
$$;
revoke execute on function public.busy_slots(timestamptz, timestamptz) from anon;

-- (2) The fee of an appointment request is set by the server (the app only
--     shows it): free for an active subscriber, else 15 EUR, urgent 25 EUR.
create function public.arrange_fee() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.fee_euro := case
    when public.is_subscriber(new.user_id) then 0
    when new.urgency = 'urgent' then 25
    else 15 end;
  return new;
end $$;
create trigger appointment_fee before insert on public.appointment_requests
  for each row execute function public.arrange_fee();

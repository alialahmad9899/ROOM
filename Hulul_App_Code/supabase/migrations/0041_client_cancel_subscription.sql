-- 0041 (2026-12-11): "Verträge hier kündigen" (§ 312k BGB) for the client app.
-- NOT APPLIED yet (owner applies it in the SQL editor). Idempotent.
-- The client presses "Jetzt kündigen" in the app; this function records the
-- cancellation on the caller's own subscription row (auth.uid()) with the
-- exact time (receipt), computes the effective date per AGB 8 and never
-- deletes anything. Status stays 'active' until the office ends the plan.
--   monthly, after the 3-month minimum : end of the paid month (paid_until)
--   monthly, inside the first 3 months : end of the current month (the
--                                        office handles the refund, AGB 8b)
--   yearly                             : the later of paid_until and today + 1 month
--   extraordinary (reason required)    : today
-- Push to staff: there is no push trigger on public.subscriptions (0014/0020
-- only cover messages, requests, bookings ...), so none is added here. The
-- office sees "gekündigt zum <date>" on the client's subscription card.

alter table public.subscriptions add column if not exists cancel_requested_at timestamptz;
alter table public.subscriptions add column if not exists cancel_effective date;
alter table public.subscriptions add column if not exists cancel_kind text;
alter table public.subscriptions add column if not exists cancel_reason text;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'subscriptions_cancel_kind_check') then
    alter table public.subscriptions
      add constraint subscriptions_cancel_kind_check
      check (cancel_kind is null or cancel_kind in ('ordinary', 'extraordinary'));
  end if;
end $$;

create or replace function public.client_cancel_subscription(p_kind text, p_reason text default null)
returns json
language plpgsql security definer set search_path = public as $$
declare
  uid uuid := auth.uid();
  s public.subscriptions%rowtype;
  today date := (now() at time zone 'Europe/Berlin')::date;
  eff date;
  reason text := nullif(btrim(coalesce(p_reason, '')), '');
begin
  if uid is null then
    return json_build_object('ok', false, 'error', 'not_signed_in');
  end if;
  if p_kind is null or p_kind not in ('ordinary', 'extraordinary') then
    return json_build_object('ok', false, 'error', 'bad_kind');
  end if;
  if p_kind = 'extraordinary' and reason is null then
    return json_build_object('ok', false, 'error', 'reason_required');
  end if;

  select * into s from public.subscriptions where user_id = uid for update;
  if not found or s.status <> 'active' then
    return json_build_object('ok', false, 'error', 'no_active_subscription');
  end if;

  -- Idempotent: a second press returns the first receipt unchanged.
  if s.cancel_requested_at is not null then
    return json_build_object('ok', true, 'already', true,
      'cancel_requested_at', s.cancel_requested_at,
      'cancel_effective', s.cancel_effective, 'cancel_kind', s.cancel_kind);
  end if;

  if p_kind = 'extraordinary' then
    eff := today;
  elsif s.billing = 'yearly' then
    eff := greatest(coalesce(s.paid_until, today), (today + interval '1 month')::date);
  elsif now() < s.created_at + interval '3 months' then
    eff := (date_trunc('month', today) + interval '1 month - 1 day')::date;
  else
    eff := coalesce(s.paid_until, (date_trunc('month', today) + interval '1 month - 1 day')::date);
    if eff < today then eff := today; end if;
  end if;

  update public.subscriptions
     set cancel_requested_at = now(), cancel_effective = eff,
         cancel_kind = p_kind, cancel_reason = reason
   where user_id = uid
   returning * into s;

  return json_build_object('ok', true, 'already', false,
    'cancel_requested_at', s.cancel_requested_at,
    'cancel_effective', s.cancel_effective, 'cancel_kind', s.cancel_kind);
end $$;

revoke execute on function public.client_cancel_subscription(text, text) from public, anon;
grant execute on function public.client_cancel_subscription(text, text) to authenticated;

-- When the office switches a plan on again (status becomes 'active' from
-- something else), an old cancellation mark is cleared.
create or replace function public.subscription_clear_cancel() returns trigger
language plpgsql set search_path = public as $$
begin
  if new.status = 'active' and old.status is distinct from 'active' then
    new.cancel_requested_at := null;
    new.cancel_effective := null;
    new.cancel_kind := null;
    new.cancel_reason := null;
  end if;
  return new;
end $$;
revoke execute on function public.subscription_clear_cancel() from public, anon, authenticated;
drop trigger if exists subscriptions_clear_cancel on public.subscriptions;
create trigger subscriptions_clear_cancel before update on public.subscriptions
  for each row execute function public.subscription_clear_cancel();

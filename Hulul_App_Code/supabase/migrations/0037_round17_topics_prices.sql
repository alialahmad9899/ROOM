-- Round 17 (owner 2026-12-07)
-- 1) "عندي بوست أو معاملة" offers every consultation topic too.
-- 2) Consultation prices: 15 min = 15 EUR, 30 min = 25 EUR (10 min stays valid for old rows).
begin;

alter table public.requests drop constraint if exists requests_agency_check;
alter table public.requests add constraint requests_agency_check
  check (agency in ('jobcenter', 'familienkasse', 'kinderzuschlag', 'auslaenderbehoerde',
                    'niederlassung', 'einbuergerung', 'heirat', 'scheidung', 'unterhalt',
                    'arbeit', 'vertrag', 'schuleKita', 'miete', 'wohngeld', 'krankenkasse',
                    'rentenversicherung', 'pflege', 'schulden', 'finanzamt', 'sozialamt', 'other'));

-- Drop every old check on bookings that talks about minutes or price (auto names).
do $$
declare c record;
begin
  for c in
    select conname from pg_constraint
    where conrelid = 'public.bookings'::regclass and contype = 'c'
      and (pg_get_constraintdef(oid) ilike '%minutes%' or pg_get_constraintdef(oid) ilike '%price_euro%')
  loop
    execute format('alter table public.bookings drop constraint %I', c.conname);
  end loop;
end $$;

alter table public.bookings add constraint bookings_minutes_check
  check (minutes in (10, 15, 30));
alter table public.bookings add constraint bookings_price_check
  check (price_euro = case minutes when 10 then 10 when 15 then 15 else 25 end);


-- 3) No general chat (owner 2026-12-07): the office writes to a client by
--    opening a request for him ("رسالة من حلول") with the first office line.
create or replace function public.office_open_request(p_client uuid, p_text text) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid;
begin
  if not public.is_staff() then
    raise exception 'staff only' using errcode = '42501';
  end if;
  if not exists (select 1 from public.profiles where id = p_client and role = 'client') then
    raise exception 'unknown client' using errcode = 'P0002';
  end if;
  if coalesce(trim(p_text), '') = '' then
    raise exception 'empty' using errcode = '22023';
  end if;
  insert into public.requests (user_id, kind, title, details, urgent, agency)
    values (p_client, 'other', 'رسالة من حلول', '', false, 'other')
    returning id into v;
  insert into public.request_entries (request_id, author_id, kind, body)
    values (v, auth.uid(), 'office', left(trim(p_text), 4000));
  return v;
end $$;
revoke all on function public.office_open_request(uuid, text) from public, anon;
grant execute on function public.office_open_request(uuid, text) to authenticated;

commit;

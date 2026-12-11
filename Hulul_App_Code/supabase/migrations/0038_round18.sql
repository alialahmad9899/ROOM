-- Round 18 (owner notes 2026-12-08 "تعديلات حلول"). APPLIED 2026-12-09 in the SQL editor (owner signed in):
-- the owner signs in to Supabase and runs it in the SQL editor himself.
-- The app works before and after (every new column/function has a fallback).
--
--  3) WhatsApp-like request chat: answer a line (reply_to), read ticks
--     (client_seen_at / office_seen_at + mark_request_seen).
--  9) Founding partners: first MONTH free (was 90 days). Partners already
--     approved keep their date (free_until is only set when empty).
-- 12) Client deletes a request before the office starts, or after saying
--     "no" to the price; never after paying. Soft delete: the office still
--     sees it as "الزبون حذفه".
-- 14/15) Requests and their lines arrive at once (Realtime) in both apps.
-- 11) Admin dashboard: directory checks by the office ("مؤكد من حلول",
--     Arabic yes/no). Everyone reads (public facts about public offices),
--     only staff write.
begin;

-- 3) Answer a line ------------------------------------------------------------
alter table public.request_entries
  add column if not exists reply_to uuid references public.request_entries (id) on delete set null;

-- 3) + 15) Who saw the request last (read ticks, "رسالة جديدة") --------------
alter table public.requests
  add column if not exists client_seen_at timestamptz,
  add column if not exists office_seen_at timestamptz,
  add column if not exists deleted_at timestamptz;

-- The client opens his request -> client_seen_at; staff open it -> office_seen_at.
create or replace function public.mark_request_seen(p_request uuid, p_office boolean default false)
returns void language plpgsql security definer set search_path = public as $$
begin
  if p_office then
    if not public.is_staff() then
      raise exception 'staff only' using errcode = '42501';
    end if;
    update public.requests set office_seen_at = now() where id = p_request;
  else
    update public.requests set client_seen_at = now()
     where id = p_request and user_id = auth.uid();
  end if;
end $$;
revoke all on function public.mark_request_seen(uuid, boolean) from public, anon;
grant execute on function public.mark_request_seen(uuid, boolean) to authenticated;

-- 12) Client deletes his own request (soft) -------------------------------------
create or replace function public.client_delete_request(p_request uuid)
returns void language plpgsql security definer set search_path = public as $$
declare
  v_offer timestamptz;
begin
  perform 1 from public.requests
   where id = p_request and user_id = auth.uid() and deleted_at is null
   for update;
  if not found then
    raise exception 'not yours' using errcode = '42501';
  end if;
  -- Paid (online) or "I pay at the office": only the office can cancel.
  if exists (select 1 from public.request_entries
              where request_id = p_request
                and ((kind = 'offer' and paid_at is not null)
                     or (kind = 'answer' and answer in ('online', 'office')))) then
    raise exception 'paid' using errcode = 'P0001';
  end if;
  select max(created_at) into v_offer from public.request_entries
   where request_id = p_request and kind = 'offer';
  if v_offer is not null then
    -- A price exists: only after the client said "no" to the latest one.
    if not exists (select 1 from public.request_entries
                    where request_id = p_request and kind = 'answer'
                      and answer = 'no' and created_at >= v_offer) then
      raise exception 'offer open' using errcode = 'P0001';
    end if;
  elsif exists (select 1 from public.request_entries
                 where request_id = p_request and kind in ('office', 'status')) then
    -- The office already answered / started: ask the office instead.
    raise exception 'started' using errcode = 'P0001';
  end if;
  update public.requests set deleted_at = now() where id = p_request;
end $$;
revoke all on function public.client_delete_request(uuid) from public, anon;
grant execute on function public.client_delete_request(uuid) to authenticated;

-- No new lines from the client in a request he deleted.
drop policy if exists add_entries on public.request_entries;
create policy add_entries on public.request_entries for insert with check (
  author_id = auth.uid()
  and paid_at is null and stripe_session is null and payment_ref = ''
  and ((kind in ('client', 'answer') and exists (
          select 1 from public.requests r
           where r.id = request_id and r.user_id = auth.uid() and r.deleted_at is null))
       or (kind in ('office', 'note', 'status', 'offer') and public.is_staff())));

-- 9) Founding partner: one month ----------------------------------------------
create or replace function public.partner_decided() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.status <> old.status and new.status in ('approved', 'rejected') then
    new.decided_at := now();
    if new.status = 'approved' and new.free_until is null then
      -- Round 18: first month free, starting at launch (1.1.2027) at the earliest.
      new.free_until := (greatest(now(), timestamptz '2027-01-01') + interval '30 days')::date;
    end if;
  end if;
  return new;
end $$;

-- 11) Directory checks ------------------------------------------------------
create table if not exists public.directory_marks (
  place_id    text primary key check (length(place_id) between 1 and 80),
  hulul_ok    boolean not null default false,
  arabic      boolean,
  note        text not null default '' check (length(note) <= 500),
  updated_by  uuid references public.profiles on delete set null default auth.uid(),
  updated_at  timestamptz not null default now()
);
alter table public.directory_marks enable row level security;
drop policy if exists read_marks on public.directory_marks;
create policy read_marks on public.directory_marks for select using (true);
drop policy if exists staff_marks on public.directory_marks;
create policy staff_marks on public.directory_marks for all
  using (public.is_staff()) with check (public.is_staff());
grant select on public.directory_marks to anon, authenticated;
grant insert, update, delete on public.directory_marks to authenticated;

-- 14/15) Live in both apps ------------------------------------------------------
-- RLS still applies to Realtime: a client only hears his own requests/lines,
-- never staff notes.
do $$
begin
  if not exists (select 1 from pg_publication_tables
                  where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'requests') then
    alter publication supabase_realtime add table public.requests;
  end if;
  if not exists (select 1 from pg_publication_tables
                  where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'request_entries') then
    alter publication supabase_realtime add table public.request_entries;
  end if;
end $$;

commit;

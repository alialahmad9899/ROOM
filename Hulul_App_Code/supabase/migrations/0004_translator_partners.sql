-- 0004 (2026-11-23): translators / translation offices as partners.
-- Owner rule: NO money between client and translator ever goes through
-- Hulul. Hulul connects, checks the partner and keeps the thread.
-- Privacy: the client's papers are visible ONLY to the translator the client
-- agreed to (not to Hulul staff); deleted 30 days after the end.

alter table public.interpret_requests drop constraint interpret_requests_status_check;
alter table public.interpret_requests add constraint interpret_requests_status_check
  check (status in ('searching', 'offered', 'confirmed', 'delivered', 'notFound', 'cancelled'));
alter table public.interpret_requests
  add column pages            int not null default 0 check (pages between 0 and 500),
  add column wanted_provider  uuid references public.provider_applications on delete set null,
  add column share_consent_at timestamptz,
  add column price            text not null default '' check (length(price) <= 120),
  add column due_date         date,
  add column finished_at      timestamptz;
alter table public.interpret_requests add constraint document_needs_consent
  check (kind <> 'document' or share_consent_at is not null);

-- The caller's approved partner application (null if none).
create function public.my_partner() returns uuid
language sql stable security definer set search_path = public as $$
  select id from public.provider_applications
   where user_id = auth.uid() and status = 'approved' and kind = 'translator'
   limit 1;
$$;

-- Partner sees: open requests in his languages not wanted from someone
-- else, and his own.
create policy partner_read on public.interpret_requests for select using (
  public.my_partner() is not null and (
    provider_id = public.my_partner()
    or (status = 'searching'
        and (wanted_provider is null or wanted_provider = public.my_partner())
        and language = any (select unnest(languages) from public.provider_applications
                             where id = public.my_partner()))));

-- Partner takes a request: only while searching, only his own name/phone.
create function public.partner_take(req uuid, p_price text, p_due date, p_note text)
returns void language plpgsql security definer set search_path = public as $$
declare me public.provider_applications;
begin
  select * into me from public.provider_applications where id = public.my_partner();
  if me.id is null then raise exception 'not a partner'; end if;
  update public.interpret_requests r
     set status = 'offered', provider_id = me.id, offer_name = me.name,
         offer_phone = me.phone, price = coalesce(p_price, ''), due_date = p_due,
         offer_note = coalesce(p_note, '')
   where r.id = req and r.status = 'searching'
     and (r.wanted_provider is null or r.wanted_provider = me.id)
     and r.language = any (me.languages);
  if not found then raise exception 'not available'; end if;
end $$;

-- ---------------------------------------------------------------- thread
create table public.interpret_messages (
  id          uuid primary key default gen_random_uuid(),
  request_id  uuid not null references public.interpret_requests on delete cascade,
  author_id   uuid not null references public.profiles on delete cascade,
  by_role     text not null check (by_role in ('client', 'translator', 'office')),
  body        text not null default '' check (length(body) <= 2000),
  created_at  timestamptz not null default now()
);
create index on public.interpret_messages (request_id, created_at);
create table public.interpret_message_files (
  message_id  uuid references public.interpret_messages on delete cascade,
  file_id     uuid references public.files on delete cascade,
  primary key (message_id, file_id)
);
alter table public.interpret_messages      enable row level security;
alter table public.interpret_message_files enable row level security;

create function public.interpret_party(req uuid) returns text
language sql stable security definer set search_path = public as $$
  select case
    when r.user_id = auth.uid() then 'client'
    when r.provider_id is not null and r.provider_id = public.my_partner() then 'translator'
    when public.is_staff() then 'office'
  end
  from public.interpret_requests r where r.id = req;
$$;

create policy read_thread on public.interpret_messages for select
  using (public.interpret_party(request_id) is not null);
create policy write_thread on public.interpret_messages for insert with check (
  author_id = auth.uid() and by_role = public.interpret_party(request_id));

-- Translator files on a confirmed document request = delivery.
create function public.interpret_deliver() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update public.interpret_requests r set status = 'delivered', finished_at = now()
    from public.interpret_messages m
   where m.id = new.message_id and r.id = m.request_id and m.by_role = 'translator'
     and r.kind = 'document' and r.status = 'confirmed';
  return new;
end $$;
create trigger interpret_delivery after insert on public.interpret_message_files
  for each row execute function public.interpret_deliver();

create policy read_msg_files on public.interpret_message_files for select using (
  exists (select 1 from public.interpret_messages m where m.id = message_id
          and public.interpret_party(m.request_id) in ('client', 'translator')));
create policy add_msg_files on public.interpret_message_files for insert with check (
  exists (select 1 from public.interpret_messages m
          where m.id = message_id and m.author_id = auth.uid()));

-- ---------------------------------------------------------------- client papers
-- Only the client and the agreed translator; NOT staff.
drop policy read_own on public.interpret_files;
create policy read_papers on public.interpret_files for select using (
  exists (select 1 from public.interpret_requests r where r.id = request_id and (
    r.user_id = auth.uid()
    or (r.share_consent_at is not null and public.my_partner() is not null and (
          r.provider_id = public.my_partner()
          or (r.status = 'searching'
              and (r.wanted_provider is null or r.wanted_provider = public.my_partner())))))));

-- File rows: staff no longer read files that belong to interpreting.
-- (Helper bypasses RLS: inside a policy a plain subquery would see nothing
-- for staff and wrongly allow them.)
create function public.is_interpret_file(fid uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.interpret_files where file_id = fid)
      or exists (select 1 from public.interpret_message_files where file_id = fid);
$$;
create function public.may_read_interpret_file(fid uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
      select 1 from public.interpret_files f
        join public.interpret_requests r on r.id = f.request_id
       where f.file_id = fid and (
         r.user_id = auth.uid()
         or (r.share_consent_at is not null and public.my_partner() is not null and (
               r.provider_id = public.my_partner()
               or (r.status = 'searching'
                   and (r.wanted_provider is null or r.wanted_provider = public.my_partner()))))))
    or exists (
      select 1 from public.interpret_message_files mf
        join public.interpret_messages m on m.id = mf.message_id
       where mf.file_id = fid and public.interpret_party(m.request_id) in ('client', 'translator'));
$$;
drop policy read_own on public.files;
create policy read_own on public.files for select using (
  user_id = auth.uid() or (public.is_staff() and not public.is_interpret_file(id)));
create policy read_interpret_files on public.files for select using (
  public.may_read_interpret_file(id));
-- 0002 read_shared_files only covers request lines and chat: unchanged.
-- Same rule for the stored bytes.
drop policy files_read on storage.objects;
create policy files_read on storage.objects for select using (
  bucket_id = 'files' and (
    (storage.foldername(name))[1] = auth.uid()::text
    or exists (select 1 from public.files f where f.path = name)));  -- files RLS decides

-- ---------------------------------------------------------------- 30-day delete
-- Run daily (Supabase: pg_cron, e.g. select cron.schedule('purge', '0 3 * * *',
-- 'select public.purge_interpret_files()');). Storage objects are removed by
-- the same job through the storage API / an edge function.
create function public.purge_interpret_files() returns int
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  -- Only the scheduler (no user session) may run this.
  if auth.uid() is not null then raise exception 'not allowed'; end if;
  with old as (
    select f.file_id from public.interpret_files f
      join public.interpret_requests r on r.id = f.request_id
     where r.finished_at < now() - interval '30 days'
    union
    select mf.file_id from public.interpret_message_files mf
      join public.interpret_messages m on m.id = mf.message_id
      join public.interpret_requests r on r.id = m.request_id
     where r.finished_at < now() - interval '30 days')
  delete from public.files where id in (select file_id from old);
  get diagnostics n = row_count;
  return n;
end $$;
revoke execute on function public.purge_interpret_files() from public;

-- Client steps now also stamp the end (for the 30-day delete).
create or replace function public.client_interpret_step(req uuid, step text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if step not in ('confirmed', 'cancelled') then raise exception 'bad step'; end if;
  update public.interpret_requests
     set status = step,
         finished_at = case when step = 'cancelled' then now() else finished_at end
   where id = req and user_id = auth.uid()
     and ((step = 'confirmed' and status = 'offered')
          or (step = 'cancelled' and status in ('searching', 'offered', 'confirmed')));
  if not found then raise exception 'not allowed'; end if;
end $$;

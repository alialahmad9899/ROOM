-- Hulul: ALL migrations in one file, for a NEW empty Supabase project.
-- Paste the whole file into SQL Editor and press Run ONCE (if the browser struggles, paste migration by migration). Generated 2026-11-26 from migrations/ (do not edit here). 0014 needs the vault secret first (see the file).

-- ===== migrations/0001_init.sql =====
-- Hulul – first database schema for Supabase (Postgres 15+).
-- Mirrors the local repositories of the Flutter app (flutter_app/lib/features/*/data).
-- Region: EU (Frankfurt). Every table has Row Level Security:
--   a client sees and changes only their own rows, staff/admin see everything.
-- Not on the server in this phase (owner decision): "أوراقي" (wallet, family,
-- my numbers) stays on the phone until encrypted storage is designed.

create extension if not exists btree_gist;

-- ---------------------------------------------------------------- profiles
create table public.profiles (
  id            uuid primary key references auth.users on delete cascade,
  name          text not null default '',
  birth_date    date,
  phone         text not null default '',
  insurer       text not null default '',
  insurance_no  text not null default '' check (insurance_no = '' or insurance_no ~ '^[A-Z][0-9]{9}$'),
  role          text not null default 'client' check (role in ('client', 'staff', 'admin')),
  locale        text not null default 'ar' check (locale in ('ar', 'de', 'en')),
  created_at    timestamptz not null default now()
);

-- New sign-up -> empty profile.
create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id) values (new.id);
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- True for office staff. security definer: no RLS loop on profiles.
create function public.is_staff() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role in ('staff', 'admin'));
$$;

-- A client may not make themself staff.
create function public.keep_role() returns trigger
language plpgsql as $$
begin
  if new.role <> old.role and not public.is_staff() then
    raise exception 'role change not allowed';
  end if;
  return new;
end $$;
create trigger profiles_keep_role before update on public.profiles
  for each row execute function public.keep_role();

-- ---------------------------------------------------------------- consents
-- Art. 9 GDPR consent with text version and time; withdrawal keeps the note.
create table public.consents (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references public.profiles on delete cascade,
  kind          text not null check (kind in ('terms', 'sensitive')),
  version       text not null,
  given_at      timestamptz not null default now(),
  withdrawn_at  timestamptz
);
create index on public.consents (user_id);

-- ---------------------------------------------------------------- requests ("ابعتلنا بوست")
create table public.requests (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references public.profiles on delete cascade,
  kind        text not null check (kind in ('letter', 'application', 'other')),
  title       text not null check (length(title) between 1 and 80),
  details     text not null default '' check (length(details) <= 2000),
  urgent      boolean not null default false,
  deadline    date,
  status      text not null default 'received'
              check (status in ('received', 'reviewing', 'working', 'done')),
  created_at  timestamptz not null default now()
);
create index on public.requests (user_id, created_at desc);

-- Files live in storage bucket "files" under <user_id>/...; this lists them.
create table public.files (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references public.profiles on delete cascade,
  path        text not null unique,
  name        text not null,
  size_bytes  int not null check (size_bytes between 1 and 3145728),  -- 3 MB, as in the app
  request_id  uuid references public.requests on delete cascade,
  created_at  timestamptz not null default now()
);
create index on public.files (user_id);

-- ---------------------------------------------------------------- consultations
create table public.bookings (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references public.profiles on delete cascade,
  mode        text not null check (mode in ('office', 'call')),
  minutes     int not null check (minutes in (10, 30)),
  topic       text not null,
  starts_at   timestamptz not null,
  ends_at     timestamptz not null,  -- set by the trigger below
  price_euro  int not null check (price_euro = case minutes when 10 then 10 else 25 end),
  status      text not null default 'awaitingPayment'
              check (status in ('awaitingPayment', 'confirmed', 'done', 'cancelled')),
  created_at  timestamptz not null default now(),
  -- One consultant, one calendar: no two active bookings overlap (same rule
  -- as booking_rules.dart, enforced by the database).
  constraint no_overlap exclude using gist (tstzrange(starts_at, ends_at) with &&)
    where (status <> 'cancelled')
);
create index on public.bookings (user_id);

create function public.booking_end() returns trigger
language plpgsql as $$
begin
  new.ends_at := new.starts_at + make_interval(mins => new.minutes);
  return new;
end $$;
create trigger bookings_end before insert or update of starts_at, minutes on public.bookings
  for each row execute function public.booking_end();

-- ---------------------------------------------------------------- "احجزلي موعد"
create table public.appointment_requests (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null references public.profiles on delete cascade,
  category        text not null check (category in ('doctor', 'dentist', 'psy', 'lawyer', 'tax')),
  specialty       text,
  wished_place    text not null default '',
  city            text not null,
  plz             text not null default '' check (plz = '' or plz ~ '^[0-9]{5}$'),
  arabic_wish     boolean not null default true,
  insurance       text check (insurance in ('public', 'private')),
  insurance_name  text not null default '',
  referral        text check (referral in ('have', 'later', 'no')),
  referral_file   uuid references public.files on delete set null,
  reason          text not null,
  urgency         text not null check (urgency in ('normal', 'urgent')),
  windows         text[] not null default '{any}',
  avoid           text not null default '',
  alternative     text not null check (alternative in ('onlyThis', 'sameNearby', 'earliest')),
  fee_euro        int not null check (fee_euro in (0, 15, 25)),
  status          text not null default 'searching'
                  check (status in ('searching', 'waitingForDocuments', 'booked', 'notFound', 'cancelled')),
  created_at      timestamptz not null default now()
);
create index on public.appointment_requests (user_id, created_at desc);

-- A client may only send the referral later (then the search starts);
-- every other change is for the office.
create function public.client_referral_only() returns trigger
language plpgsql as $$
begin
  if public.is_staff() then return new; end if;
  if (to_jsonb(new) - 'referral' - 'referral_file' - 'status')
     <> (to_jsonb(old) - 'referral' - 'referral_file' - 'status')
     or new.referral_file is null
     or not (old.status = 'waitingForDocuments' and new.status = 'searching') then
    raise exception 'only the referral can be added';
  end if;
  return new;
end $$;
create trigger appointment_client_update before update on public.appointment_requests
  for each row execute function public.client_referral_only();

-- ---------------------------------------------------------------- chat ("الرسائل")
-- One conversation per client with the office.
create table public.messages (
  id             uuid primary key default gen_random_uuid(),
  client_id      uuid not null references public.profiles on delete cascade,
  sender_id      uuid not null references public.profiles on delete cascade,
  from_client    boolean not null,
  body           text not null default '' check (length(body) <= 2000),
  voice_file     uuid references public.files on delete set null,
  voice_seconds  int not null default 0 check (voice_seconds between 0 and 180),
  created_at     timestamptz not null default now(),
  check (body <> '' or voice_file is not null)
);
create index on public.messages (client_id, created_at);
create table public.message_files (
  message_id  uuid references public.messages on delete cascade,
  file_id     uuid references public.files on delete cascade,
  primary key (message_id, file_id)
);

-- ---------------------------------------------------------------- subscriptions (payment later via Stripe)
create table public.subscriptions (
  user_id        uuid primary key references public.profiles on delete cascade,
  people         int not null check (people between 1 and 10),
  billing        text not null check (billing in ('monthly', 'yearly')),
  status         text not null default 'unpaid' check (status in ('unpaid', 'active', 'cancelled')),
  paid_until     date,
  stripe_customer text,
  created_at     timestamptz not null default now()
);

-- ---------------------------------------------------------------- Row Level Security
alter table public.profiles             enable row level security;
alter table public.consents             enable row level security;
alter table public.requests             enable row level security;
alter table public.files                enable row level security;
alter table public.bookings             enable row level security;
alter table public.appointment_requests enable row level security;
alter table public.messages             enable row level security;
alter table public.message_files        enable row level security;
alter table public.subscriptions        enable row level security;

create policy own_profile on public.profiles
  for all using (id = auth.uid() or public.is_staff()) with check (id = auth.uid() or public.is_staff());

-- Clients add and read their own rows; only staff change status fields.
create policy own_rows on public.consents
  for all using (user_id = auth.uid() or public.is_staff()) with check (user_id = auth.uid());
create policy read_own on public.requests for select using (user_id = auth.uid() or public.is_staff());
create policy add_own on public.requests for insert with check (user_id = auth.uid() and status = 'received');
create policy staff_change on public.requests for update using (public.is_staff());

create policy read_own on public.files for select using (user_id = auth.uid() or public.is_staff());
create policy add_own on public.files for insert with check (user_id = auth.uid());
create policy delete_own on public.files for delete using (user_id = auth.uid() or public.is_staff());

create policy read_own on public.bookings for select using (user_id = auth.uid() or public.is_staff());
create policy add_own on public.bookings
  for insert with check (user_id = auth.uid() and status = 'awaitingPayment' and starts_at > now());
create policy staff_change on public.bookings for update using (public.is_staff());

create policy read_own on public.appointment_requests
  for select using (user_id = auth.uid() or public.is_staff());
create policy add_own on public.appointment_requests
  for insert with check (user_id = auth.uid() and status in ('searching', 'waitingForDocuments'));
-- Client may only attach the referral later; everything else is staff.
create policy change on public.appointment_requests
  for update using (user_id = auth.uid() or public.is_staff());

create policy read_own on public.messages for select using (client_id = auth.uid() or public.is_staff());
create policy write_own on public.messages for insert with check (
  sender_id = auth.uid()
  and ((client_id = auth.uid() and from_client) or (public.is_staff() and not from_client)));
create policy read_own on public.message_files for select using (
  exists (select 1 from public.messages m where m.id = message_id
          and (m.client_id = auth.uid() or public.is_staff())));
create policy add_own on public.message_files for insert with check (
  exists (select 1 from public.messages m where m.id = message_id and m.sender_id = auth.uid()));

create policy read_own on public.subscriptions for select using (user_id = auth.uid() or public.is_staff());
create policy staff_change on public.subscriptions for all using (public.is_staff()) with check (public.is_staff());

-- ---------------------------------------------------------------- storage
-- Private bucket; path must start with the owner's user id.
insert into storage.buckets (id, name, public, file_size_limit)
  values ('files', 'files', false, 3145728) on conflict (id) do nothing;
create policy files_read on storage.objects for select
  using (bucket_id = 'files' and ((storage.foldername(name))[1] = auth.uid()::text or public.is_staff()));
create policy files_add on storage.objects for insert
  with check (bucket_id = 'files' and (storage.foldername(name))[1] = auth.uid()::text);
create policy files_delete on storage.objects for delete
  using (bucket_id = 'files' and ((storage.foldername(name))[1] = auth.uid()::text or public.is_staff()));

-- Realtime for the chat.
alter publication supabase_realtime add table public.messages;

-- ===== migrations/0002_threads_roles.sql =====
-- 0002 (2026-11-23, owner test round 1): request threads + staff notes,
-- agency case files, chat replies + "delete for me", voice only for
-- subscribers, provider (translator / specialist) sign-up with office check.
-- Rule: staff notes are NEVER readable by the client (RLS, not only the app).

-- ---------------------------------------------------------------- agency
alter table public.requests add column agency text not null default 'other'
  check (agency in ('jobcenter', 'familienkasse', 'kinderzuschlag', 'auslaenderbehoerde',
                    'krankenkasse', 'finanzamt', 'wohngeld', 'rentenversicherung',
                    'schuleKita', 'sozialamt', 'other'));
create index on public.requests (user_id, agency);

-- ---------------------------------------------------------------- request thread
create table public.request_entries (
  id          uuid primary key default gen_random_uuid(),
  request_id  uuid not null references public.requests on delete cascade,
  author_id   uuid not null references public.profiles on delete cascade,
  kind        text not null check (kind in ('client', 'office', 'note', 'status')),
  body        text not null default '' check (length(body) <= 2000),
  status      text check (status in ('received', 'reviewing', 'working', 'done')),
  created_at  timestamptz not null default now(),
  check ((kind = 'status') = (status is not null))
);
create index on public.request_entries (request_id, created_at);

create table public.request_entry_files (
  entry_id  uuid references public.request_entries on delete cascade,
  file_id   uuid references public.files on delete cascade,
  primary key (entry_id, file_id)
);

-- A status line moves the request's tracker.
create function public.entry_moves_status() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.kind = 'status' then
    update public.requests set status = new.status where id = new.request_id;
  end if;
  return new;
end $$;
create trigger request_entry_status after insert on public.request_entries
  for each row execute function public.entry_moves_status();

alter table public.request_entries     enable row level security;
alter table public.request_entry_files enable row level security;

-- Client: only non-note lines of own requests. Staff: everything.
create policy read_entries on public.request_entries for select using (
  public.is_staff()
  or (kind <> 'note' and exists (
        select 1 from public.requests r where r.id = request_id and r.user_id = auth.uid())));
-- Client writes only 'client' lines on own requests; staff office/note/status.
create policy add_entries on public.request_entries for insert with check (
  author_id = auth.uid()
  and ((kind = 'client' and exists (
          select 1 from public.requests r where r.id = request_id and r.user_id = auth.uid()))
       or (kind in ('office', 'note', 'status') and public.is_staff())));
-- Nobody edits the history; staff may delete a wrong line.
create policy staff_delete_entries on public.request_entries for delete using (public.is_staff());

create policy read_entry_files on public.request_entry_files for select using (
  exists (select 1 from public.request_entries e where e.id = entry_id));  -- RLS of entries applies
create policy add_entry_files on public.request_entry_files for insert with check (
  exists (select 1 from public.request_entries e where e.id = entry_id and e.author_id = auth.uid()));

-- Files the office attached to a visible line or a chat message are readable
-- by that client (staff own those file rows).
create policy read_shared_files on public.files for select using (
  exists (select 1 from public.request_entry_files f
          join public.request_entries e on e.id = f.entry_id
          join public.requests r on r.id = e.request_id
          where f.file_id = files.id and e.kind <> 'note' and r.user_id = auth.uid())
  or exists (select 1 from public.message_files mf
             join public.messages m on m.id = mf.message_id
             where mf.file_id = files.id and m.client_id = auth.uid()));

-- ---------------------------------------------------------------- chat
alter table public.messages add column reply_to uuid references public.messages on delete set null;

-- "Delete for me": the row stays for the other side, hidden for this user.
create table public.message_hidden (
  user_id     uuid references public.profiles on delete cascade,
  message_id  uuid references public.messages on delete cascade,
  primary key (user_id, message_id)
);
alter table public.message_hidden enable row level security;
create policy own_hidden on public.message_hidden for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- ---------------------------------------------------------------- entitlements
create function public.is_subscriber(uid uuid default auth.uid()) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.subscriptions s
                 where s.user_id = uid and s.status = 'active'
                   and (s.paid_until is null or s.paid_until >= current_date));
$$;

-- Voice messages from clients only with an active subscription (owner 2026-11-22).
drop policy write_own on public.messages;
create policy write_own on public.messages for insert with check (
  sender_id = auth.uid()
  and ((client_id = auth.uid() and from_client
        and (voice_file is null or public.is_subscriber()))
       or (public.is_staff() and not from_client)));

-- ---------------------------------------------------------------- providers
-- Translators / specialists register themselves; the office checks the papers
-- and only then they are shown. Staff and admins are never self-registered:
-- an admin sets profiles.role.
create table public.provider_applications (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references public.profiles on delete cascade,
  kind          text not null check (kind in ('translator', 'doctor', 'lawyer', 'tax',
                                              'therapist', 'other')),
  name          text not null check (length(name) between 2 and 80),
  languages     text[] not null default '{}',
  plz           text not null check (plz ~ '^[0-9]{5}$'),
  phone         text not null default '',
  about         text not null default '' check (length(about) <= 1000),
  status        text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  created_at    timestamptz not null default now(),
  decided_at    timestamptz
);
create table public.provider_application_files (
  application_id  uuid references public.provider_applications on delete cascade,
  file_id         uuid references public.files on delete cascade,
  primary key (application_id, file_id)
);
alter table public.provider_applications      enable row level security;
alter table public.provider_application_files enable row level security;

create policy read_own on public.provider_applications for select
  using (user_id = auth.uid() or public.is_staff());
create policy add_own on public.provider_applications for insert
  with check (user_id = auth.uid() and status = 'pending');
create policy staff_decide on public.provider_applications for update
  using (public.is_staff()) with check (public.is_staff());
create policy read_own on public.provider_application_files for select using (
  exists (select 1 from public.provider_applications a where a.id = application_id));
create policy add_own on public.provider_application_files for insert with check (
  exists (select 1 from public.provider_applications a
          where a.id = application_id and a.user_id = auth.uid()));
-- Office notes on an application are internal: own table, staff only.
create table public.provider_notes (
  id              uuid primary key default gen_random_uuid(),
  application_id  uuid not null references public.provider_applications on delete cascade,
  author_id       uuid not null references public.profiles on delete cascade,
  body            text not null check (length(body) between 1 and 2000),
  created_at      timestamptz not null default now()
);
alter table public.provider_notes enable row level security;
create policy staff_only on public.provider_notes for all
  using (public.is_staff()) with check (public.is_staff() and author_id = auth.uid());

-- ===== migrations/0003_interpret.sql =====
-- 0003 (2026-11-23): "اطلب مترجم" – appointment, phone or document.
-- Hulul only passes the translator's contact; no money through the platform.

create table public.interpret_requests (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references public.profiles on delete cascade,
  kind         text not null check (kind in ('appointment', 'phone', 'document')),
  -- Owner 2026-11-23: German with Arabic or Kurdish only for now.
  language     text not null check (language in ('ar', 'ku')),
  starts_at    timestamptz,
  minutes      int not null default 0 check (minutes between 0 and 480),
  place        text not null default '' check (length(place) <= 200),
  plz          text not null default '' check (plz = '' or plz ~ '^[0-9]{5}$'),
  medical      boolean not null default false,
  certified    boolean not null default false,
  note         text not null default '' check (length(note) <= 1000),
  status       text not null default 'searching'
               check (status in ('searching', 'offered', 'confirmed', 'notFound', 'cancelled')),
  provider_id  uuid references public.provider_applications on delete set null,
  offer_name   text not null default '',
  offer_phone  text not null default '',
  offer_note   text not null default '' check (length(offer_note) <= 500),
  created_at   timestamptz not null default now(),
  check ((kind = 'document') = (starts_at is null)),
  check (kind <> 'appointment' or (place <> '' and plz <> ''))
);
create index on public.interpret_requests (user_id, created_at desc);
create index on public.interpret_requests (status) where status = 'searching';

create table public.interpret_files (
  request_id  uuid references public.interpret_requests on delete cascade,
  file_id     uuid references public.files on delete cascade,
  primary key (request_id, file_id)
);

alter table public.interpret_requests enable row level security;
alter table public.interpret_files    enable row level security;

create policy read_own on public.interpret_requests for select
  using (user_id = auth.uid() or public.is_staff());
create policy add_own on public.interpret_requests for insert
  with check (user_id = auth.uid() and status = 'searching'
              and offer_name = '' and offer_phone = '' and provider_id is null
              and (starts_at is null or starts_at > now()));
create policy staff_change on public.interpret_requests for update
  using (public.is_staff()) with check (public.is_staff());

-- The client may only confirm an offer or cancel; nothing else changes.
create function public.client_interpret_step(req uuid, step text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if step not in ('confirmed', 'cancelled') then raise exception 'bad step'; end if;
  update public.interpret_requests
     set status = step
   where id = req and user_id = auth.uid()
     and ((step = 'confirmed' and status = 'offered')
          or (step = 'cancelled' and status in ('searching', 'offered')));
  if not found then raise exception 'not allowed'; end if;
end $$;

create policy read_own on public.interpret_files for select using (
  exists (select 1 from public.interpret_requests r where r.id = request_id));
create policy add_own on public.interpret_files for insert with check (
  exists (select 1 from public.interpret_requests r
          where r.id = request_id and r.user_id = auth.uid()));

-- ===== migrations/0004_translator_partners.sql =====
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

-- ===== migrations/0005_partner_codes.sql =====
-- 0005 (2026-11-23): founding partners. City (any city, Leipzig first),
-- sworn flag, personal code for clients, free period. No payment in the app:
-- a partner fee only by separate written agreement after the free period.

alter table public.provider_applications
  add column city   text not null default 'Leipzig' check (length(city) between 2 and 80),
  add column sworn  boolean not null default false,
  add column code   text unique check (code ~ '^[A-Z]{3}-[0-9]{4}$'),
  add column free_until date;

-- Approval stamps decided_at and the free period (90 days).
create function public.partner_decided() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.status <> old.status and new.status in ('approved', 'rejected') then
    new.decided_at := now();
    if new.status = 'approved' and new.free_until is null then
      -- Free months start at launch (1.1.2027) at the earliest.
      new.free_until := (greatest(now(), timestamptz '2027-01-01') + interval '90 days')::date;
    end if;
  end if;
  return new;
end $$;
create trigger provider_decided before update on public.provider_applications
  for each row execute function public.partner_decided();

-- Applicants cannot set their own free period.
drop policy add_own on public.provider_applications;
create policy add_own on public.provider_applications for insert
  with check (user_id = auth.uid() and status = 'pending' and free_until is null);

-- A client typed a code: only an approved translator's id and name come back.
create function public.partner_by_code(p_code text) returns table (id uuid, name text)
language sql stable security definer set search_path = public as $$
  select a.id, a.name from public.provider_applications a
   where a.status = 'approved' and a.kind = 'translator'
     and regexp_replace(upper(a.code), '[^A-Z0-9]', '', 'g')
       = regexp_replace(upper(p_code), '[^A-Z0-9]', '', 'g')
     and length(regexp_replace(p_code, '[^A-Za-z0-9]', '', 'g')) >= 5;
$$;

-- ===== migrations/0006_translator_levels.sql =====
-- 0006 (2026-11-23): not only sworn translators (owner): optional German
-- level B1..C2, school in Germany, native, degree – shown to clients.
-- Owner, same day: NO sorting by level or sworn status, everyone free to
-- choose; a partner only needs the language. (Not yet applied anywhere, so
-- this file is the final rule, not a later reversal.)

alter table public.provider_applications
  add column german_level text
    check (german_level in ('b1', 'b2', 'c1', 'c2', 'school', 'native', 'degree'));

create function public.partner_fits(req public.interpret_requests, me public.provider_applications)
returns boolean language sql immutable as $$
  select req.language = any (me.languages);
$$;

-- Partner sees open requests in his languages (plus his own).
drop policy partner_read on public.interpret_requests;
create policy partner_read on public.interpret_requests for select using (
  public.my_partner() is not null and (
    provider_id = public.my_partner()
    or (status = 'searching'
        and (wanted_provider is null or wanted_provider = public.my_partner())
        and public.partner_fits(interpret_requests,
              (select a from public.provider_applications a where a.id = public.my_partner())))));

create or replace function public.partner_take(req uuid, p_price text, p_due date, p_note text)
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
     and public.partner_fits(r, me);
  if not found then raise exception 'not available'; end if;
end $$;

-- Papers: client + partners the request is open for (same rule as above).
create or replace function public.may_read_interpret_file(fid uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
      select 1 from public.interpret_files f
        join public.interpret_requests r on r.id = f.request_id
       where f.file_id = fid and (
         r.user_id = auth.uid()
         or (r.share_consent_at is not null and public.my_partner() is not null and (
               r.provider_id = public.my_partner()
               or (r.status = 'searching'
                   and (r.wanted_provider is null or r.wanted_provider = public.my_partner())
                   and public.partner_fits(r,
                         (select a from public.provider_applications a where a.id = public.my_partner())))))))
    or exists (
      select 1 from public.interpret_message_files mf
        join public.interpret_messages m on m.id = mf.message_id
       where mf.file_id = fid and public.interpret_party(m.request_id) in ('client', 'translator'));
$$;

-- ===== migrations/0007_role_bootstrap.sql =====
-- 0007 (2026-11-24): the first admin could not be set. keep_role() blocked
-- EVERY role change without a staff login, also the owner's own update in
-- the Supabase SQL editor (role postgres, no auth.uid()). Now only requests
-- from the app (roles anon / authenticated) are checked; the dashboard and
-- the service role may set roles. Clients still cannot change their role.
create or replace function public.keep_role() returns trigger
language plpgsql as $$
begin
  if new.role <> old.role
     and current_user in ('anon', 'authenticated')
     and not public.is_staff() then
    raise exception 'role change not allowed';
  end if;
  return new;
end $$;

-- ===== migrations/0008_voice_after_first_request.sql =====
-- 0008 (2026-11-24): voice messages are FREE for everyone, but only after
-- the person's first service request (owner: "so people do not flood me").
-- Not tied to the subscription any more: the subscription is the office
-- service itself (decision 2026-11-24), so no app-store billing applies.
create function public.has_case(uid uuid default auth.uid()) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.requests where user_id = uid)
      or exists (select 1 from public.bookings where user_id = uid)
      or exists (select 1 from public.appointment_requests where user_id = uid)
      or exists (select 1 from public.interpret_requests where user_id = uid);
$$;

drop policy write_own on public.messages;
create policy write_own on public.messages for insert with check (
  sender_id = auth.uid()
  and ((client_id = auth.uid() and from_client
        and (voice_file is null or public.has_case()))
       or (public.is_staff() and not from_client)));

-- ===== migrations/0009_booking_pay_method.sql =====
-- 0009 (2026-11-24): how a consultation is paid (owner). In the office the
-- client chooses online (Stripe/PayPal) or at the office on the day; a remote
-- consultation (call) is paid online only.
alter table public.bookings
  add column pay_method text not null default 'online'
    check (pay_method in ('online', 'office')),
  add constraint remote_pays_online check (pay_method = 'online' or mode = 'office');

-- ===== migrations/0010_shared_files_links.sql =====
-- 0010 (2026-11-24): connecting the app's requests, files and chat.
-- (1) A client may DOWNLOAD a file the office attached for them (the files
--     row was already readable by read_shared_files, the bytes were not).
create policy files_read_shared on storage.objects for select using (
  bucket_id = 'files'
  and exists (select 1 from public.files f where f.path = storage.objects.name));
-- RLS of public.files applies inside: only rows this person may read.

-- (2) The app saves the photos first, then the request: the client links
--     their own file to their own request (nothing else may change).
create policy link_own on public.files for update
  using (user_id = auth.uid())
  with check (user_id = auth.uid()
              and (request_id is null or exists (
                     select 1 from public.requests r where r.id = request_id and r.user_id = auth.uid())));
create function public.files_keep_fields() returns trigger
language plpgsql as $$
begin
  if (to_jsonb(new) - 'request_id') <> (to_jsonb(old) - 'request_id')
     and current_user in ('anon', 'authenticated') then
    raise exception 'only the request link may change';
  end if;
  return new;
end $$;
create trigger files_keep_fields before update on public.files
  for each row execute function public.files_keep_fields();

-- (3) A chat message may be photos only (no text): the old check wanted text
--     or voice. Empty messages are refused by the app; files come right after.
alter table public.messages drop constraint if exists messages_check;

-- ===== migrations/0011_busy_slots_arrange_fee.sql =====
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

-- ===== migrations/0012_public_partners.sql =====
-- 0012 (2026-11-24): translators / specialists on the server.
-- (1) Approved partners are public on purpose (directory, shared link with
--     code, WhatsApp button): only these columns, only approved rows. The
--     view runs with its owner's rights, so the RLS of the table (own rows
--     or staff) does not hide them; the WHERE decides.
create view public.public_partners as
  select a.id, a.kind, a.name, a.city, a.plz, a.languages, a.sworn, a.german_level,
         a.code, a.phone, a.about, a.decided_at
    from public.provider_applications a
   where a.status = 'approved';
grant select on public.public_partners to anon, authenticated;

-- (2) An applicant may take back a pending or refused application (papers
--     go with it); an approved one only through the office.
create policy withdraw_own on public.provider_applications for delete
  using (user_id = auth.uid() and status in ('pending', 'rejected'));

-- ===== migrations/0013_push_tokens.sql =====
-- 0013 (2026-11-24): phone notifications (Firebase Cloud Messaging, free).
-- Each phone of a signed-in person leaves its FCM token here; the Edge
-- Function "push" (service role) reads them to notify. The texts never carry
-- case details, only "you have a new answer" (privacy).
create table public.push_tokens (
  token       text primary key check (length(token) between 20 and 4096),
  user_id     uuid not null references public.profiles on delete cascade,
  platform    text not null check (platform in ('android', 'ios')),
  updated_at  timestamptz not null default now()
);
create index on public.push_tokens (user_id);
alter table public.push_tokens enable row level security;

-- A person registers, refreshes and removes only their own phones. A token
-- that moved to another account (same phone, new sign-in) is taken over.
create policy own_tokens on public.push_tokens for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());

create function public.save_push_token(p_token text, p_platform text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  insert into public.push_tokens (token, user_id, platform, updated_at)
       values (p_token, auth.uid(), p_platform, now())
  on conflict (token) do update
       set user_id = auth.uid(), platform = excluded.platform, updated_at = now();
end $$;
revoke execute on function public.save_push_token(text, text) from anon;

-- ===== migrations/0014_push_triggers.sql =====
-- 0014 (2026-11-24): call the Edge Function "push" when something happens.
-- Needs once, typed by the OWNER in the SQL editor (never in git):
--   select vault.create_secret('<same text as the function secret PUSH_HOOK_SECRET>', 'push_hook_secret');
-- The trigger reads it from the encrypted Vault and sends it as header x-hook;
-- pg_net posts asynchronously, so a slow or failing push never blocks a save.
create extension if not exists pg_net;

create or replace function public.push_hook() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  s text;
begin
  select decrypted_secret into s from vault.decrypted_secrets where name = 'push_hook_secret' limit 1;
  if s is null then return new; end if;  -- not set up: no push, nothing breaks
  perform net.http_post(
    url := 'https://rtiwjqsieakmwzdsstnt.supabase.co/functions/v1/push',
    body := jsonb_build_object(
      'type', tg_op, 'table', tg_table_name, 'record', to_jsonb(new),
      'old_record', case when tg_op = 'UPDATE' then to_jsonb(old) end),
    headers := jsonb_build_object('content-type', 'application/json', 'x-hook', s));
  return new;
end $$;
revoke execute on function public.push_hook() from public, anon, authenticated;

create trigger push_messages after insert on public.messages
  for each row execute function public.push_hook();
create trigger push_request_entries after insert on public.request_entries
  for each row execute function public.push_hook();
create trigger push_requests after insert on public.requests
  for each row execute function public.push_hook();
create trigger push_interpret_status after update of status on public.interpret_requests
  for each row execute function public.push_hook();

-- ===== migrations/0015_booking_payment.sql =====
-- 0015 (2026-11-24): online payment of a consultation (Stripe Checkout:
-- cards, Apple/Google Pay and, when switched on in Stripe, PayPal).
-- Only the server (Edge Functions with the secret key) writes these columns;
-- clients cannot (bookings update = staff only, 0001).
alter table public.bookings
  add column stripe_session text,
  add column paid_at        timestamptz,
  add column payment_ref    text not null default '';

-- ===== migrations/0016_partner_address.sql =====
-- 0016 (2026-11-24): optional office address for translators / partners
-- (owner test round 4). Public only through the approved-partners view.
alter table public.provider_applications
  add column if not exists address text not null default ''
  check (char_length(address) <= 200);

create or replace view public.public_partners as
  select a.id, a.kind, a.name, a.city, a.plz, a.languages, a.sworn, a.german_level,
         a.code, a.phone, a.about, a.decided_at, a.address
    from public.provider_applications a
   where a.status = 'approved';
grant select on public.public_partners to anon, authenticated;

-- ===== migrations/0017_staff_mfa.sql =====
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

-- ===== migrations/0018_staff_mfa_off.sql =====
-- 0018 (2026-11-24): owner turned the staff two-step sign-in OFF ("he is the
-- only admin; only he gives staff rights"). Office rights count with the
-- role alone again, as before 0017. TOTP stays enabled in Auth (unused).
create or replace function public.is_staff() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role in ('staff', 'admin'));
$$;

-- ===== migrations/0019_price_offers.sql =====
-- 0019 (2026-11-24): price offers inside a request (owner: the client tells
-- the case, the office sends a price, the client pays online or at the
-- office, then the work starts). Two new line kinds in the request chat:
--   offer  = staff: amount_cents + body (what is included)
--   answer = client: answer online | office | no (to the newest offer)
-- paid_at / payment_ref on an offer line are written only by the server
-- (Stripe webhook, service key); nobody can update lines through the API.
alter table public.request_entries drop constraint request_entries_kind_check;
alter table public.request_entries add constraint request_entries_kind_check
  check (kind in ('client', 'office', 'note', 'status', 'offer', 'answer'));
alter table public.request_entries
  add column amount_cents integer check (amount_cents is null or amount_cents between 100 and 1000000),
  add column answer       text check (answer is null or answer in ('online', 'office', 'no')),
  add column stripe_session text,
  add column paid_at      timestamptz,
  add column payment_ref  text not null default '';
alter table public.request_entries add constraint offer_has_amount
  check ((kind = 'offer') = (amount_cents is not null));
alter table public.request_entries add constraint answer_has_value
  check ((kind = 'answer') = (answer is not null));

drop policy add_entries on public.request_entries;
create policy add_entries on public.request_entries for insert with check (
  author_id = auth.uid()
  and paid_at is null and stripe_session is null and payment_ref = ''
  and ((kind in ('client', 'answer') and exists (
          select 1 from public.requests r where r.id = request_id and r.user_id = auth.uid()))
       or (kind in ('office', 'note', 'status', 'offer') and public.is_staff())));

-- ===== migrations/0020_terms_rating_push.sql =====
-- 0020 (2026-11-24, owner answers to the role review):
-- (1) translators accept the partner terms when applying (version + time);
-- (2) one-tap rating after a request is done (+1 / -1);
-- (3) push notifications on every step that matters (the Edge Function
--     "push" decides who gets what; see functions/push/index.ts).

-- (1) Partner terms. Old applications keep null; new ones must carry them.
alter table public.provider_applications
  add column terms_version     text,
  add column terms_accepted_at timestamptz;
drop policy add_own on public.provider_applications;
create policy add_own on public.provider_applications for insert
  with check (user_id = auth.uid() and status = 'pending'
              and terms_accepted_at is not null and coalesce(terms_version, '') <> '');

-- (2) Rating: only the client, only his own request, only when done.
alter table public.requests
  add column rating smallint check (rating in (-1, 1));
create or replace function public.rate_request(req uuid, v smallint) returns void
language plpgsql security definer set search_path = public as $$
begin
  if v not in (-1, 1) then raise exception 'bad rating'; end if;
  update public.requests set rating = v
   where id = req and user_id = auth.uid() and status = 'done';
  if not found then raise exception 'not allowed'; end if;
end $$;
revoke execute on function public.rate_request(uuid, smallint) from public, anon;
grant execute on function public.rate_request(uuid, smallint) to authenticated;

-- (3) More push triggers (push_hook() from 0014).
create trigger push_interpret_new after insert on public.interpret_requests
  for each row execute function public.push_hook();
create trigger push_appointment_new after insert on public.appointment_requests
  for each row execute function public.push_hook();
create trigger push_appointment_status after update of status on public.appointment_requests
  for each row execute function public.push_hook();
create trigger push_booking_new after insert on public.bookings
  for each row execute function public.push_hook();
create trigger push_booking_status after update of status on public.bookings
  for each row execute function public.push_hook();
create trigger push_partner_new after insert on public.provider_applications
  for each row execute function public.push_hook();
create trigger push_partner_status after update of status on public.provider_applications
  for each row execute function public.push_hook();

-- ===== migrations/0021_chat_read_wave.sql =====
-- 0021 (2026-11-25, owner: the chat must feel exactly like WhatsApp):
-- (1) read ticks: messages.read_at = when the OTHER side opened the chat.
--     ✓ sent, ✓✓ grey on the server, ✓✓ blue read. Only mark_chat_read()
--     writes it (nobody has an UPDATE policy on messages, and an insert
--     can never bring its own read_at).
-- (2) voice_wave: the bars of a voice message (one digit 0-9 per bar,
--     taken from the microphone level while recording), so both sides see
--     the same waveform. Optional: old messages draw a stable fallback.
-- "عم يكتب…" needs nothing here: it goes over Realtime broadcast only.
alter table public.messages
  add column read_at    timestamptz,
  add column voice_wave text check (voice_wave is null or voice_wave ~ '^[0-9]{1,64}$');

create or replace function public.messages_no_read_at() returns trigger
language plpgsql as $$
begin
  new.read_at := null;
  return new;
end $$;
create trigger messages_no_read_at before insert on public.messages
  for each row execute function public.messages_no_read_at();

-- The client marks the office's lines read, staff mark the client's lines.
-- Returns how many lines changed (0 = nothing new).
create or replace function public.mark_chat_read(p_client uuid) returns integer
language plpgsql security definer set search_path = public as $$
declare n integer := 0;
begin
  if auth.uid() is null then
    raise exception 'not signed in';
  end if;
  if auth.uid() = p_client then
    update public.messages set read_at = now()
      where client_id = p_client and not from_client and read_at is null;
    get diagnostics n = row_count;
  elsif public.is_staff() then
    update public.messages set read_at = now()
      where client_id = p_client and from_client and read_at is null;
    get diagnostics n = row_count;
  end if;
  return n;
end $$;
revoke all on function public.mark_chat_read(uuid) from public, anon;
grant execute on function public.mark_chat_read(uuid) to authenticated;

-- ===== migrations/0022_keep_office_records.sql =====
-- 0022 (2026-11-25, full check): an account that wrote on behalf of the
-- office (chat replies, request answers, internal notes, interpreter
-- lines as office, notes on partner applications) can NOT be deleted:
-- ON DELETE CASCADE would silently erase the office's records from every
-- client conversation. Remove office access by setting the role back to
-- 'client' instead; the records stay. Client accounts delete as before
-- (their own lines go with them, DSGVO Art. 17).
create or replace function public.keep_office_records() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if exists (select 1 from public.messages where sender_id = old.id and not from_client)
     or exists (select 1 from public.request_entries
                where author_id = old.id and kind in ('office', 'note', 'status', 'offer'))
     or exists (select 1 from public.interpret_messages where author_id = old.id and by_role = 'office')
     or exists (select 1 from public.provider_notes where author_id = old.id) then
    raise exception 'account wrote office records: change its role instead of deleting it'
      using errcode = 'P0001';
  end if;
  return old;
end $$;
create trigger keep_office_records before delete on public.profiles
  for each row execute function public.keep_office_records();

-- ===== migrations/0023_calls.sql =====
-- 0023 (2026-11-25, owner: "all work inside the app, no WhatsApp"):
-- in-app VOICE calls between the office and a client.
--
-- Rules (owner 2026-11-25: "either side may start, as soon as it is the
-- call's time"):
-- * The office may ring a client any time (from the client's chat).
-- * A client may ring the office only for their own call consultation,
--   from 5 minutes before its start until 10 minutes after its end. A
--   booking is valid as soon as it is made in a free slot (owner: no office
--   confirmation; the database already refuses a taken slot), so every
--   booking that is not cancelled counts. Every office account rings; the first to answer takes it.
-- * After a call the client may rate it once (thumbs up / down).
-- * Voice only, peer to peer and encrypted (WebRTC, DTLS-SRTP). The server
--   never carries or records the voice: it only passes the two connection
--   descriptions (offer/answer SDP, sent complete, no separate candidates)
--   and keeps the call's times (who, when, how long) for the office.
-- * One live call per client. A ring that nobody answers ends after 45 s
--   (the app ends it; call_start also closes stale rings and calls).
-- * Every change goes through the functions below; nobody has an UPDATE
--   policy, so a client can never change who called or when.

create table public.calls (
  id           uuid primary key default gen_random_uuid(),
  client_id    uuid not null references public.profiles on delete cascade,
  staff_id     uuid references public.profiles on delete set null,
  booking_id   uuid references public.bookings on delete set null,
  caller       text not null default 'office' check (caller in ('office', 'client')),
  status       text not null default 'ringing'
               check (status in ('ringing', 'active', 'ended', 'missed', 'declined', 'failed')),
  offer        text not null check (length(offer) between 10 and 20000),
  answer       text check (answer is null or length(answer) between 10 and 20000),
  created_at   timestamptz not null default now(),
  answered_at  timestamptz,
  ended_at     timestamptz,
  ended_by     uuid references public.profiles on delete set null,
  rating       smallint check (rating in (-1, 1))
);
create index on public.calls (client_id, created_at desc);
create unique index calls_one_live on public.calls (client_id)
  where status in ('ringing', 'active');

alter table public.calls enable row level security;
create policy calls_read on public.calls for select
  using (client_id = auth.uid() or public.is_staff());
-- No insert / update / delete policy: only the functions below write.

-- Stale rings (app closed while ringing) and forgotten calls end by
-- themselves the next time anyone starts a call; logs older than 12 months
-- go at the same moment (no scheduler needed).
create or replace function public.calls_close_stale() returns void
language sql security definer set search_path = public as $$
  update public.calls set status = 'missed', ended_at = now()
    where status = 'ringing' and created_at < now() - interval '60 seconds';
  update public.calls set status = 'ended', ended_at = now()
    where status = 'active' and answered_at < now() - interval '3 hours';
  -- Privacy text: call logs are kept 12 months.
  delete from public.calls where created_at < now() - interval '12 months';
$$;
revoke all on function public.calls_close_stale() from public, anon, authenticated;

-- The client's call consultation that is on now (or null).
create or replace function public.call_booking_now(p_client uuid) returns uuid
language sql stable security definer set search_path = public as $$
  select id from public.bookings
   where user_id = p_client and mode = 'call' and status in ('awaitingPayment', 'confirmed')
     and now() between starts_at - interval '5 minutes' and ends_at + interval '10 minutes'
   order by starts_at limit 1;
$$;
revoke all on function public.call_booking_now(uuid) from public, anon;
grant execute on function public.call_booking_now(uuid) to authenticated;

-- Start a call. Office: rings p_client. Client: p_client must be themself
-- and a call consultation must be on now (it is linked automatically).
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
  if office then
    b := p_booking;
  else
    if p_client <> auth.uid() then
      raise exception 'only the office starts calls' using errcode = '42501';
    end if;
    b := public.call_booking_now(p_client);
    if b is null then
      raise exception 'no call consultation now' using errcode = '42501';
    end if;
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

-- The called side picks up: their connection description goes back.
-- Office call -> only that client; client call -> any office account (the
-- first one takes it and becomes staff_id).
create or replace function public.call_answer(p_call uuid, p_answer text) returns void
language plpgsql security definer set search_path = public as $$
begin
  update public.calls
     set status = 'active', answer = p_answer, answered_at = now(),
         staff_id = case when caller = 'client' then auth.uid() else staff_id end
   where id = p_call
     and ((caller = 'office' and client_id = auth.uid())
       or (caller = 'client' and public.is_staff()))
     and status = 'ringing'
     and created_at > now() - interval '60 seconds';
  if not found then
    raise exception 'call is no longer ringing' using errcode = 'P0001';
  end if;
end $$;

-- Either side ends it. p_how: 'ended' (hang up), 'declined' (client says
-- no while it rings), 'missed' (nobody answered), 'failed' (no connection).
-- A ringing call the office hangs up counts as missed for the client.
create or replace function public.call_end(p_call uuid, p_how text default 'ended') returns text
language plpgsql security definer set search_path = public as $$
declare c public.calls; s text;
begin
  select * into c from public.calls where id = p_call;
  if not found or not (c.client_id = auth.uid() or public.is_staff()) then
    raise exception 'no such call' using errcode = 'P0002';
  end if;
  if c.status not in ('ringing', 'active') then
    return c.status; -- already over: nothing to do (both sides may hang up)
  end if;
  if p_how not in ('ended', 'declined', 'missed', 'failed') then
    raise exception 'bad end' using errcode = '22023';
  end if;
  s := case
         when c.status = 'active' then case when p_how = 'failed' then 'failed' else 'ended' end
         when p_how = 'declined'
              and ((c.caller = 'office' and c.client_id = auth.uid())
                or (c.caller = 'client' and public.is_staff())) then 'declined'
         when p_how = 'failed' then 'failed'
         else 'missed'
       end;
  update public.calls set status = s, ended_at = now(), ended_by = auth.uid() where id = p_call;
  return s;
end $$;

-- One tap after a call that really took place: was it good?
create or replace function public.call_rate(p_call uuid, p_rating smallint) returns void
language plpgsql security definer set search_path = public as $$
begin
  update public.calls set rating = p_rating
   where id = p_call and client_id = auth.uid()
     and answered_at is not null and status in ('ended', 'failed')
     and rating is null and p_rating in (-1, 1);
  if not found then
    raise exception 'cannot rate this call' using errcode = 'P0001';
  end if;
end $$;
revoke all on function public.call_rate(uuid, smallint) from public, anon;
grant execute on function public.call_rate(uuid, smallint) to authenticated;

revoke all on function public.call_start(uuid, text, uuid) from public, anon;
revoke all on function public.call_answer(uuid, text) from public, anon;
revoke all on function public.call_end(uuid, text) from public, anon;
grant execute on function public.call_start(uuid, text, uuid) to authenticated;
grant execute on function public.call_answer(uuid, text) to authenticated;
grant execute on function public.call_end(uuid, text) to authenticated;

-- Call log inside the chat (like WhatsApp): when a call is over the server
-- itself writes one line into the client's chat, so it cannot be faked.
-- messages.call_id marks it (the push function skips these lines).
alter table public.messages add column call_id uuid references public.calls on delete set null;

-- Only the server writes call lines (apps run as authenticated/anon).
create or replace function public.messages_no_call_id() returns trigger
language plpgsql as $$
begin
  if new.call_id is not null and current_user in ('authenticated', 'anon') then
    raise exception 'call lines come from the server only' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger messages_no_call_id before insert on public.messages
  for each row execute function public.messages_no_call_id();

create or replace function public.call_log_line() returns trigger
language plpgsql security definer set search_path = public as $$
declare secs int; body text;
begin
  if new.status in ('ringing', 'active') or old.status not in ('ringing', 'active') then
    return null;
  end if;
  if new.answered_at is not null then
    secs := greatest(0, extract(epoch from (coalesce(new.ended_at, now()) - new.answered_at))::int);
    body := '📞 ' || (secs / 60) || ':' || lpad((secs % 60)::text, 2, '0');
  else
    body := '📞 ' || new.status; -- missed / declined / failed: the app shows the words
  end if;
  insert into public.messages (client_id, sender_id, from_client, body, call_id)
    values (new.client_id,
            case when new.caller = 'client' then new.client_id else coalesce(new.staff_id, new.client_id) end,
            new.caller = 'client', body, new.id);
  return null;
end $$;
revoke all on function public.call_log_line() from public, anon, authenticated;
create trigger call_log_line after update of status on public.calls
  for each row execute function public.call_log_line();

-- Both apps follow the call live (ringing -> active -> ended).
alter publication supabase_realtime add table public.calls;

-- Phone notification "مكتب حلول عم يتصل" / missed call (push_hook from 0014).
create trigger push_call_new after insert on public.calls
  for each row execute function public.push_hook();
create trigger push_call_status after update of status on public.calls
  for each row execute function public.push_hook();

-- ===== migrations/0024_tighten_functions.sql =====
-- 0024 (2026-11-25, final audit + Supabase Security Advisor):
-- (1) Every function in public gets a fixed search_path (lint "Function
--     Search Path Mutable"; 7 trigger helpers had none).
-- (2) Trigger functions are never called directly: nobody outside the
--     database may execute them (PostgreSQL does not check EXECUTE when a
--     trigger fires, so the triggers keep working).
-- (3) purge_interpret_files (deletes due translator papers) was still
--     executable by anon/authenticated through Supabase's explicit grants
--     (0013 only revoked PUBLIC): only the server (service_role) may run it.
-- Left on purpose: RLS helper functions (is_staff, has_case, ...) must stay
-- executable because the policies call them; public_partners stays a
-- definer view (it exposes only public columns of approved partners);
-- btree_gist / pg_net stay in public (moving extensions on a live database
-- is riskier than the lint).

do $$
declare f record;
begin
  for f in
    select p.oid::regprocedure as sig, p.prorettype = 'trigger'::regtype as is_trigger, p.proconfig
      from pg_proc p
      join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public'
       and p.prokind = 'f'
       and not exists (select 1 from pg_depend d where d.objid = p.oid and d.deptype = 'e')
  loop
    if f.proconfig is null or not exists (select 1 from unnest(f.proconfig) x where x like 'search_path=%') then
      execute format('alter function %s set search_path = public', f.sig);
    end if;
    if f.is_trigger then
      execute format('revoke all on function %s from public, anon, authenticated', f.sig);
    end if;
  end loop;
end $$;

revoke all on function public.purge_interpret_files() from public, anon, authenticated;

-- ===== migrations/0025_busy_slots_signed_in.sql =====
-- 0025 (2026-11-25, final audit): busy_slots (start/end of every active
-- booking, no names) was meant for signed-in users only (0011 revoked anon),
-- but Supabase's explicit default grant kept anon able to call it. Visitors
-- must sign in before the booking screen anyway (account gate), so close it.
revoke all on function public.busy_slots(timestamptz, timestamptz) from public, anon;
grant execute on function public.busy_slots(timestamptz, timestamptz) to authenticated;

-- ===== migrations/0026_speed.sql =====
-- 0026 (2026-11-25, owner: "improve the server if it can be improved now"):
-- Supabase Performance Advisor.
-- (1) RLS policies called auth.uid() / auth.jwt() / is_staff() once PER ROW
--     ("Auth RLS Initialization Plan"). Wrapped in (select ...) Postgres
--     computes them once per query. Same meaning, same result.
-- (2) Foreign keys without an index ("Unindexed foreign keys"): lookups and
--     deletes (account deletion, cascades) would scan whole tables.
-- Generic on purpose: it reads the live policies and keys, so it also covers
-- what earlier migrations created. Running it twice changes nothing.

do $$
declare
  p record;
  q text;
  w text;
  stmt text;
begin
  for p in
    select tablename, policyname, cmd, qual, with_check
      from pg_policies
     where schemaname = 'public'
  loop
    q := p.qual;
    w := p.with_check;
    -- Already wrapped once (text shows "SELECT auth.uid()"): leave it.
    if coalesce(q, '') ~* 'select auth\.(uid|jwt)\(\)|select is_staff\(\)'
       or coalesce(w, '') ~* 'select auth\.(uid|jwt)\(\)|select is_staff\(\)' then
      continue;
    end if;
    if coalesce(q, '') !~ '(auth\.(uid|jwt)\(\)|is_staff\(\))'
       and coalesce(w, '') !~ '(auth\.(uid|jwt)\(\)|is_staff\(\))' then
      continue;
    end if;
    q := regexp_replace(q, '(public\.)?is_staff\(\)', '(select public.is_staff())', 'g');
    q := regexp_replace(q, 'auth\.(uid|jwt)\(\)', '(select auth.\1())', 'g');
    w := regexp_replace(w, '(public\.)?is_staff\(\)', '(select public.is_staff())', 'g');
    w := regexp_replace(w, 'auth\.(uid|jwt)\(\)', '(select auth.\1())', 'g');
    stmt := format('alter policy %I on public.%I', p.policyname, p.tablename);
    if q is not null then stmt := stmt || format(' using (%s)', q); end if;
    if w is not null then stmt := stmt || format(' with check (%s)', w); end if;
    execute stmt;
  end loop;
end $$;

do $$
declare
  r record;
  cols text;
begin
  for r in
    select c.conname, c.conrelid, c.conkey
      from pg_constraint c
      join pg_class t on t.oid = c.conrelid
      join pg_namespace n on n.oid = t.relnamespace
     where c.contype = 'f'
       and n.nspname = 'public'
       and not exists (
         select 1 from pg_index i
          where i.indrelid = c.conrelid
            and array_to_string((i.indkey::int2[])[0:array_length(c.conkey, 1) - 1], ',')
                = array_to_string(c.conkey, ','))
  loop
    select string_agg(quote_ident(a.attname), ', ' order by k.ord)
      into cols
      from unnest(r.conkey) with ordinality k(attnum, ord)
      join pg_attribute a on a.attrelid = r.conrelid and a.attnum = k.attnum;
    execute format('create index if not exists %I on %s (%s)',
                   left(r.conname, 55) || '_idx', r.conrelid::regclass, cols);
  end loop;
end $$;

-- ===== migrations/0027_inactive_accounts.sql =====
-- 0027 (2026-11-26, final check): privacy text section 7 promises
-- "inactive accounts are deleted after 3 years, after notice".
-- Activity = newest of: account created, last sign-in, last session refresh
-- (an app that stays signed in refreshes its session, so daily users count
-- as active even without a new sign-in), last own chat line.
-- Month 35 without activity: the office writes ONE chat line (the normal
-- push trigger sends it to the phone) and inactive_warned_at is set.
-- Month 36 + at least 28 days after that notice + still nothing: the Edge
-- Function purge-inactive deletes files + account (like delete-account).
-- Clients only. Any activity after the notice cancels it by itself.
-- Runs monthly through pg_cron -> pg_net -> purge-inactive (x-hook secret).

alter table public.profiles add column if not exists inactive_warned_at timestamptz;

create or replace function public.client_last_active(uid uuid) returns timestamptz
language sql stable security definer set search_path = public, auth as $$
  select greatest(
    (select u.created_at from auth.users u where u.id = uid),
    (select u.last_sign_in_at from auth.users u where u.id = uid),
    (select max(greatest(s.updated_at, s.refreshed_at::timestamptz))
       from auth.sessions s where s.user_id = uid),
    (select max(m.created_at) from public.messages m
       where m.client_id = uid and m.from_client)
  )
$$;

-- Writes the notice lines. Returns how many were written.
create or replace function public.inactive_warn(now_at timestamptz default now())
returns int language plpgsql security definer set search_path = public, auth as $$
declare
  office uuid;
  n int := 0;
  r record;
begin
  select id into office from public.profiles where role = 'admin' order by id limit 1;
  if office is null then return 0; end if;
  for r in
    select p.id, public.client_last_active(p.id) as last_at
    from public.profiles p
    where p.role = 'client'
  loop
    continue when r.last_at is null or r.last_at > now_at - interval '35 months';
    continue when exists (select 1 from public.profiles q
                          where q.id = r.id and q.inactive_warned_at > r.last_at);
    insert into public.messages (client_id, sender_id, from_client, body, created_at)
    values (r.id, office, false,
      'مرحبا 👋 حسابك بتطبيق حلول ألمانيا ما انستعمل من حوالي 3 سنين. إذا ما فتحت التطبيق خلال شهر، منحذف الحساب وكل ملفاته متل ما مكتوب بسياسة الخصوصية. إذا بدك تحتفظ فيه، بس افتح التطبيق.'
      || E'\n\n'
      || 'Hallo, dein Konto in der App Hulul Deutschland wurde seit etwa 3 Jahren nicht benutzt. Wenn du die App nicht innerhalb eines Monats öffnest, löschen wir das Konto mit allen Dateien (Datenschutzerklärung, Punkt 7). Zum Behalten einfach die App öffnen.',
      now_at);
    update public.profiles set inactive_warned_at = now_at where id = r.id;
    n := n + 1;
  end loop;
  return n;
end $$;

-- Accounts that may be deleted now (36 months, notice >= 28 days old and
-- newer than the last activity). Read by purge-inactive only.
create or replace function public.inactive_due(now_at timestamptz default now())
returns setof uuid language sql stable security definer set search_path = public, auth as $$
  select p.id from public.profiles p
  where p.role = 'client'
    and p.inactive_warned_at is not null
    and p.inactive_warned_at <= now_at - interval '28 days'
    and public.client_last_active(p.id) < p.inactive_warned_at
    and public.client_last_active(p.id) <= now_at - interval '36 months'
$$;

revoke execute on function public.client_last_active(uuid) from public, anon, authenticated;
revoke execute on function public.inactive_warn(timestamptz) from public, anon, authenticated;
revoke execute on function public.inactive_due(timestamptz) from public, anon, authenticated;
do $$ begin
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    grant execute on function public.inactive_warn(timestamptz) to service_role;
    grant execute on function public.inactive_due(timestamptz) to service_role;
  end if;
end $$;

-- Monthly job (only where pg_cron + pg_net exist, i.e. on Supabase).
do $$ begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron')
     and exists (select 1 from pg_extension where extname = 'pg_net') then
    create extension if not exists pg_cron;
    perform cron.unschedule(jobid) from cron.job where jobname = 'purge-inactive';
    perform cron.schedule('purge-inactive', '0 4 1 * *', $job$
      select net.http_post(
        url := 'https://rtiwjqsieakmwzdsstnt.supabase.co/functions/v1/purge-inactive',
        body := '{}'::jsonb,
        headers := jsonb_build_object('content-type', 'application/json', 'x-hook',
          (select decrypted_secret from vault.decrypted_secrets where name = 'push_hook_secret' limit 1)))
    $job$);
  end if;
end $$;


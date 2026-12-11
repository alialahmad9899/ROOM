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

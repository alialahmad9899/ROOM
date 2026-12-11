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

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

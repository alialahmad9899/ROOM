-- 0039 (round 19, owner 2026-12-09, admin dashboard point 1):
-- one message from the office to ALL clients ("المكتب مسكّر بالعطلة").
-- Every signed-in person reads live rows; only staff write; a delete is
-- soft (deleted_at). Insert -> push to every client phone (push_hook).
-- Office news only, never client data (said in the app's compose page).
begin;

create table if not exists public.announcements (
  id          uuid primary key default gen_random_uuid(),
  title       text not null check (char_length(title) between 1 and 80),
  body        text not null check (char_length(body) between 1 and 1000),
  until       date,
  created_at  timestamptz not null default now(),
  created_by  uuid default auth.uid() references public.profiles (id) on delete set null,
  deleted_at  timestamptz
);

alter table public.announcements enable row level security;

drop policy if exists ann_read on public.announcements;
create policy ann_read on public.announcements for select to authenticated
  using (deleted_at is null or public.is_staff());

drop policy if exists ann_staff_insert on public.announcements;
create policy ann_staff_insert on public.announcements for insert to authenticated
  with check (public.is_staff());

drop policy if exists ann_staff_update on public.announcements;
create policy ann_staff_update on public.announcements for update to authenticated
  using (public.is_staff()) with check (public.is_staff());

revoke all on public.announcements from anon;
grant select, insert, update on public.announcements to authenticated;

drop trigger if exists push_announcements on public.announcements;
create trigger push_announcements after insert on public.announcements
  for each row execute function public.push_hook();

do $$ begin
  if not exists (select 1 from pg_publication_tables
                  where pubname = 'supabase_realtime' and tablename = 'announcements') then
    alter publication supabase_realtime add table public.announcements;
  end if;
end $$;

commit;

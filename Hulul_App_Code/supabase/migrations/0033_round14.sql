-- 0033 (owner round 14, 2026-12-04)
-- 1. A booking in a free slot confirms itself (no_overlap already refuses a
--    taken slot). Payment is a separate fact: paid_at.
-- 2. The general conversation is for subscribers only. Everyone may write
--    inside their own booking's conversation (body starts with
--    "[Termin:<booking id>]") until the booking's end; after that it is closed.
-- 3. The office files a chat message (text, files, voice) into a client's
--    request, or into a new request with a topic.
-- 4. Assistants: only the admin gives or takes office rights.
-- Re-runnable.

-- ------------------------------------------------------------ 1. auto confirm
drop policy if exists add_own on public.bookings;
create policy add_own on public.bookings for insert with check (
  user_id = auth.uid() and status in ('awaitingPayment', 'confirmed') and starts_at > now());

create or replace function public.booking_auto_confirm() returns trigger
language plpgsql as $$
begin
  if new.status = 'awaitingPayment' then
    new.status := 'confirmed';
  end if;
  return new;
end $$;
drop trigger if exists bookings_auto_confirm on public.bookings;
create trigger bookings_auto_confirm before insert on public.bookings
  for each row execute function public.booking_auto_confirm();

-- ------------------------------------------------------------ 2. who may write
create or replace function public.client_may_write(p_body text) returns boolean
language sql stable security definer set search_path = public as $$
  select public.is_subscriber()
      or exists (select 1 from public.bookings b
                 where b.user_id = auth.uid()
                   and b.status <> 'cancelled'
                   and b.ends_at > now()
                   and coalesce(p_body, '') like '[Termin:' || b.id::text || ']%');
$$;
revoke all on function public.client_may_write(text) from public, anon;
grant execute on function public.client_may_write(text) to authenticated;

drop policy if exists write_own on public.messages;
create policy write_own on public.messages for insert with check (
  sender_id = auth.uid()
  and ((client_id = auth.uid() and from_client and public.client_may_write(body))
       or (public.is_staff() and not from_client)));

-- ------------------------------------------------------------ 3. file a message
-- p_request = an existing request of the same client, or null = new request
-- with p_agency as its topic and p_title (made by the app). Returns the request id.
drop function if exists public.file_message(uuid, uuid, text);
create or replace function public.file_message(p_message uuid, p_request uuid, p_agency text, p_title text)
returns uuid
language plpgsql security definer set search_path = public as $$
declare
  m record;
  v uuid;
  e uuid;
  txt text;
begin
  if not public.is_staff() then
    raise exception 'staff only' using errcode = '42501';
  end if;
  select * into m from public.messages where id = p_message;
  if not found then
    raise exception 'unknown message' using errcode = 'P0002';
  end if;
  -- Without the hidden marks ([Termin:..], [Unterlagen] ...).
  txt := trim(regexp_replace(m.body, '^\[[^\]]*\] ?', ''));
  if p_request is null then
    insert into public.requests (user_id, kind, title, details, urgent, agency)
      values (m.client_id, 'letter',
              left(coalesce(nullif(trim(p_title), ''), 'Post'), 80),
              left(txt, 2000), false, coalesce(nullif(p_agency, ''), 'other'))
      returning id into v;
  else
    select id into v from public.requests where id = p_request and user_id = m.client_id;
    if v is null then
      raise exception 'request of another client' using errcode = '42501';
    end if;
  end if;
  insert into public.request_entries (request_id, author_id, kind, body)
    values (v, m.sender_id, case when m.from_client then 'client' else 'office' end,
            left(coalesce(nullif(txt, ''), '…'), 2000))
    returning id into e;
  insert into public.request_entry_files (entry_id, file_id)
    select e, mf.file_id from public.message_files mf where mf.message_id = p_message
    on conflict do nothing;
  if m.voice_file is not null then
    insert into public.request_entry_files (entry_id, file_id) values (e, m.voice_file)
      on conflict do nothing;
  end if;
  return v;
end $$;
revoke all on function public.file_message(uuid, uuid, text, text) from public, anon;
grant execute on function public.file_message(uuid, uuid, text, text) to authenticated;

-- ------------------------------------------------------------ 4. assistants
create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;

-- Only the admin changes roles (staff could before).
create or replace function public.keep_role() returns trigger
language plpgsql as $$
begin
  if new.role <> old.role and not public.is_admin() then
    raise exception 'role change not allowed';
  end if;
  return new;
end $$;

create or replace function public.admin_staff_list()
returns table (id uuid, name text, email text, role text)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_admin() then
    raise exception 'admin only' using errcode = '42501';
  end if;
  return query
    select p.id, p.name, u.email::text, p.role
    from public.profiles p join auth.users u on u.id = p.id
    where p.role in ('staff', 'admin')
    order by p.role, p.name;
end $$;
revoke all on function public.admin_staff_list() from public, anon;
grant execute on function public.admin_staff_list() to authenticated;

-- p_on true = assistant (staff), false = back to client.
-- Result: 'ok', 'no_account' (the e-mail has not signed in yet), 'admin'
-- (an admin is never changed here), 'self'.
create or replace function public.admin_set_staff(p_email text, p_on boolean)
returns text
language plpgsql security definer set search_path = public as $$
declare
  uid uuid;
  r text;
begin
  if not public.is_admin() then
    raise exception 'admin only' using errcode = '42501';
  end if;
  select u.id into uid from auth.users u where lower(u.email) = lower(trim(p_email));
  if uid is null then return 'no_account'; end if;
  if uid = auth.uid() then return 'self'; end if;
  select role into r from public.profiles where id = uid;
  if r = 'admin' then return 'admin'; end if;
  update public.profiles set role = case when p_on then 'staff' else 'client' end where id = uid;
  return 'ok';
end $$;
revoke all on function public.admin_set_staff(text, boolean) from public, anon;
grant execute on function public.admin_set_staff(text, boolean) to authenticated;

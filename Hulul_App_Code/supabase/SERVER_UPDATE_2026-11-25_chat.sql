-- Server update 2026-11-25 (chat like WhatsApp + office records kept): migrations 0021 + 0022.
-- Paste into the SQL Editor of project hulul-app and press Run ONCE. The app works without it until then.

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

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

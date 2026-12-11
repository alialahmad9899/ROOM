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

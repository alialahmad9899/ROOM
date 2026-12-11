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

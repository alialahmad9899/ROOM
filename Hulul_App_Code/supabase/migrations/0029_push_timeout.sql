-- 0029 (2026-12-01): pg_net gave up after 5 s (default) while the push
-- function was still starting (cold start + Google token): give it 20 s.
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
    headers := jsonb_build_object('content-type', 'application/json', 'x-hook', s),
    timeout_milliseconds := 20000);
  return new;
end $$;
revoke execute on function public.push_hook() from public, anon, authenticated;

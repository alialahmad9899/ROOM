-- Server update 2026-11-26: 0027 inactive accounts (privacy 7). Run ONCE in SQL Editor, then deploy Edge Function purge-inactive (Verify JWT OFF).
begin;
-- 0027 (2026-11-26, final check): privacy text section 7 promises
-- "inactive accounts are deleted after 3 years, after notice".
-- Activity = newest of: account created, last sign-in, last session refresh
-- (an app that stays signed in refreshes its session, so daily users count
-- as active even without a new sign-in), last own chat line.
-- Month 35 without activity: the office writes ONE chat line (the normal
-- push trigger sends it to the phone) and inactive_warned_at is set.
-- Month 36 + at least 28 days after that notice + still nothing: the Edge
-- Function purge-inactive deletes files + account (like delete-account).
-- Clients only. Any activity after the notice cancels it by itself.
-- Runs monthly through pg_cron -> pg_net -> purge-inactive (x-hook secret).

alter table public.profiles add column if not exists inactive_warned_at timestamptz;

create or replace function public.client_last_active(uid uuid) returns timestamptz
language sql stable security definer set search_path = public, auth as $$
  select greatest(
    (select u.created_at from auth.users u where u.id = uid),
    (select u.last_sign_in_at from auth.users u where u.id = uid),
    (select max(greatest(s.updated_at, s.refreshed_at::timestamptz))
       from auth.sessions s where s.user_id = uid),
    (select max(m.created_at) from public.messages m
       where m.client_id = uid and m.from_client)
  )
$$;

-- Writes the notice lines. Returns how many were written.
create or replace function public.inactive_warn(now_at timestamptz default now())
returns int language plpgsql security definer set search_path = public, auth as $$
declare
  office uuid;
  n int := 0;
  r record;
begin
  select id into office from public.profiles where role = 'admin' order by id limit 1;
  if office is null then return 0; end if;
  for r in
    select p.id, public.client_last_active(p.id) as last_at
    from public.profiles p
    where p.role = 'client'
  loop
    continue when r.last_at is null or r.last_at > now_at - interval '35 months';
    continue when exists (select 1 from public.profiles q
                          where q.id = r.id and q.inactive_warned_at > r.last_at);
    insert into public.messages (client_id, sender_id, from_client, body, created_at)
    values (r.id, office, false,
      'مرحبا 👋 حسابك بتطبيق حلول ألمانيا ما انستعمل من حوالي 3 سنين. إذا ما فتحت التطبيق خلال شهر، منحذف الحساب وكل ملفاته متل ما مكتوب بسياسة الخصوصية. إذا بدك تحتفظ فيه، بس افتح التطبيق.'
      || E'\n\n'
      || 'Hallo, dein Konto in der App Hulul Deutschland wurde seit etwa 3 Jahren nicht benutzt. Wenn du die App nicht innerhalb eines Monats öffnest, löschen wir das Konto mit allen Dateien (Datenschutzerklärung, Punkt 7). Zum Behalten einfach die App öffnen.',
      now_at);
    update public.profiles set inactive_warned_at = now_at where id = r.id;
    n := n + 1;
  end loop;
  return n;
end $$;

-- Accounts that may be deleted now (36 months, notice >= 28 days old and
-- newer than the last activity). Read by purge-inactive only.
create or replace function public.inactive_due(now_at timestamptz default now())
returns setof uuid language sql stable security definer set search_path = public, auth as $$
  select p.id from public.profiles p
  where p.role = 'client'
    and p.inactive_warned_at is not null
    and p.inactive_warned_at <= now_at - interval '28 days'
    and public.client_last_active(p.id) < p.inactive_warned_at
    and public.client_last_active(p.id) <= now_at - interval '36 months'
$$;

revoke execute on function public.client_last_active(uuid) from public, anon, authenticated;
revoke execute on function public.inactive_warn(timestamptz) from public, anon, authenticated;
revoke execute on function public.inactive_due(timestamptz) from public, anon, authenticated;
do $$ begin
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    grant execute on function public.inactive_warn(timestamptz) to service_role;
    grant execute on function public.inactive_due(timestamptz) to service_role;
  end if;
end $$;

-- Monthly job (only where pg_cron + pg_net exist, i.e. on Supabase).
do $$ begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron')
     and exists (select 1 from pg_extension where extname = 'pg_net') then
    create extension if not exists pg_cron;
    perform cron.unschedule(jobid) from cron.job where jobname = 'purge-inactive';
    perform cron.schedule('purge-inactive', '0 4 1 * *', $job$
      select net.http_post(
        url := 'https://rtiwjqsieakmwzdsstnt.supabase.co/functions/v1/purge-inactive',
        body := '{}'::jsonb,
        headers := jsonb_build_object('content-type', 'application/json', 'x-hook',
          (select decrypted_secret from vault.decrypted_secrets where name = 'push_hook_secret' limit 1)))
    $job$);
  end if;
end $$;
commit;

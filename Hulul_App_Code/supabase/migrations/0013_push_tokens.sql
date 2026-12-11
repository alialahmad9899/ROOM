-- 0013 (2026-11-24): phone notifications (Firebase Cloud Messaging, free).
-- Each phone of a signed-in person leaves its FCM token here; the Edge
-- Function "push" (service role) reads them to notify. The texts never carry
-- case details, only "you have a new answer" (privacy).
create table public.push_tokens (
  token       text primary key check (length(token) between 20 and 4096),
  user_id     uuid not null references public.profiles on delete cascade,
  platform    text not null check (platform in ('android', 'ios')),
  updated_at  timestamptz not null default now()
);
create index on public.push_tokens (user_id);
alter table public.push_tokens enable row level security;

-- A person registers, refreshes and removes only their own phones. A token
-- that moved to another account (same phone, new sign-in) is taken over.
create policy own_tokens on public.push_tokens for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());

create function public.save_push_token(p_token text, p_platform text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  insert into public.push_tokens (token, user_id, platform, updated_at)
       values (p_token, auth.uid(), p_platform, now())
  on conflict (token) do update
       set user_id = auth.uid(), platform = excluded.platform, updated_at = now();
end $$;
revoke execute on function public.save_push_token(text, text) from anon;

-- Server update 2026-11-25 (in-app voice calls, both directions, rating, chat call lines): migration 0023. Paste into the SQL Editor of project hulul-app and press Run ONCE. Then redeploy the Edge Function push and deploy the new function turn (verify JWT ON).
-- 0023 (2026-11-25, owner: "all work inside the app, no WhatsApp"):
-- in-app VOICE calls between the office and a client.
--
-- Rules (owner 2026-11-25: "either side may start, as soon as it is the
-- call's time"):
-- * The office may ring a client any time (from the client's chat).
-- * A client may ring the office only for their own confirmed call
--   consultation, from 5 minutes before its start until 10 minutes after its
--   end. Every office account rings; the first to answer takes it.
-- * After a call the client may rate it once (thumbs up / down).
-- * Voice only, peer to peer and encrypted (WebRTC, DTLS-SRTP). The server
--   never carries or records the voice: it only passes the two connection
--   descriptions (offer/answer SDP, sent complete, no separate candidates)
--   and keeps the call's times (who, when, how long) for the office.
-- * One live call per client. A ring that nobody answers ends after 45 s
--   (the app ends it; call_start also closes stale rings and calls).
-- * Every change goes through the functions below; nobody has an UPDATE
--   policy, so a client can never change who called or when.

create table public.calls (
  id           uuid primary key default gen_random_uuid(),
  client_id    uuid not null references public.profiles on delete cascade,
  staff_id     uuid references public.profiles on delete set null,
  booking_id   uuid references public.bookings on delete set null,
  caller       text not null default 'office' check (caller in ('office', 'client')),
  status       text not null default 'ringing'
               check (status in ('ringing', 'active', 'ended', 'missed', 'declined', 'failed')),
  offer        text not null check (length(offer) between 10 and 20000),
  answer       text check (answer is null or length(answer) between 10 and 20000),
  created_at   timestamptz not null default now(),
  answered_at  timestamptz,
  ended_at     timestamptz,
  ended_by     uuid references public.profiles on delete set null,
  rating       smallint check (rating in (-1, 1))
);
create index on public.calls (client_id, created_at desc);
create unique index calls_one_live on public.calls (client_id)
  where status in ('ringing', 'active');

alter table public.calls enable row level security;
create policy calls_read on public.calls for select
  using (client_id = auth.uid() or public.is_staff());
-- No insert / update / delete policy: only the functions below write.

-- Stale rings (app closed while ringing) and forgotten calls end by
-- themselves the next time anyone starts a call; logs older than 12 months
-- go at the same moment (no scheduler needed).
create or replace function public.calls_close_stale() returns void
language sql security definer set search_path = public as $$
  update public.calls set status = 'missed', ended_at = now()
    where status = 'ringing' and created_at < now() - interval '60 seconds';
  update public.calls set status = 'ended', ended_at = now()
    where status = 'active' and answered_at < now() - interval '3 hours';
  -- Privacy text: call logs are kept 12 months.
  delete from public.calls where created_at < now() - interval '12 months';
$$;
revoke all on function public.calls_close_stale() from public, anon, authenticated;

-- The client's call consultation that is on now (or null).
create or replace function public.call_booking_now(p_client uuid) returns uuid
language sql stable security definer set search_path = public as $$
  select id from public.bookings
   where user_id = p_client and mode = 'call' and status = 'confirmed'
     and now() between starts_at - interval '5 minutes' and ends_at + interval '10 minutes'
   order by starts_at limit 1;
$$;
revoke all on function public.call_booking_now(uuid) from public, anon;
grant execute on function public.call_booking_now(uuid) to authenticated;

-- Start a call. Office: rings p_client. Client: p_client must be themself
-- and a call consultation must be on now (it is linked automatically).
create or replace function public.call_start(p_client uuid, p_offer text, p_booking uuid default null)
returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid; b uuid; office boolean;
begin
  if auth.uid() is null then
    raise exception 'not signed in' using errcode = '42501';
  end if;
  office := public.is_staff();
  if not exists (select 1 from public.profiles where id = p_client and role = 'client') then
    raise exception 'unknown client' using errcode = 'P0002';
  end if;
  if office then
    b := p_booking;
  else
    if p_client <> auth.uid() then
      raise exception 'only the office starts calls' using errcode = '42501';
    end if;
    b := public.call_booking_now(p_client);
    if b is null then
      raise exception 'no call consultation now' using errcode = '42501';
    end if;
  end if;
  perform public.calls_close_stale();
  if exists (select 1 from public.calls where client_id = p_client and status in ('ringing', 'active')) then
    raise exception 'client is already in a call' using errcode = 'P0001';
  end if;
  insert into public.calls (client_id, staff_id, booking_id, caller, offer)
    values (p_client, case when office then auth.uid() end, b,
            case when office then 'office' else 'client' end, p_offer)
    returning id into v;
  return v;
end $$;

-- The called side picks up: their connection description goes back.
-- Office call -> only that client; client call -> any office account (the
-- first one takes it and becomes staff_id).
create or replace function public.call_answer(p_call uuid, p_answer text) returns void
language plpgsql security definer set search_path = public as $$
begin
  update public.calls
     set status = 'active', answer = p_answer, answered_at = now(),
         staff_id = case when caller = 'client' then auth.uid() else staff_id end
   where id = p_call
     and ((caller = 'office' and client_id = auth.uid())
       or (caller = 'client' and public.is_staff()))
     and status = 'ringing'
     and created_at > now() - interval '60 seconds';
  if not found then
    raise exception 'call is no longer ringing' using errcode = 'P0001';
  end if;
end $$;

-- Either side ends it. p_how: 'ended' (hang up), 'declined' (client says
-- no while it rings), 'missed' (nobody answered), 'failed' (no connection).
-- A ringing call the office hangs up counts as missed for the client.
create or replace function public.call_end(p_call uuid, p_how text default 'ended') returns text
language plpgsql security definer set search_path = public as $$
declare c public.calls; s text;
begin
  select * into c from public.calls where id = p_call;
  if not found or not (c.client_id = auth.uid() or public.is_staff()) then
    raise exception 'no such call' using errcode = 'P0002';
  end if;
  if c.status not in ('ringing', 'active') then
    return c.status; -- already over: nothing to do (both sides may hang up)
  end if;
  if p_how not in ('ended', 'declined', 'missed', 'failed') then
    raise exception 'bad end' using errcode = '22023';
  end if;
  s := case
         when c.status = 'active' then case when p_how = 'failed' then 'failed' else 'ended' end
         when p_how = 'declined'
              and ((c.caller = 'office' and c.client_id = auth.uid())
                or (c.caller = 'client' and public.is_staff())) then 'declined'
         when p_how = 'failed' then 'failed'
         else 'missed'
       end;
  update public.calls set status = s, ended_at = now(), ended_by = auth.uid() where id = p_call;
  return s;
end $$;

-- One tap after a call that really took place: was it good?
create or replace function public.call_rate(p_call uuid, p_rating smallint) returns void
language plpgsql security definer set search_path = public as $$
begin
  update public.calls set rating = p_rating
   where id = p_call and client_id = auth.uid()
     and answered_at is not null and status in ('ended', 'failed')
     and rating is null and p_rating in (-1, 1);
  if not found then
    raise exception 'cannot rate this call' using errcode = 'P0001';
  end if;
end $$;
revoke all on function public.call_rate(uuid, smallint) from public, anon;
grant execute on function public.call_rate(uuid, smallint) to authenticated;

revoke all on function public.call_start(uuid, text, uuid) from public, anon;
revoke all on function public.call_answer(uuid, text) from public, anon;
revoke all on function public.call_end(uuid, text) from public, anon;
grant execute on function public.call_start(uuid, text, uuid) to authenticated;
grant execute on function public.call_answer(uuid, text) to authenticated;
grant execute on function public.call_end(uuid, text) to authenticated;

-- Call log inside the chat (like WhatsApp): when a call is over the server
-- itself writes one line into the client's chat, so it cannot be faked.
-- messages.call_id marks it (the push function skips these lines).
alter table public.messages add column call_id uuid references public.calls on delete set null;

-- Only the server writes call lines (apps run as authenticated/anon).
create or replace function public.messages_no_call_id() returns trigger
language plpgsql as $$
begin
  if new.call_id is not null and current_user in ('authenticated', 'anon') then
    raise exception 'call lines come from the server only' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger messages_no_call_id before insert on public.messages
  for each row execute function public.messages_no_call_id();

create or replace function public.call_log_line() returns trigger
language plpgsql security definer set search_path = public as $$
declare secs int; body text;
begin
  if new.status in ('ringing', 'active') or old.status not in ('ringing', 'active') then
    return null;
  end if;
  if new.answered_at is not null then
    secs := greatest(0, extract(epoch from (coalesce(new.ended_at, now()) - new.answered_at))::int);
    body := '📞 ' || (secs / 60) || ':' || lpad((secs % 60)::text, 2, '0');
  else
    body := '📞 ' || new.status; -- missed / declined / failed: the app shows the words
  end if;
  insert into public.messages (client_id, sender_id, from_client, body, call_id)
    values (new.client_id,
            case when new.caller = 'client' then new.client_id else coalesce(new.staff_id, new.client_id) end,
            new.caller = 'client', body, new.id);
  return null;
end $$;
revoke all on function public.call_log_line() from public, anon, authenticated;
create trigger call_log_line after update of status on public.calls
  for each row execute function public.call_log_line();

-- Both apps follow the call live (ringing -> active -> ended).
alter publication supabase_realtime add table public.calls;

-- Phone notification "مكتب حلول عم يتصل" / missed call (push_hook from 0014).
create trigger push_call_new after insert on public.calls
  for each row execute function public.push_hook();
create trigger push_call_status after update of status on public.calls
  for each row execute function public.push_hook();

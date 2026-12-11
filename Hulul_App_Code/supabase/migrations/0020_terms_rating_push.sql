-- 0020 (2026-11-24, owner answers to the role review):
-- (1) translators accept the partner terms when applying (version + time);
-- (2) one-tap rating after a request is done (+1 / -1);
-- (3) push notifications on every step that matters (the Edge Function
--     "push" decides who gets what; see functions/push/index.ts).

-- (1) Partner terms. Old applications keep null; new ones must carry them.
alter table public.provider_applications
  add column terms_version     text,
  add column terms_accepted_at timestamptz;
drop policy add_own on public.provider_applications;
create policy add_own on public.provider_applications for insert
  with check (user_id = auth.uid() and status = 'pending'
              and terms_accepted_at is not null and coalesce(terms_version, '') <> '');

-- (2) Rating: only the client, only his own request, only when done.
alter table public.requests
  add column rating smallint check (rating in (-1, 1));
create or replace function public.rate_request(req uuid, v smallint) returns void
language plpgsql security definer set search_path = public as $$
begin
  if v not in (-1, 1) then raise exception 'bad rating'; end if;
  update public.requests set rating = v
   where id = req and user_id = auth.uid() and status = 'done';
  if not found then raise exception 'not allowed'; end if;
end $$;
revoke execute on function public.rate_request(uuid, smallint) from public, anon;
grant execute on function public.rate_request(uuid, smallint) to authenticated;

-- (3) More push triggers (push_hook() from 0014).
create trigger push_interpret_new after insert on public.interpret_requests
  for each row execute function public.push_hook();
create trigger push_appointment_new after insert on public.appointment_requests
  for each row execute function public.push_hook();
create trigger push_appointment_status after update of status on public.appointment_requests
  for each row execute function public.push_hook();
create trigger push_booking_new after insert on public.bookings
  for each row execute function public.push_hook();
create trigger push_booking_status after update of status on public.bookings
  for each row execute function public.push_hook();
create trigger push_partner_new after insert on public.provider_applications
  for each row execute function public.push_hook();
create trigger push_partner_status after update of status on public.provider_applications
  for each row execute function public.push_hook();

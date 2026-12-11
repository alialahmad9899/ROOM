-- 0018 (2026-11-24): owner turned the staff two-step sign-in OFF ("he is the
-- only admin; only he gives staff rights"). Office rights count with the
-- role alone again, as before 0017. TOTP stays enabled in Auth (unused).
create or replace function public.is_staff() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role in ('staff', 'admin'));
$$;

-- 0019 (2026-11-24): price offers inside a request (owner: the client tells
-- the case, the office sends a price, the client pays online or at the
-- office, then the work starts). Two new line kinds in the request chat:
--   offer  = staff: amount_cents + body (what is included)
--   answer = client: answer online | office | no (to the newest offer)
-- paid_at / payment_ref on an offer line are written only by the server
-- (Stripe webhook, service key); nobody can update lines through the API.
alter table public.request_entries drop constraint request_entries_kind_check;
alter table public.request_entries add constraint request_entries_kind_check
  check (kind in ('client', 'office', 'note', 'status', 'offer', 'answer'));
alter table public.request_entries
  add column amount_cents integer check (amount_cents is null or amount_cents between 100 and 1000000),
  add column answer       text check (answer is null or answer in ('online', 'office', 'no')),
  add column stripe_session text,
  add column paid_at      timestamptz,
  add column payment_ref  text not null default '';
alter table public.request_entries add constraint offer_has_amount
  check ((kind = 'offer') = (amount_cents is not null));
alter table public.request_entries add constraint answer_has_value
  check ((kind = 'answer') = (answer is not null));

drop policy add_entries on public.request_entries;
create policy add_entries on public.request_entries for insert with check (
  author_id = auth.uid()
  and paid_at is null and stripe_session is null and payment_ref = ''
  and ((kind in ('client', 'answer') and exists (
          select 1 from public.requests r where r.id = request_id and r.user_id = auth.uid()))
       or (kind in ('office', 'note', 'status', 'offer') and public.is_staff())));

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


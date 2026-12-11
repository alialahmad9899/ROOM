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

-- 0015 (2026-11-24): online payment of a consultation (Stripe Checkout:
-- cards, Apple/Google Pay and, when switched on in Stripe, PayPal).
-- Only the server (Edge Functions with the secret key) writes these columns;
-- clients cannot (bookings update = staff only, 0001).
alter table public.bookings
  add column stripe_session text,
  add column paid_at        timestamptz,
  add column payment_ref    text not null default '';

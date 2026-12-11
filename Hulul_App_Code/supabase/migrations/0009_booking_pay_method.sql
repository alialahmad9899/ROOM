-- 0009 (2026-11-24): how a consultation is paid (owner). In the office the
-- client chooses online (Stripe/PayPal) or at the office on the day; a remote
-- consultation (call) is paid online only.
alter table public.bookings
  add column pay_method text not null default 'online'
    check (pay_method in ('online', 'office')),
  add constraint remote_pays_online check (pay_method = 'online' or mode = 'office');

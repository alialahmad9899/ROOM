-- 0018 (2026-11-24): owner turned the staff two-step sign-in OFF ("he is the
-- only admin; only he gives staff rights"). Office rights count with the
-- role alone again, as before 0017. TOTP stays enabled in Auth (unused).
create or replace function public.is_staff() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role in ('staff', 'admin'));
$$;

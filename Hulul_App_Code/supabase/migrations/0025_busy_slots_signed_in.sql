-- 0025 (2026-11-25, final audit): busy_slots (start/end of every active
-- booking, no names) was meant for signed-in users only (0011 revoked anon),
-- but Supabase's explicit default grant kept anon able to call it. Visitors
-- must sign in before the booking screen anyway (account gate), so close it.
revoke all on function public.busy_slots(timestamptz, timestamptz) from public, anon;
grant execute on function public.busy_slots(timestamptz, timestamptz) to authenticated;

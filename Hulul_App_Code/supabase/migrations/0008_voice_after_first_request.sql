-- 0008 (2026-11-24): voice messages are FREE for everyone, but only after
-- the person's first service request (owner: "so people do not flood me").
-- Not tied to the subscription any more: the subscription is the office
-- service itself (decision 2026-11-24), so no app-store billing applies.
create function public.has_case(uid uuid default auth.uid()) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.requests where user_id = uid)
      or exists (select 1 from public.bookings where user_id = uid)
      or exists (select 1 from public.appointment_requests where user_id = uid)
      or exists (select 1 from public.interpret_requests where user_id = uid);
$$;

drop policy write_own on public.messages;
create policy write_own on public.messages for insert with check (
  sender_id = auth.uid()
  and ((client_id = auth.uid() and from_client
        and (voice_file is null or public.has_case()))
       or (public.is_staff() and not from_client)));

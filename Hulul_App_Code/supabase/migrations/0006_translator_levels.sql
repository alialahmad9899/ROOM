-- 0006 (2026-11-23): not only sworn translators (owner): optional German
-- level B1..C2, school in Germany, native, degree – shown to clients.
-- Owner, same day: NO sorting by level or sworn status, everyone free to
-- choose; a partner only needs the language. (Not yet applied anywhere, so
-- this file is the final rule, not a later reversal.)

alter table public.provider_applications
  add column german_level text
    check (german_level in ('b1', 'b2', 'c1', 'c2', 'school', 'native', 'degree'));

create function public.partner_fits(req public.interpret_requests, me public.provider_applications)
returns boolean language sql immutable as $$
  select req.language = any (me.languages);
$$;

-- Partner sees open requests in his languages (plus his own).
drop policy partner_read on public.interpret_requests;
create policy partner_read on public.interpret_requests for select using (
  public.my_partner() is not null and (
    provider_id = public.my_partner()
    or (status = 'searching'
        and (wanted_provider is null or wanted_provider = public.my_partner())
        and public.partner_fits(interpret_requests,
              (select a from public.provider_applications a where a.id = public.my_partner())))));

create or replace function public.partner_take(req uuid, p_price text, p_due date, p_note text)
returns void language plpgsql security definer set search_path = public as $$
declare me public.provider_applications;
begin
  select * into me from public.provider_applications where id = public.my_partner();
  if me.id is null then raise exception 'not a partner'; end if;
  update public.interpret_requests r
     set status = 'offered', provider_id = me.id, offer_name = me.name,
         offer_phone = me.phone, price = coalesce(p_price, ''), due_date = p_due,
         offer_note = coalesce(p_note, '')
   where r.id = req and r.status = 'searching'
     and (r.wanted_provider is null or r.wanted_provider = me.id)
     and public.partner_fits(r, me);
  if not found then raise exception 'not available'; end if;
end $$;

-- Papers: client + partners the request is open for (same rule as above).
create or replace function public.may_read_interpret_file(fid uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
      select 1 from public.interpret_files f
        join public.interpret_requests r on r.id = f.request_id
       where f.file_id = fid and (
         r.user_id = auth.uid()
         or (r.share_consent_at is not null and public.my_partner() is not null and (
               r.provider_id = public.my_partner()
               or (r.status = 'searching'
                   and (r.wanted_provider is null or r.wanted_provider = public.my_partner())
                   and public.partner_fits(r,
                         (select a from public.provider_applications a where a.id = public.my_partner())))))))
    or exists (
      select 1 from public.interpret_message_files mf
        join public.interpret_messages m on m.id = mf.message_id
       where mf.file_id = fid and public.interpret_party(m.request_id) in ('client', 'translator'));
$$;

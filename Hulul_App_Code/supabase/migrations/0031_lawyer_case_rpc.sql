-- 0031 (owner 2026-12-01): office turns a request into a case with a lawyer,
-- or opens a new case for a client (e.g. after a consultation). Staff only.
-- The client then confirms consent in the case before papers go out.
create or replace function public.convert_to_lawyer_case(p_request uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_staff() then
    raise exception 'staff only' using errcode = '42501';
  end if;
  update public.requests set kind = 'lawyerCase' where id = p_request;
  if not found then raise exception 'unknown request' using errcode = 'P0002'; end if;
  insert into public.request_entries (request_id, author_id, kind, body)
    values (p_request, auth.uid(), 'office',
      'حوّلنا طلبك لقضية مع محامي. افتح الطلب ووافق على مشاركة أوراقك مع المحامي لنكمّل.');
end $$;
revoke all on function public.convert_to_lawyer_case(uuid) from public, anon;
grant execute on function public.convert_to_lawyer_case(uuid) to authenticated;

create or replace function public.open_lawyer_case(p_client uuid, p_title text) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid;
begin
  if not public.is_staff() then
    raise exception 'staff only' using errcode = '42501';
  end if;
  if not exists (select 1 from public.profiles where id = p_client and role = 'client') then
    raise exception 'unknown client' using errcode = 'P0002';
  end if;
  insert into public.requests (user_id, kind, title, details, urgent, agency)
    values (p_client, 'lawyerCase', left(coalesce(nullif(trim(p_title), ''), 'Anwaltsfall'), 80), '', false, 'other')
    returning id into v;
  insert into public.request_entries (request_id, author_id, kind, body)
    values (v, auth.uid(), 'office',
      'فتحنالك قضية مع محامي. افتح الطلب ووافق على مشاركة أوراقك مع المحامي لنكمّل.');
  return v;
end $$;
revoke all on function public.open_lawyer_case(uuid, text) from public, anon;
grant execute on function public.open_lawyer_case(uuid, text) to authenticated;

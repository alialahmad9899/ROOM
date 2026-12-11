-- 0005 (2026-11-23): founding partners. City (any city, Leipzig first),
-- sworn flag, personal code for clients, free period. No payment in the app:
-- a partner fee only by separate written agreement after the free period.

alter table public.provider_applications
  add column city   text not null default 'Leipzig' check (length(city) between 2 and 80),
  add column sworn  boolean not null default false,
  add column code   text unique check (code ~ '^[A-Z]{3}-[0-9]{4}$'),
  add column free_until date;

-- Approval stamps decided_at and the free period (90 days).
create function public.partner_decided() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.status <> old.status and new.status in ('approved', 'rejected') then
    new.decided_at := now();
    if new.status = 'approved' and new.free_until is null then
      -- Free months start at launch (1.1.2027) at the earliest.
      new.free_until := (greatest(now(), timestamptz '2027-01-01') + interval '90 days')::date;
    end if;
  end if;
  return new;
end $$;
create trigger provider_decided before update on public.provider_applications
  for each row execute function public.partner_decided();

-- Applicants cannot set their own free period.
drop policy add_own on public.provider_applications;
create policy add_own on public.provider_applications for insert
  with check (user_id = auth.uid() and status = 'pending' and free_until is null);

-- A client typed a code: only an approved translator's id and name come back.
create function public.partner_by_code(p_code text) returns table (id uuid, name text)
language sql stable security definer set search_path = public as $$
  select a.id, a.name from public.provider_applications a
   where a.status = 'approved' and a.kind = 'translator'
     and regexp_replace(upper(a.code), '[^A-Z0-9]', '', 'g')
       = regexp_replace(upper(p_code), '[^A-Z0-9]', '', 'g')
     and length(regexp_replace(p_code, '[^A-Za-z0-9]', '', 'g')) >= 5;
$$;

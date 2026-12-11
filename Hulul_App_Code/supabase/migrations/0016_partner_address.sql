-- 0016 (2026-11-24): optional office address for translators / partners
-- (owner test round 4). Public only through the approved-partners view.
alter table public.provider_applications
  add column if not exists address text not null default ''
  check (char_length(address) <= 200);

create or replace view public.public_partners as
  select a.id, a.kind, a.name, a.city, a.plz, a.languages, a.sworn, a.german_level,
         a.code, a.phone, a.about, a.decided_at, a.address
    from public.provider_applications a
   where a.status = 'approved';
grant select on public.public_partners to anon, authenticated;

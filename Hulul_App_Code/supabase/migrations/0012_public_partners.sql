-- 0012 (2026-11-24): translators / specialists on the server.
-- (1) Approved partners are public on purpose (directory, shared link with
--     code, WhatsApp button): only these columns, only approved rows. The
--     view runs with its owner's rights, so the RLS of the table (own rows
--     or staff) does not hide them; the WHERE decides.
create view public.public_partners as
  select a.id, a.kind, a.name, a.city, a.plz, a.languages, a.sworn, a.german_level,
         a.code, a.phone, a.about, a.decided_at
    from public.provider_applications a
   where a.status = 'approved';
grant select on public.public_partners to anon, authenticated;

-- (2) An applicant may take back a pending or refused application (papers
--     go with it); an approved one only through the office.
create policy withdraw_own on public.provider_applications for delete
  using (user_id = auth.uid() and status in ('pending', 'rejected'));

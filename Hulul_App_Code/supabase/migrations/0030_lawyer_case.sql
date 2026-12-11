-- 0030 (owner 2026-12-01): new request kind "lawyerCase" = Hulul follows a
-- case with a lawyer from the office (contact, explain, translate letters).
alter table public.requests drop constraint if exists requests_kind_check;
alter table public.requests add constraint requests_kind_check
  check (kind in ('letter', 'application', 'other', 'lawyerCase'));

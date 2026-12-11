-- Round 16 (owner 2026-12-06): the office sees the client's city next to the name.
-- Free text, optional. The app works with or without this column
-- (it retries without it), so applying it later breaks nothing.
alter table public.profiles
  add column if not exists city text not null default '' check (length(city) <= 80);

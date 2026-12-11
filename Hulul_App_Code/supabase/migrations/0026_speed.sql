-- 0026 (2026-11-25, owner: "improve the server if it can be improved now"):
-- Supabase Performance Advisor.
-- (1) RLS policies called auth.uid() / auth.jwt() / is_staff() once PER ROW
--     ("Auth RLS Initialization Plan"). Wrapped in (select ...) Postgres
--     computes them once per query. Same meaning, same result.
-- (2) Foreign keys without an index ("Unindexed foreign keys"): lookups and
--     deletes (account deletion, cascades) would scan whole tables.
-- Generic on purpose: it reads the live policies and keys, so it also covers
-- what earlier migrations created. Running it twice changes nothing.

do $$
declare
  p record;
  q text;
  w text;
  stmt text;
begin
  for p in
    select tablename, policyname, cmd, qual, with_check
      from pg_policies
     where schemaname = 'public'
  loop
    q := p.qual;
    w := p.with_check;
    -- Already wrapped once (text shows "SELECT auth.uid()"): leave it.
    if coalesce(q, '') ~* 'select auth\.(uid|jwt)\(\)|select is_staff\(\)'
       or coalesce(w, '') ~* 'select auth\.(uid|jwt)\(\)|select is_staff\(\)' then
      continue;
    end if;
    if coalesce(q, '') !~ '(auth\.(uid|jwt)\(\)|is_staff\(\))'
       and coalesce(w, '') !~ '(auth\.(uid|jwt)\(\)|is_staff\(\))' then
      continue;
    end if;
    q := regexp_replace(q, '(public\.)?is_staff\(\)', '(select public.is_staff())', 'g');
    q := regexp_replace(q, 'auth\.(uid|jwt)\(\)', '(select auth.\1())', 'g');
    w := regexp_replace(w, '(public\.)?is_staff\(\)', '(select public.is_staff())', 'g');
    w := regexp_replace(w, 'auth\.(uid|jwt)\(\)', '(select auth.\1())', 'g');
    stmt := format('alter policy %I on public.%I', p.policyname, p.tablename);
    if q is not null then stmt := stmt || format(' using (%s)', q); end if;
    if w is not null then stmt := stmt || format(' with check (%s)', w); end if;
    execute stmt;
  end loop;
end $$;

do $$
declare
  r record;
  cols text;
begin
  for r in
    select c.conname, c.conrelid, c.conkey
      from pg_constraint c
      join pg_class t on t.oid = c.conrelid
      join pg_namespace n on n.oid = t.relnamespace
     where c.contype = 'f'
       and n.nspname = 'public'
       and not exists (
         select 1 from pg_index i
          where i.indrelid = c.conrelid
            and array_to_string((i.indkey::int2[])[0:array_length(c.conkey, 1) - 1], ',')
                = array_to_string(c.conkey, ','))
  loop
    select string_agg(quote_ident(a.attname), ', ' order by k.ord)
      into cols
      from unnest(r.conkey) with ordinality k(attnum, ord)
      join pg_attribute a on a.attrelid = r.conrelid and a.attnum = k.attnum;
    execute format('create index if not exists %I on %s (%s)',
                   left(r.conname, 55) || '_idx', r.conrelid::regclass, cols);
  end loop;
end $$;

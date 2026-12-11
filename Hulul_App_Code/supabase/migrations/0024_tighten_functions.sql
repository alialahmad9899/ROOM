-- 0024 (2026-11-25, final audit + Supabase Security Advisor):
-- (1) Every function in public gets a fixed search_path (lint "Function
--     Search Path Mutable"; 7 trigger helpers had none).
-- (2) Trigger functions are never called directly: nobody outside the
--     database may execute them (PostgreSQL does not check EXECUTE when a
--     trigger fires, so the triggers keep working).
-- (3) purge_interpret_files (deletes due translator papers) was still
--     executable by anon/authenticated through Supabase's explicit grants
--     (0013 only revoked PUBLIC): only the server (service_role) may run it.
-- Left on purpose: RLS helper functions (is_staff, has_case, ...) must stay
-- executable because the policies call them; public_partners stays a
-- definer view (it exposes only public columns of approved partners);
-- btree_gist / pg_net stay in public (moving extensions on a live database
-- is riskier than the lint).

do $$
declare f record;
begin
  for f in
    select p.oid::regprocedure as sig, p.prorettype = 'trigger'::regtype as is_trigger, p.proconfig
      from pg_proc p
      join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public'
       and p.prokind = 'f'
       and not exists (select 1 from pg_depend d where d.objid = p.oid and d.deptype = 'e')
  loop
    if f.proconfig is null or not exists (select 1 from unnest(f.proconfig) x where x like 'search_path=%') then
      execute format('alter function %s set search_path = public', f.sig);
    end if;
    if f.is_trigger then
      execute format('revoke all on function %s from public, anon, authenticated', f.sig);
    end if;
  end loop;
end $$;

revoke all on function public.purge_interpret_files() from public, anon, authenticated;

-- Is anything open that shouldn't be? Run at the END of a restore, in the same transaction, by
-- both the restore drill and a real rebuild: any problem raises an error, so the whole restore
-- rolls back instead of leaving a project that's open. It only reads.
--
-- These rules hold for every version of Big Bucks, so an old backup can be checked too:
--   * anon (anyone on the internet) and PUBLIC: no table, view, sequence or column, and one
--     function, ping (the health check);
--   * the app's sign-ins (authenticated) and the server (service_role): only ever SELECT;
--   * nobody but the owner and the backup login may look inside the private schema;
--   * row-level security is on for every table in public;
--   * what only the owner may run by hand (the reset, the launch, the production mark, …) is open
--     to no other role, the backup login included;
--   * a table or function made later isn't opened by itself (Supabase's default access is off).
-- It can't know which functions a signed-in kid may run: the drill checks that by comparing
-- every permission with the backup's, line by line.
do $check$
declare
  v_problems text[];
begin
  with grants as (
    select n.nspname || '.' || c.relname as obj, c.relkind::text as kind, a.grantee, a.privilege_type as priv
      from pg_class c join pg_namespace n on n.oid = c.relnamespace
     cross join lateral aclexplode(coalesce(c.relacl,
             acldefault(case when c.relkind = 'S' then 's' else 'r' end::"char", c.relowner))) a
     where n.nspname in ('public', 'private') and c.relkind in ('r', 'p', 'v', 'm', 'f', 'S')
       and a.grantee <> c.relowner
    union all
    select n.nspname || '.' || c.relname || '.' || t.attname, 'column', a.grantee, a.privilege_type
      from pg_attribute t join pg_class c on c.oid = t.attrelid join pg_namespace n on n.oid = c.relnamespace
     cross join lateral aclexplode(t.attacl) a
     where n.nspname in ('public', 'private') and a.grantee <> c.relowner
  ),
  who as (
    select g.*, case when g.grantee = 0 then 'PUBLIC' else g.grantee::regrole::text end as grantee_name from grants g
  ),
  problems as (
    select 1 as k, grantee_name || ' can ' || priv || ' ' || obj as p
      from who where grantee_name in ('PUBLIC', 'anon')
    union all
    select 2, grantee_name || ' can ' || priv || ' ' || obj
      from who where grantee_name in ('authenticated', 'service_role') and priv <> 'SELECT'
    union all
    select 3, case when a.grantee = 0 then 'PUBLIC' else 'anon' end || ' can run ' || f.oid::regprocedure::text
              || case when f.prosecdef then ' (with the owner''s powers)' else '' end
      from pg_proc f join pg_namespace n on n.oid = f.pronamespace
     cross join lateral aclexplode(coalesce(f.proacl, acldefault('f', f.proowner))) a
     where n.nspname in ('public', 'private') and (a.grantee = 0 or a.grantee = 'anon'::regrole)
       and not (n.nspname = 'public' and f.proname = 'ping' and a.grantee <> 0)
    union all
    select 4, r.rolname || ' can look inside the private schema'
      from pg_roles r join pg_namespace n on n.nspname = 'private'
     where r.rolname in ('anon', 'authenticated', 'service_role') and has_schema_privilege(r.oid, n.oid, 'USAGE')
    union all
    select 5, 'row-level security is off on public.' || c.relname
      from pg_class c join pg_namespace n on n.oid = c.relnamespace
     where n.nspname = 'public' and c.relkind in ('r', 'p') and not c.relrowsecurity
    union all
    select 6, 'anything new of kind "' || d.defaclobjtype::text || '" would be opened to '
              || case when a.grantee = 0 then 'PUBLIC' else a.grantee::regrole::text end || ' (' || a.privilege_type || ')'
      from pg_default_acl d left join pg_namespace n on n.oid = d.defaclnamespace
     cross join lateral aclexplode(d.defaclacl) a
     where d.defaclrole = 'postgres'::regrole and (d.defaclnamespace = 0 or n.nspname in ('public', 'private'))
       and (a.grantee = 0 or a.grantee::regrole::text in ('anon', 'authenticated', 'service_role'))
    union all
    select 7, r.rolname || ' can run ' || f.oid::regprocedure::text || ', which is for the owner only'
      from pg_proc f join pg_namespace n on n.oid = f.pronamespace cross join pg_roles r
     where n.nspname = 'public'
       and f.proname in ('mark_launched', 'prelaunch_reset', 'mark_production', 'after_restore', 'set_backup_login')
       and r.rolname in ('anon', 'authenticated', 'service_role', 'backup_reader')
       and has_function_privilege(r.oid, f.oid, 'EXECUTE')
  )
  select array_agg(distinct p order by p) into v_problems from problems;

  if v_problems is not null then
    raise exception 'PERMISSIONS: FAIL. % thing(s) are open that must not be, so nothing was restored: %',
      cardinality(v_problems),
      array_to_string(v_problems[1:12], '; ')
        || case when cardinality(v_problems) > 12 then '; and ' || cardinality(v_problems) - 12 || ' more' else '' end;
  end if;
  raise notice 'PERMISSIONS: PASS. Nothing is open that must not be.';
end $check$;

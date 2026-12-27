-- What a new Supabase project needs BEFORE a backup's schema.sql is loaded. Both the restore
-- drill (npm run restore:drill) and a real rebuild (RUNBOOK, "Rebuilding production from a
-- backup") load this exact file first.

-- 1. What a new project doesn't have yet: the backup login (the schema's grants name it) and
--    the two extensions Big Bucks turns on itself.
do $$ begin
  if not exists (select 1 from pg_roles where rolname = 'backup_reader') then
    create role backup_reader nologin bypassrls;
  end if;
end $$;
create extension if not exists pg_cron with schema pg_catalog;
create extension if not exists pg_net with schema extensions;

-- 2. Supabase's default access OFF. A new project gives anon, authenticated and service_role
--    everything on whatever is created in public. Production switched that off on day one
--    (20261002040000_rls.sql), but a backup can't carry it: pg_dump writes down what is
--    granted, never a default that was taken away. Without these lines a rebuilt project is
--    open to anyone on the internet (found on Dec 26, 2026, in a local dry run).
--    They only affect what's created after them, so they must come before schema.sql.
alter default privileges for role postgres in schema public revoke all on tables from anon, authenticated, service_role;
alter default privileges for role postgres in schema public revoke all on sequences from anon, authenticated, service_role;
alter default privileges for role postgres in schema public revoke all on functions from anon, authenticated, service_role;

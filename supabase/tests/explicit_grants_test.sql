-- Every table, view and sequence in public has exactly the grants we chose, per role (Dad,
-- 2026-10-20). From Oct 30 Supabase no longer grants new public tables to anon, authenticated and
-- service_role by itself, and a rebuild from migrations (local reset, CI, restore drill, a new
-- project) must give exactly production's grants. Any table added later without its grants fails
-- here: add its grants in the migration that creates it, and its row below.
begin;
select plan(9);

create temp table expected (obj text, grantee text, privilege text);
insert into expected values
  ('account_balances', 'authenticated', 'SELECT'),
  ('account_balances', 'backup_reader', 'SELECT'),
  ('account_balances', 'service_role', 'SELECT'),
  ('accounts', 'authenticated', 'SELECT'),
  ('accounts', 'backup_reader', 'SELECT'),
  ('accounts', 'service_role', 'SELECT'),
  ('agreement_signatures', 'authenticated', 'SELECT'),
  ('agreement_signatures', 'backup_reader', 'SELECT'),
  ('agreement_signatures', 'service_role', 'SELECT'),
  ('agreement_signatures_id_seq', 'backup_reader', 'SELECT'),
  ('agreement_versions', 'authenticated', 'SELECT'),
  ('agreement_versions', 'backup_reader', 'SELECT'),
  ('agreement_versions', 'service_role', 'SELECT'),
  ('alerts', 'authenticated', 'SELECT'),
  ('alerts', 'backup_reader', 'SELECT'),
  ('alerts', 'service_role', 'SELECT'),
  ('alerts_id_seq', 'backup_reader', 'SELECT'),
  ('badge_kinds', 'authenticated', 'SELECT'),
  ('badge_kinds', 'backup_reader', 'SELECT'),
  ('badge_kinds', 'service_role', 'SELECT'),
  ('badges', 'authenticated', 'SELECT'),
  ('badges', 'backup_reader', 'SELECT'),
  ('badges', 'service_role', 'SELECT'),
  ('badges_id_seq', 'backup_reader', 'SELECT'),
  -- ('cancellations', 'authenticated'): a column list since R5, checked in hidden_columns_test.sql.
  ('cancellations', 'backup_reader', 'SELECT'),
  ('cancellations', 'service_role', 'SELECT'),
  ('cancellations_id_seq', 'backup_reader', 'SELECT'),
  ('fund_positions', 'authenticated', 'SELECT'),
  ('fund_positions', 'backup_reader', 'SELECT'),
  ('fund_positions', 'service_role', 'SELECT'),
  ('fund_price_corrections', 'authenticated', 'SELECT'),
  ('fund_price_corrections', 'backup_reader', 'SELECT'),
  ('fund_price_corrections', 'service_role', 'SELECT'),
  ('fund_price_corrections_id_seq', 'backup_reader', 'SELECT'),
  ('fund_prices', 'authenticated', 'SELECT'),
  ('fund_prices', 'backup_reader', 'SELECT'),
  ('fund_prices', 'service_role', 'SELECT'),
  ('fund_splits', 'authenticated', 'SELECT'),
  ('fund_splits', 'backup_reader', 'SELECT'),
  ('fund_splits', 'service_role', 'SELECT'),
  ('funds', 'authenticated', 'SELECT'),
  ('funds', 'backup_reader', 'SELECT'),
  ('funds', 'service_role', 'SELECT'),
  ('gic_holdings', 'authenticated', 'SELECT'),
  ('gic_holdings', 'backup_reader', 'SELECT'),
  ('gic_holdings', 'service_role', 'SELECT'),
  ('gic_holdings_id_seq', 'backup_reader', 'SELECT'),
  ('gic_positions', 'authenticated', 'SELECT'),
  ('gic_positions', 'backup_reader', 'SELECT'),
  ('gic_positions', 'service_role', 'SELECT'),
  ('glossary', 'authenticated', 'SELECT'),
  ('glossary', 'backup_reader', 'SELECT'),
  ('glossary', 'service_role', 'SELECT'),
  ('goals', 'authenticated', 'SELECT'),
  ('goals', 'backup_reader', 'SELECT'),
  ('goals', 'service_role', 'SELECT'),
  ('goals_id_seq', 'backup_reader', 'SELECT'),
  ('interest_accruals', 'authenticated', 'SELECT'),
  ('interest_accruals', 'backup_reader', 'SELECT'),
  ('interest_accruals', 'service_role', 'SELECT'),
  ('job_runs', 'authenticated', 'SELECT'),
  ('job_runs', 'backup_reader', 'SELECT'),
  ('job_runs', 'service_role', 'SELECT'),
  ('job_runs_id_seq', 'backup_reader', 'SELECT'),
  ('login_attempts', 'authenticated', 'SELECT'),
  ('login_attempts', 'backup_reader', 'SELECT'),
  ('login_attempts', 'service_role', 'SELECT'),
  ('login_attempts_id_seq', 'backup_reader', 'SELECT'),
  ('market_holidays', 'authenticated', 'SELECT'),
  ('market_holidays', 'backup_reader', 'SELECT'),
  ('market_holidays', 'service_role', 'SELECT'),
  ('notes', 'authenticated', 'SELECT'),
  ('notes', 'backup_reader', 'SELECT'),
  ('notes', 'service_role', 'SELECT'),
  ('notes_id_seq', 'backup_reader', 'SELECT'),
  ('notifications', 'authenticated', 'SELECT'),
  ('notifications', 'backup_reader', 'SELECT'),
  ('notifications', 'service_role', 'SELECT'),
  ('notifications_id_seq', 'backup_reader', 'SELECT'),
  ('outbox', 'authenticated', 'SELECT'),
  ('outbox', 'backup_reader', 'SELECT'),
  ('outbox', 'service_role', 'SELECT'),
  ('outbox_id_seq', 'backup_reader', 'SELECT'),
  ('parent_actions', 'authenticated', 'SELECT'),
  ('parent_actions', 'backup_reader', 'SELECT'),
  ('parent_actions', 'service_role', 'SELECT'),
  ('parent_actions_id_seq', 'backup_reader', 'SELECT'),
  ('prelaunch_resets', 'authenticated', 'SELECT'),
  ('prelaunch_resets', 'backup_reader', 'SELECT'),
  ('prelaunch_resets_id_seq', 'backup_reader', 'SELECT'),
  ('price_calls', 'authenticated', 'SELECT'),
  ('price_calls', 'backup_reader', 'SELECT'),
  ('price_calls', 'service_role', 'SELECT'),
  ('price_calls_id_seq', 'backup_reader', 'SELECT'),
  ('price_observations', 'authenticated', 'SELECT'),
  ('price_observations', 'backup_reader', 'SELECT'),
  ('price_observations', 'service_role', 'SELECT'),
  ('price_observations_id_seq', 'backup_reader', 'SELECT'),
  ('profiles', 'authenticated', 'SELECT'),
  ('profiles', 'backup_reader', 'SELECT'),
  ('profiles', 'service_role', 'SELECT'),
  -- ('questions', 'authenticated'): a column list since R5, checked in hidden_columns_test.sql.
  ('questions', 'backup_reader', 'SELECT'),
  ('questions', 'service_role', 'SELECT'),
  ('questions_id_seq', 'backup_reader', 'SELECT'),
  -- ('rates', 'authenticated'): a column list since R5, checked in hidden_columns_test.sql.
  ('rates', 'backup_reader', 'SELECT'),
  ('rates', 'service_role', 'SELECT'),
  ('rates_id_seq', 'backup_reader', 'SELECT'),
  -- ('requests', 'authenticated'): a column list since R5, checked in hidden_columns_test.sql.
  ('requests', 'backup_reader', 'SELECT'),
  ('requests', 'service_role', 'SELECT'),
  ('requests_id_seq', 'backup_reader', 'SELECT'),
  ('screen_errors', 'authenticated', 'SELECT'),
  ('screen_errors', 'backup_reader', 'SELECT'),
  ('screen_errors', 'service_role', 'SELECT'),
  ('screen_errors_id_seq', 'backup_reader', 'SELECT'),
  ('sell_reflections', 'authenticated', 'SELECT'),
  ('sell_reflections', 'backup_reader', 'SELECT'),
  ('sell_reflections', 'service_role', 'SELECT'),
  -- ('settings', 'authenticated'): a column list since R5, checked in hidden_columns_test.sql.
  ('settings', 'backup_reader', 'SELECT'),
  ('settings', 'service_role', 'SELECT'),
  ('settings_id_seq', 'backup_reader', 'SELECT'),
  ('close_fix_dividend_parts', 'authenticated', 'SELECT'),
  ('close_fix_dividend_parts', 'backup_reader', 'SELECT'),
  ('close_fix_dividend_parts', 'service_role', 'SELECT'),
  ('close_fix_dividend_parts_id_seq', 'backup_reader', 'SELECT'),
  ('close_fix_lines', 'authenticated', 'SELECT'),
  ('close_fix_lines', 'backup_reader', 'SELECT'),
  ('close_fix_lines', 'service_role', 'SELECT'),
  ('close_fix_lines_id_seq', 'backup_reader', 'SELECT'),
  ('trade_failures', 'authenticated', 'SELECT'),
  ('trade_failures', 'backup_reader', 'SELECT'),
  ('trade_failures', 'service_role', 'SELECT'),
  ('trade_failures_id_seq', 'backup_reader', 'SELECT'),
  -- ('transactions', 'authenticated'): a column list since R5, checked in hidden_columns_test.sql.
  ('transactions', 'backup_reader', 'SELECT'),
  ('transactions', 'service_role', 'SELECT'),
  ('transactions_id_seq', 'backup_reader', 'SELECT'),
  ('whats_new_features', 'authenticated', 'SELECT'),
  ('whats_new_features', 'backup_reader', 'SELECT'),
  ('whats_new_features', 'service_role', 'SELECT'),
  ('whats_new_seen', 'authenticated', 'SELECT'),
  ('whats_new_seen', 'backup_reader', 'SELECT'),
  ('whats_new_seen', 'service_role', 'SELECT'),
  ('wishlist_items', 'authenticated', 'SELECT'),
  ('wishlist_items', 'backup_reader', 'SELECT'),
  ('wishlist_items', 'service_role', 'SELECT'),
  ('wishlist_parent_marks', 'authenticated', 'SELECT'),
  ('wishlist_parent_marks', 'backup_reader', 'SELECT'),
  ('wishlist_parent_marks', 'service_role', 'SELECT'),
  ('wishlist_photos', 'authenticated', 'SELECT'),
  ('wishlist_photos', 'backup_reader', 'SELECT'),
  ('wishlist_photos', 'service_role', 'SELECT');

create temp table actual as
select c.relname::text as obj, a.grantee::regrole::text as grantee, a.privilege_type::text as privilege
  from pg_class c
  join pg_namespace n on n.oid = c.relnamespace
 cross join lateral aclexplode(coalesce(c.relacl, acldefault(case when c.relkind = 'S' then 's' else 'r' end::"char", c.relowner))) a
 where n.nspname = 'public' and c.relkind in ('r', 'p', 'v', 'm', 'S') and a.grantee <> c.relowner and a.grantee <> 0;

select set_eq('select obj, grantee, privilege from actual', 'select obj, grantee, privilege from expected',
  'every table, view and sequence in public has exactly its expected grants, role by role');

select is_empty($$
  select c.relname from pg_class c join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public' and c.relkind in ('r', 'p', 'v', 'm')
     and c.relname not in (select obj from actual)
$$, 'no table or view in public is left without grants');

select is_empty($$
  select c.relname from pg_class c join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public' and c.relkind in ('r', 'p', 'v', 'm', 'S')
     and c.relname not in (select obj from expected)
$$, 'every table, view and sequence in public is listed here (a new one needs its row)');

select is_empty($$
  select c.relname from pg_class c join pg_namespace n on n.oid = c.relnamespace
   cross join lateral aclexplode(c.relacl) a
   where n.nspname = 'public' and (a.grantee = 0 or a.grantee = 'anon'::regrole)
$$, 'anon and PUBLIC have nothing on any table, view or sequence');

select is_empty($$
  select privilege from actual where privilege <> 'SELECT'
$$, 'nobody can write to a table directly: every grant is SELECT');

-- Functions: anon may run only the health check's ping; nothing is open to PUBLIC.
select set_eq($$
  select p.proname::text from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   cross join lateral aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) a
   where n.nspname = 'public' and (a.grantee = 0 or a.grantee = 'anon'::regrole)
$$, array['ping'], 'anon can run only ping, and PUBLIC can run nothing');

-- The reconcile check and its pieces, the kept old check included (block 2, M1 (d)), are owner only:
-- the nightly reaches them only through reconcile(), never directly.
select is_empty($$
  select p.oid::regprocedure::text || ' / ' || r.rolname
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   cross join pg_roles r
   where n.nspname = 'public'
     and p.proname in ('reconcile_account_core', 'reconcile_account_core_previous', 'dividend_unit_days', 'dividend_unit_days_check')
     and r.rolname in ('anon', 'authenticated', 'service_role')
     and has_function_privilege(r.oid, p.oid, 'EXECUTE')
$$, 'the reconcile check, the kept old check and the unit-days functions are owner only');

-- What only the database owner may run, by hand in the SQL Editor (Dad, 2026-12-26: mark_launched).
select is((select count(*)::int from pg_proc p join pg_namespace n on n.oid = p.pronamespace
            where n.nspname = 'public'
              and p.proname in ('mark_launched', 'prelaunch_reset', 'mark_production', 'after_restore', 'set_backup_login')), 5,
  'the five owner-only functions are all there');
select is_empty($$
  select p.oid::regprocedure::text || ' / ' || r.rolname
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   cross join pg_roles r
   where n.nspname = 'public'
     and p.proname in ('mark_launched', 'prelaunch_reset', 'mark_production', 'after_restore', 'set_backup_login')
     and r.rolname in ('anon', 'authenticated', 'service_role', 'backup_reader')
     and has_function_privilege(r.oid, p.oid, 'EXECUTE')
$$, '...and nobody but the owner may run them');

select * from finish();
rollback;

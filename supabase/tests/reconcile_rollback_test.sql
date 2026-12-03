-- Block 2, M1 (d), Dad's condition 3: the old reconcile check stays recoverable. The kept function is
-- the committed body byte for byte, and the rollback (supabase/rollback/reconcile_previous.sql, the
-- same statements as below) gives it back its name, after which reconcile runs on it.
begin;
select plan(6);

-- The committed body of reconcile_account_core (20261114000000_fix_dividends.sql), fingerprinted.
select is(md5((select prosrc from pg_proc where oid = 'public.reconcile_account_core_previous(uuid, date, date, date)'::regprocedure)),
  '1aaa951557745b625963d79739e9fcba', 'the kept old check is the committed one, byte for byte');
select isnt(md5((select prosrc from pg_proc where oid = 'public.reconcile_account_core(uuid, date, date, date)'::regprocedure)),
  '1aaa951557745b625963d79739e9fcba', 'the check in use is the fast one');

-- supabase/rollback/reconcile_previous.sql:
alter function public.reconcile_account_core(uuid, date, date, date) rename to reconcile_account_core_fast;
alter function public.reconcile_account_core_previous(uuid, date, date, date) rename to reconcile_account_core;
revoke all on function public.reconcile_account_core(uuid, date, date, date) from public, anon, authenticated, service_role;
revoke all on function public.reconcile_account_core_fast(uuid, date, date, date) from public, anon, authenticated, service_role;

select is(md5((select prosrc from pg_proc where oid = 'public.reconcile_account_core(uuid, date, date, date)'::regprocedure)),
  '1aaa951557745b625963d79739e9fcba', 'after the rollback, the check in use is the committed one');
select ok((select prosrc from pg_proc where oid = 'public.reconcile_account_core(uuid, date, date, date)'::regprocedure)
            like '%public.dividend_unit_days(p_account%', '... calling the posting calculation, as before');
select lives_ok($$select public.reconcile(public.app_today())$$, 'reconcile runs on it');
select is((select count(*)::int from pg_roles r where r.rolname in ('anon', 'authenticated', 'service_role')
             and has_function_privilege(r.oid, 'public.reconcile_account_core(uuid, date, date, date)', 'EXECUTE')),
  0, 'still owner only');

select * from finish();
rollback;

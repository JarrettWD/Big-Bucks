-- R6: reconcile's known limits, written down as tests.
--   * T1 (Moose, Dec 8): reconcile's section 7, "no posting key used twice", can't fire while the unique
--     rule on transactions.posting_key stands. It stays as a second look, labelled to say so; the rule
--     itself is tested in close_fix_test.sql.
--   * Fable's test 7: reconcile should report a quarter's dividend that was never paid. It doesn't yet
--     (Fable 3.4, on the after-launch list), so the test is marked "to do": it runs and shows as a
--     known failure, without failing the suite. When 3.4 is built, it must pass and the "to do" goes.
begin;
select plan(2);

-- 1. Section 7's label ---------------------------------------------------------------------------------

select ok((select p.prosrc from pg_proc p
            where p.oid = 'public.reconcile_account_core(uuid, date, date, date)'::regprocedure)
          like '%a second look: it can''t fire while the unique rule on posting_key stands%',
  'reconcile''s "posted twice" section says it can''t fire while the unique rule stands');

-- 2. Fable's test 7: a missed dividend -----------------------------------------------------------------

create schema tests;
create function tests.clock(p_at text) returns void language sql as $$
  insert into public.settings (key, value, effective_date) values ('clock_override', p_at, date '2027-01-01');
$$;
select tests.clock('2028-08-01 09:00');
create temp table k (acct uuid);
with a as (insert into public.accounts (name, is_test) values ('Test missed dividend', true) returning id)
insert into k select id from a;
insert into public.settings (key, value, effective_date) values ('dividend_yield:tsx', '4.0', date '2028-06-01');
insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at, note)
select acct, 'savings', 'deposit', 10000, public.edmonton_at('2028-08-01 10:00'), 'test' from k;
-- One TSX unit bought Sep 1, 2028, held all of Q4. Q4's dividend was due Tue Jan 2, 2029 and never posted.
select tests.clock('2029-01-10 12:00');
do $$
declare
  v_acct uuid := (select acct from k);
  v_at timestamptz := public.close_time('tsx', date '2028-09-01');
  v_req bigint;
begin
  insert into public.requests (account_id, type, from_vehicle, to_vehicle, fund_id, amount_cents, status,
                               created_at, decided_at, settled_at)
  values (v_acct, 'move', 'savings', 'stock', 'tsx', 4000, 'settled', v_at - interval '6 hours', v_at, v_at)
  returning id into v_req;
  insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, request_id, posting_key, effective_at, note)
  values (v_acct, 'savings', 'tsx', 'transfer_out', -4000, v_req, 'trade:' || v_req || ':savings', v_at, 'test');
  insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, units, unit_price, request_id,
                                   posting_key, effective_at, note)
  values (v_acct, 'stock', 'tsx', 'transfer_in', 4000, 1, 40.00, v_req, 'trade:' || v_req || ':fund', v_at, 'test');
end;
$$;
insert into public.fund_prices (fund_id, price_date, close) values ('tsx', '2028-12-29', 50.00);

select todo('Fable 3.4 (after launch): reconcile has no "missed dividend" check yet', 1);
select ok(exists (select 1 from jsonb_array_elements(public.reconcile_account((select acct from k), date '2029-01-10',
                                                                               date '2029-01-10', date '2029-01-10')) p
                   where p ->> 'code' = 'missed' and p ->> 'message' ilike '%dividend%'),
  'Fable''s test 7: reconcile reports a quarter''s dividend that was never paid');

select * from finish();
rollback;

-- Block 2, M1 (d): the targeted reconcile fix (Dad, 2026-12-02). Only the CHECK paths change:
--   * reconcile_account_core: the daily-interest check uses running totals (each line's Alberta date
--     worked out once) instead of re-adding every line for every day; everything else word for word.
--   * dividend_unit_days_check: reconcile's own copy of the unit-days calculation, with the day's
--     boundary worked out once per day instead of once per line. The function that POSTS dividends
--     (dividend_unit_days) is untouched.
--   * The old check is kept as reconcile_account_core_previous (owner only), so going back is a rename
--     (supabase/rollback/reconcile_previous.sql).
-- Here: the structure, the posting function's fingerprint, and the check's copy equal to the posting
-- function on every edge case Dad listed. The side-by-side equivalence on seeded histories, with a
-- planted mistake of every kind, is `npm run reconcile:equivalence`.
begin;
select plan(12);

create schema tests;
create function tests.clock(p_at text) returns void language sql as $$
  insert into public.settings (key, value, effective_date) values ('clock_override', p_at, date '2026-01-01');
$$;

-- 1. Structure ----------------------------------------------------------------------------------------
select has_function('public', 'reconcile_account_core_previous', array['uuid', 'date', 'date', 'date'],
  'the old check is kept, under its own name');
select has_function('public', 'dividend_unit_days_check',
  array['uuid', 'text', 'date', 'date', 'date', 'timestamp with time zone', 'numeric', 'date'],
  'reconcile has its own copy of the unit-days calculation');
select is((select count(*)::int from pg_roles r
            where r.rolname in ('anon', 'authenticated', 'service_role')
              and (has_function_privilege(r.oid, 'public.reconcile_account_core_previous(uuid, date, date, date)', 'EXECUTE')
                or has_function_privilege(r.oid, 'public.reconcile_account_core(uuid, date, date, date)', 'EXECUTE')
                or has_function_privilege(r.oid, 'public.dividend_unit_days_check(uuid, text, date, date, date, timestamptz, numeric, date)', 'EXECUTE'))),
  0, 'none of them is reachable by the app or the API (owner only, as before)');
select is(md5((select prosrc from pg_proc where oid = 'public.dividend_unit_days(uuid, text, date, date, date, timestamptz, numeric, date)'::regprocedure)),
  '48a6507174ec322c29ca59a39b3242d1', 'the dividend POSTING calculation is byte for byte as committed');
select ok((select prosrc from pg_proc where oid = 'public.reconcile_account_core(uuid, date, date, date)'::regprocedure)
            like '%dividend_unit_days_check(%',
  'the check calls its own copy');
select ok((select prosrc from pg_proc where oid = 'public.reconcile_account_core_previous(uuid, date, date, date)'::regprocedure)
            not like '%dividend_unit_days_check(%',
  'the kept old check is the committed one (it still calls the posting calculation)');

-- 2. The check's copy equals the posting calculation, edge cases -------------------------------------------
-- One made-up account and fund, with lines placed directly (as the database tests do):
--   mid-quarter buys and a sale, a 2-for-1 split inside a quarter, a "Fix a close" correction line
--   that adds units to an earlier buy (counted from the original buy's day, once it's posted),
--   quarters that end on a weekend and on a holiday, and one that starts Apr 1.
insert into public.accounts (id, name, is_test) values ('00000000-0000-0000-0000-0000000000c9', 'Test Units', true);
select tests.clock('2028-07-10 21:30');
create temp table l (k text primary key, id bigint);
with ins as (
  insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, units, unit_price, posting_key, effective_at, note)
  values
    ('00000000-0000-0000-0000-0000000000c9', 'stock', 'tsx', 'transfer_in', 1000, 0.25000000, 40, 'u:1', public.edmonton_at('2027-12-28 14:00'), 't'),
    ('00000000-0000-0000-0000-0000000000c9', 'stock', 'tsx', 'transfer_in', 2000, 0.48000000, 41.6, 'u:2', public.edmonton_at('2028-02-14 15:00'), 't'),
    ('00000000-0000-0000-0000-0000000000c9', 'stock', 'tsx', 'transfer_out', -500, -0.12000000, 42, 'u:3', public.edmonton_at('2028-03-01 23:59'), 't'),
    ('00000000-0000-0000-0000-0000000000c9', 'stock', 'tsx', 'transfer_in', 1500, 0.30000000, 50, 'u:4', public.edmonton_at('2028-04-01 00:00'), 't'),
    ('00000000-0000-0000-0000-0000000000c9', 'stock', 'tsx', 'split_adjust', 0, 0.91000000, null, 'u:5', public.edmonton_at('2028-05-15 06:00'), 't'),
    ('00000000-0000-0000-0000-0000000000c9', 'stock', 'tsx', 'transfer_out', -700, -0.40000000, 26, 'u:6', public.edmonton_at('2028-06-30 14:00'), 't')
  returning posting_key, id)
insert into l select posting_key, id from ins;
-- A "Fix a close" on the Feb 14 buy, posted on Jul 5: 0.00512 more units, counted from Feb 14.
insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, units, posting_key, corrects_id,
                                 effective_at, posted_at, note)
values ('00000000-0000-0000-0000-0000000000c9', 'stock', 'tsx', 'correction', 0, 0.00512000,
        'fix:close:tsx:2028-02-14:1', (select id from l where k = 'u:2'),
        public.edmonton_at('2028-07-05 10:00'), public.edmonton_at('2028-07-05 10:00'), 't');
insert into public.fund_splits (fund_id, split_date, ratio_from, ratio_to, source) values ('tsx', '2028-05-15', 1, 2, 'test');

create temp table cases (n serial, q_start date, q_end date, last date, as_of timestamptz, extra numeric, extra_from date);
insert into cases (q_start, q_end, last, as_of, extra, extra_from) values
  ('2027-10-01', '2027-12-31', '2028-01-03', public.edmonton_at('2028-01-03 21:30'), 0, null),   -- ends Fri Dec 31; a buy on Dec 28
  ('2028-01-01', '2028-03-31', '2028-04-03', public.edmonton_at('2028-04-03 21:30'), 0, null),   -- mid-quarter buy and sale; ends Sat Mar 31
  ('2028-01-01', '2028-03-31', '2028-04-03', public.edmonton_at('2028-07-06 09:00'), 0, null),   -- the same, after the close fix was posted
  ('2028-04-01', '2028-06-30', '2028-07-04', public.edmonton_at('2028-07-04 21:30'), 0, null),   -- starts Apr 1 (a buy at 00:00), the split, a sale; ends Sat Jun 30
  ('2028-04-01', '2028-06-30', '2028-07-04', public.edmonton_at('2028-07-06 09:00'), 0, null),   -- the same, after the close fix
  ('2028-04-01', '2028-06-30', '2028-07-04', public.edmonton_at('2028-07-04 21:30'), 0.05, '2028-05-20'),  -- with extra units from a day
  ('2027-12-25', '2027-12-31', '2027-12-31', public.edmonton_at('2027-12-31 21:30'), 0, null);   -- a short span over Christmas

select is(
  (select count(*)::int from cases c
    where (select row(x.unit_days_x_den, x.den, x.days_held)
             from public.dividend_unit_days('00000000-0000-0000-0000-0000000000c9', 'tsx', c.q_start, c.q_end, c.last,
                                            c.as_of, c.extra, c.extra_from) x)
          is distinct from
          (select row(y.unit_days_x_den, y.den, y.days_held)
             from public.dividend_unit_days_check('00000000-0000-0000-0000-0000000000c9', 'tsx', c.q_start, c.q_end, c.last,
                                                  c.as_of, c.extra, c.extra_from) y)),
  0, 'the check''s copy equals the posting calculation in every case');
select ok((select x.unit_days_x_den > 0 from public.dividend_unit_days_check('00000000-0000-0000-0000-0000000000c9', 'tsx',
             '2028-01-01', '2028-03-31', '2028-04-03', public.edmonton_at('2028-04-03 21:30'), 0, null) x),
  'and the cases really hold units');
select isnt(
  (select x.unit_days_x_den from public.dividend_unit_days_check('00000000-0000-0000-0000-0000000000c9', 'tsx',
     '2028-01-01', '2028-03-31', '2028-04-03', public.edmonton_at('2028-04-03 21:30'), 0, null) x),
  (select x.unit_days_x_den from public.dividend_unit_days_check('00000000-0000-0000-0000-0000000000c9', 'tsx',
     '2028-01-01', '2028-03-31', '2028-04-03', public.edmonton_at('2028-07-06 09:00'), 0, null) x),
  'the close fix counts only once it was posted (both sides agree on that, above)');
select is((select x.den from public.dividend_unit_days_check('00000000-0000-0000-0000-0000000000c9', 'tsx',
            '2028-04-01', '2028-06-30', '2028-07-04', public.edmonton_at('2028-07-04 21:30'), 0, null) x), 1::bigint,
  'the split inside the quarter is counted (its "from" side)');

-- 3. The new check and the kept old one agree on this account, on several days ---------------------------
select is(
  (select count(*)::int from (values ('2027-12-31'::date), ('2028-02-29'), ('2028-04-01'), ('2028-07-04')) d(day)
    where public.reconcile_account_core('00000000-0000-0000-0000-0000000000c9', d.day, d.day, d.day)
          is distinct from public.reconcile_account_core_previous('00000000-0000-0000-0000-0000000000c9', d.day, d.day, d.day)),
  0, 'old and new check report exactly the same problems for this hand-made account, day by day');
select ok(jsonb_array_length(public.reconcile_account_core('00000000-0000-0000-0000-0000000000c9', '2028-07-04', '2028-07-04', '2028-07-04')) > 0,
  'and there are problems to compare (hand-made lines have no matching savings side or interest)');

select * from finish();
rollback;

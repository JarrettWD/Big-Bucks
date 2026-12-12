-- Block 2, S1: big market days, worked out live by fund_chart (Dad, 2026-11-16; block-2-plan S1).
-- A real daily close that moved more than 2% from the previous stored close (also a real daily
-- close) is a big day, shown to one decimal. A weekly backfill close never counts, a split counts
-- in after-split terms (never a big day), and a close fixed later fixes its big day by itself.
-- Dated 2028, past anything the local demo or end-to-end runs store.
begin;
select plan(11);

create schema tests;
create function tests.clock(p_at text) returns void language sql as $$
  insert into public.settings (key, value, effective_date) values ('clock_override', p_at, date '2027-01-01');
$$;
create function tests.close(p_fund text, p_day date, p_close numeric, p_source text default 'daily')
returns void language sql as $$
  insert into public.fund_prices (fund_id, price_date, close, source) values (p_fund, p_day, p_close, p_source);
$$;
create temp table k (acct uuid);
create function tests.big(p_fund text, p_from date) returns jsonb language sql as $$
  select public.fund_chart((select acct from k), p_fund, p_from) -> 'big_days';
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-00000000000f', 'parent@test.invalid');
insert into public.profiles (user_id, role, username, display_name)
  values ('00000000-0000-0000-0000-00000000000f', 'parent', 'test_parent', 'Parent');
insert into public.accounts (name, is_test) values ('Test big days', true) returning id \gset
insert into k values (:'id');
select set_config('request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-00000000000f', 'role', 'authenticated', 'aal', 'aal2')::text, true);

select tests.clock('2028-03-20 21:30');
-- Nasdaq-100: a 6.3% drop, a 1.9% day, a 3.1% rise, a 2.03% rise and exactly 2.00%.
select tests.close('nasdaq100', '2028-03-01', 100.00);
select tests.close('nasdaq100', '2028-03-02', 93.70);    -- −6.30%
select tests.close('nasdaq100', '2028-03-03', 95.48);    -- +1.90%
select tests.close('nasdaq100', '2028-03-06', 98.40);    -- +3.06%
select tests.close('nasdaq100', '2028-03-07', 100.40);   -- +2.03%
select tests.close('nasdaq100', '2028-03-08', 102.408);  -- exactly +2.00%
-- Dow: a weekly backfill close, then real daily closes.
select tests.close('dow', '2028-02-07', 500.00, 'weekly_backfill');
select tests.close('dow', '2028-02-14', 520.00);         -- +4% from a weekly close: never counts
select tests.close('dow', '2028-02-15', 500.00);         -- −3.85% from a daily close
-- TSX: a 2-for-1 split between two closes.
select tests.close('tsx', '2028-03-01', 50.00);
insert into public.fund_splits (fund_id, split_date, ratio_from, ratio_to, source)
  values ('tsx', '2028-03-02', 1, 2, 'test');
select tests.close('tsx', '2028-03-02', 25.25);          -- +1% after the split (−49.5% before it)
select tests.close('tsx', '2028-03-03', 26.00);          -- +2.97%

-- 1. Which days, and the move to one decimal ---------------------------------------------------------
select is(tests.big('nasdaq100', '2028-03-01'),
  '[{"d": "2028-03-02", "pct": -6.3}, {"d": "2028-03-06", "pct": 3.1}, {"d": "2028-03-07", "pct": 2.0}]'::jsonb,
  'a 6.3% drop, a 3.1% rise and a 2.03% rise are big days; 1.9% and exactly 2.00% are not');
select ok(not tests.big('nasdaq100', '2028-03-01') @> '[{"d": "2028-03-03"}]', 'a 1.9% day isn''t listed');
select ok(not tests.big('nasdaq100', '2028-03-01') @> '[{"d": "2028-03-08"}]', 'exactly 2% isn''t "more than 2%"');

-- 2. The range: the first day in range is compared with the close before the range ------------------
select is(tests.big('nasdaq100', '2028-03-02') -> 0, '{"d": "2028-03-02", "pct": -6.3}'::jsonb,
  'the range''s first day uses the stored close before the range');
select is(jsonb_array_length(tests.big('nasdaq100', '2028-03-03')), 2, 'a day before the range isn''t listed');

-- 3. Weekly backfill closes and splits ------------------------------------------------------------
select is(tests.big('dow', '2028-02-01'), '[{"d": "2028-02-15", "pct": -3.8}]'::jsonb,
  'a move from a weekly backfill close never counts; the next real day does (−3.85% → down 3.8%)');
select is(tests.big('tsx', '2028-03-01'), '[{"d": "2028-03-03", "pct": 3.0}]'::jsonb,
  'a split is never a big day (counted in after-split terms); the next real move is');

-- 4. A close fixed later fixes its big days by itself ---------------------------------------------
select tests.clock('2028-03-21 12:00');
select public.correct_fund_price('nasdaq100', date '2028-03-02', 98.50, 98.50, 'Official close');
select is(tests.big('nasdaq100', '2028-03-01'),
  '[{"d": "2028-03-03", "pct": -3.1}, {"d": "2028-03-06", "pct": 3.1}, {"d": "2028-03-07", "pct": 2.0}]'::jsonb,
  'after the fix (−1.5%), Mar 2 is gone and Mar 3 becomes a big drop from the fixed close');

-- 5. Nothing else in fund_chart changed --------------------------------------------------------------
select ok(public.fund_chart((select acct from k), 'nasdaq100', '2028-03-01') ? 'notes',
  'the old notes are still returned, so the app live during the database change keeps working');
select is(public.fund_chart((select acct from k), 'nasdaq100', '2028-03-01') -> 'big_days',
          tests.big('nasdaq100', '2028-03-01'), 'the same answer from a second call');
select is((select array_agg(privilege_type::text order by privilege_type::text)
             from information_schema.routine_privileges
            where routine_schema = 'public' and routine_name = 'fund_chart' and grantee = 'anon'), null,
  'anon still can''t call fund_chart');

select * from finish();
rollback;

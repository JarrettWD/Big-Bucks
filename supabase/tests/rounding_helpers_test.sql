-- R6, T2: known-answer tests for the small money helpers, called directly (CLAUDE.md rule 9).
-- Until now they were only tested through the actions that use them.
--   * round_up_units / round_down_units at the 8th decimal: exact, just over, just under, negative;
--   * ceil_div: exact, rounding up, zero, negative numerators; a zero or negative divisor is refused;
--   * gic_interest_cents for every term, and gic_interest_so_far_cents across Feb 29;
--   * late_interest_exact across a savings rate change and a leap year;
--   * close_fix_adjustments: a buy, a sale by amount, a sale of everything, a dividend, and no change.
-- Dates are 2028–29, past anything the local demo or end-to-end runs store.
begin;
select plan(54);

create schema tests;
create function tests.clock(p_at text) returns void language sql as $$
  insert into public.settings (key, value, effective_date) values ('clock_override', p_at, date '2027-01-01');
$$;

-- 1. Units at the 8th decimal ------------------------------------------------------------------------

select is(public.round_up_units(1.00000001), 1.00000001::numeric(20,8), 'round up: exactly 8 decimals stays');
select is(public.round_up_units(1.000000001), 1.00000001::numeric(20,8), 'round up: just over goes up one');
select is(public.round_up_units(1.000000009999), 1.00000001::numeric(20,8), 'round up: just under the next stays at the next');
select is(public.round_up_units(0.999999999), 1.00000000::numeric(20,8), 'round up: carries into the whole unit');
select is(public.round_up_units(100 / 9.0), 11.11111112::numeric(20,8), 'round up: $100 at $9.00 is 11.11111112 units');
select is(public.round_up_units(-1.000000001), -1.00000000::numeric(20,8), 'round up: a negative goes toward zero');
select is(public.round_down_units(1.00000001), 1.00000001::numeric(20,8), 'round down: exactly 8 decimals stays');
select is(public.round_down_units(1.000000019), 1.00000001::numeric(20,8), 'round down: just under the next stays');
select is(public.round_down_units(1.000000009999), 1.00000000::numeric(20,8), 'round down: just over drops');
select is(public.round_down_units(10 / 12.0), 0.83333333::numeric(20,8), 'round down: $10 at $12.00 is 0.83333333 units');
select is(public.round_down_units(-1.000000001), -1.00000001::numeric(20,8), 'round down: a negative goes away from zero');

-- 2. ceil_div ----------------------------------------------------------------------------------------

select is(public.ceil_div(9, 3), 3::bigint, 'ceil_div: exact');
select is(public.ceil_div(10, 3), 4::bigint, 'ceil_div: a remainder rounds up');
select is(public.ceil_div(0, 5), 0::bigint, 'ceil_div: zero');
select is(public.ceil_div(1, 1000000), 1::bigint, 'ceil_div: the smallest bit still rounds up to 1');
select is(public.ceil_div(10.5, 1), 11::bigint, 'ceil_div: a fractional numerator rounds up');
select is(public.ceil_div(-7, 2), -3::bigint, 'ceil_div: a negative numerator rounds toward zero (up)');
select is(public.ceil_div(-6, 2), -3::bigint, 'ceil_div: a negative exact division');
-- A dividend: 1 unit held all 92 days at $50.00 and 2.8%: 1 × 92 × 50 × 2.8 ÷ (4 × 92) = 35¢ exactly.
select is(public.ceil_div(92 * 50.00 * 2.8, 4 * 92), 35::bigint, 'ceil_div: a dividend that comes out exact');
select is(public.ceil_div(31 * 50.00 * 2.8, 4 * 92), 12::bigint, '...and one that rounds up (11.79¢ → 12¢)');
-- Every caller divides by a positive number (4 × days × den). A zero or negative divisor would round
-- the wrong way or crash, so ceil_div refuses one in plain words (Dad, Dec 11).
select throws_ok('select public.ceil_div(7, -2)', 'P0001', 'ceil_div needs a divisor above zero (got -2).',
  'ceil_div: a negative divisor is refused');
select throws_ok('select public.ceil_div(7, 0)', 'P0001', 'ceil_div needs a divisor above zero (got 0).',
  'ceil_div: a zero divisor is refused');
select is(public.ceil_div(7, null), null::bigint, 'ceil_div: a missing divisor still gives nothing, as before');

-- 3. GIC interest ------------------------------------------------------------------------------------

-- $123.45 at 3.1%: 12345 × 3.1 ÷ 1200 = 31.89125¢ a month.
select is(public.gic_interest_cents(12345, 3.1, 1), 32::bigint, 'GIC 1 month: 31.89¢ → 32¢');
select is(public.gic_interest_cents(12345, 3.1, 3), 96::bigint, 'GIC 3 months: 95.67¢ → 96¢');
select is(public.gic_interest_cents(12345, 3.1, 6), 192::bigint, 'GIC 6 months: 191.35¢ → 192¢');
select is(public.gic_interest_cents(12345, 3.1, 9), 288::bigint, 'GIC 9 months: 287.02¢ → 288¢');
select is(public.gic_interest_cents(12345, 3.1, 12), 383::bigint, 'GIC 12 months: 382.70¢ → 383¢');
select is(public.gic_interest_cents(12345, 3.1, 24), 766::bigint, 'GIC 24 months: 765.39¢ → 766¢');
select is(public.gic_interest_cents(100000, 4.5, 12), 4500::bigint, 'GIC: $1,000 at 4.5% for a year is exactly $45.00');
-- Breaking a 12-month GIC that runs through Feb 29: Jan 15, 2028 to Jan 15, 2029 is 366 days.
-- $1,000 at 3.65% for the year: $36.50.
select is(public.gic_interest_so_far_cents(100000, 3.65, 12, '2028-01-15', '2029-01-15', '2028-01-15'), 0::bigint,
  'GIC so far: nothing on its first day');
select is(public.gic_interest_so_far_cents(100000, 3.65, 12, '2028-01-15', '2029-01-15', '2028-01-16'), 10::bigint,
  'GIC so far: 1 of 366 days, 9.97¢ → 10¢');
select is(public.gic_interest_so_far_cents(100000, 3.65, 12, '2028-01-15', '2029-01-15', '2028-02-29'), 449::bigint,
  'GIC so far: to Feb 29, 45 of 366 days, 448.77¢ → 449¢');
select is(public.gic_interest_so_far_cents(100000, 3.65, 12, '2028-01-15', '2029-01-15', '2029-03-01'), 3650::bigint,
  'GIC so far: never more than the full term''s $36.50');

-- 4. Late interest across a rate change and a leap year ----------------------------------------------

-- 2028 has 366 days and 2029 has 365. At 7.32% in 2028, $100.00 earns exactly 2¢ a day; at 3.65% in 2029, 1¢.
insert into public.rates (vehicle, gic_term, rate, effective_date) values
  ('savings', null, 7.32, '2028-06-01'),
  ('savings', null, 3.65, '2029-01-01');
select is(public.late_interest_exact(10000, '2028-12-30', '2029-01-02'), 6::numeric,
  'late interest: Dec 30–Jan 2 is 2¢ + 2¢ + 1¢ + 1¢');
select is(public.late_interest_exact(10000, '2028-12-31', '2028-12-31'), 2::numeric, 'late interest: one day');
select is(public.late_interest_exact(10000, '2029-01-03', '2029-01-02'), 0::numeric, 'late interest: no days, nothing');
select is(public.late_interest_exact(5000, '2029-01-01', '2029-01-01'), 0.5::numeric, 'late interest: keeps the half cent');

-- 5. close_fix_adjustments, called directly -----------------------------------------------------------

create function tests.trade(p_acct uuid, p_fund text, p_day date, p_side text, p_cents bigint, p_units numeric,
                            p_close numeric, p_cost bigint default null, p_sell_all boolean default false)
returns bigint language plpgsql as $$
declare
  v_req bigint;
  v_at timestamptz := public.close_time((select market from public.funds where id = p_fund), p_day);
begin
  insert into public.requests (account_id, type, from_vehicle, to_vehicle, fund_id, amount_cents, sell_all, status,
                               created_at, decided_at, settled_at)
  values (p_acct, 'move', case when p_side = 'buy' then 'savings' else 'stock' end::public.vehicle,
          case when p_side = 'buy' then 'stock' else 'savings' end::public.vehicle, p_fund,
          case when p_sell_all then null else p_cents end, p_sell_all, 'settled', v_at - interval '6 hours', v_at, v_at)
  returning id into v_req;
  insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, request_id, posting_key, effective_at, note)
  values (p_acct, 'savings', p_fund, case when p_side = 'buy' then 'transfer_out' else 'transfer_in' end::public.transaction_type,
          case when p_side = 'buy' then -p_cents else p_cents end, v_req, 'trade:' || v_req || ':savings', v_at, 'test');
  insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, units, unit_price, request_id,
                                   posting_key, effective_at, note)
  values (p_acct, 'stock', p_fund, case when p_side = 'buy' then 'transfer_in' else 'transfer_out' end::public.transaction_type,
          case when p_side = 'buy' then p_cents else -coalesce(p_cost, p_cents) end,
          case when p_side = 'buy' then p_units else -p_units end, p_close, v_req, 'trade:' || v_req || ':fund', v_at, 'test');
  return v_req;
end;
$$;
create function tests.adj(p_fund text, p_day date, p_close numeric) returns jsonb language sql as $$
  select coalesce(jsonb_agg(a - 'words' - 'note' - 'worth' order by a ->> 'request_id', a ->> 'dividend_id'), '[]'::jsonb)
    from public.close_fix_adjustments(p_fund, p_day, p_close) a;
$$;

select tests.clock('2028-11-01 09:00');
create temp table k (name text primary key, acct uuid);
do $$
declare v_n text; v_id uuid;
begin
  foreach v_n in array array['buy', 'sale', 'all', 'div', 'same'] loop
    insert into public.accounts (name, is_test) values ('Test helpers ' || v_n, true) returning id into v_id;
    insert into k values (v_n, v_id);
  end loop;
end;
$$;
insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at, note)
select acct, 'savings', 'deposit', 50000, public.edmonton_at('2028-11-01 10:00'), 'test' from k;
insert into public.settings (key, value, effective_date) values ('dividend_yield:tsx', '4.0', date '2028-06-01');

select tests.clock('2029-01-05 12:00');
create temp table t (name text primary key, req bigint);
-- buy: $100.00 of the Dow fund at a stored $10.00 (10 units); the right close was $9.00.
insert into t values ('buy', tests.trade((select acct from k where name = 'buy'), 'dow', '2028-12-20', 'buy', 10000,
                                         10.00000000, 10.00));
-- sale: 2 units bought Dec 1, then a $10.00 sale at a stored $10.00 (1 unit); the right close was $12.00.
select tests.trade((select acct from k where name = 'sale'), 'dow', '2028-12-01', 'buy', 2000, 2.00000000, 10.00);
insert into t values ('sale', tests.trade((select acct from k where name = 'sale'), 'dow', '2028-12-21', 'sell', 1000,
                                          1.00000000, 10.00, 1000));
-- all: 1 unit bought Dec 1, all of it sold at a stored $10.00 ($10.00); the right close was $10.555.
select tests.trade((select acct from k where name = 'all'), 'dow', '2028-12-01', 'buy', 1000, 1.00000000, 10.00);
insert into t values ('all', tests.trade((select acct from k where name = 'all'), 'dow', '2028-12-22', 'sell', 1000,
                                         1.00000000, 10.00, 1000, true));
-- same: $100.00 at a stored $10.00 (10 units); "fixed" to $10.50, which would give fewer units.
insert into t values ('same', tests.trade((select acct from k where name = 'same'), 'dow', '2028-12-26', 'buy', 10000,
                                          10.00000000, 10.00));
-- div: 1 TSX unit from Sep 1, 2028, all 92 days of Q4. Its dividend was paid Tue Jan 2, 2029 at Dec 29's
-- stored $50.00: 1 × 92 × $50.00 × 4.0% ÷ 4 ÷ 92 = 50¢. The right close was $60.00: 60¢.
select tests.trade((select acct from k where name = 'div'), 'tsx', '2028-09-01', 'buy', 4000, 1.00000000, 40.00);
insert into public.fund_prices (fund_id, price_date, close) values ('tsx', '2028-12-29', 50.00);
insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, posting_key, effective_at, note)
values ((select acct from k where name = 'div'), 'savings', 'tsx', 'dividend', 50,
        'dividend:2029Q1:tsx:' || (select acct from k where name = 'div'), public.edmonton_start(date '2029-01-02'), 'test');

-- A buy: 100 ÷ 9 = 11.11111112 units rounded up, so 1.11111112 more, at no cost.
select is(tests.adj('dow', '2028-12-20', 9.00) -> 0 ->> 'kind', 'buy', 'buy: kind');
select is((tests.adj('dow', '2028-12-20', 9.00) -> 0 ->> 'should_units')::numeric, 11.11111112, 'buy: should have 11.11111112 units');
select is((tests.adj('dow', '2028-12-20', 9.00) -> 0 ->> 'extra_units')::numeric, 1.11111112, 'buy: 1.11111112 more units');
select is((tests.adj('dow', '2028-12-20', 9.00) -> 0 ->> 'cents')::bigint, 0::bigint, 'buy: no money, only units');

-- A sale by amount: $10 ÷ $12 = 0.83333333 units rounded down, so 0.16666667 come back; its money is
-- 0.83333333 × $12 = $9.99999996, rounded up to $10.00: nothing missing.
select is(tests.adj('dow', '2028-12-21', 12.00) -> 0 ->> 'kind', 'sale', 'sale by amount: kind');
select is((tests.adj('dow', '2028-12-21', 12.00) -> 0 ->> 'extra_units')::numeric, 0.16666667, 'sale by amount: 0.16666667 units put back');
select is((tests.adj('dow', '2028-12-21', 12.00) -> 0 ->> 'cents')::bigint, 0::bigint, 'sale by amount: no money missing');
select is(tests.adj('dow', '2028-12-21', 9.00) -> 0 ->> 'kind', 'no_change', 'sale by amount: a lower close was in her favour');

-- A sale of everything: 1 × $10.555 = $10.555, rounded up to $10.56, so 56¢ missing. Its interest from
-- Dec 22 to Jan 4: 10 days of 2028 at 7.32% (56 × 7.32 ÷ 100 ÷ 366 = 0.0112¢ a day) and 4 days of 2029
-- at 3.65% (0.0056¢ a day) = 0.112 + 0.0224 = 0.1344¢, rounded up to 1¢.
select is(tests.adj('dow', '2028-12-22', 10.555) -> 0 ->> 'kind', 'sale_all', 'sale of everything: kind');
select is((tests.adj('dow', '2028-12-22', 10.555) -> 0 ->> 'cents')::bigint, 56::bigint, 'sale of everything: 56¢ missing');
select is((tests.adj('dow', '2028-12-22', 10.555) -> 0 ->> 'interest_cents')::bigint, 1::bigint, 'sale of everything: 1¢ of interest');

-- A dividend paid from a quarter's last close: 60¢ instead of 50¢, so 10¢ missing; interest Jan 2–4
-- at 3.65%: 3 × 0.001¢, rounded up to 1¢.
select is(tests.adj('tsx', '2028-12-29', 60.00) -> 0 ->> 'kind', 'dividend', 'dividend: kind');
select is((tests.adj('tsx', '2028-12-29', 60.00) -> 0 ->> 'should_cents')::bigint, 60::bigint, 'dividend: 60¢ at the right close');
select is((tests.adj('tsx', '2028-12-29', 60.00) -> 0 ->> 'cents')::bigint, 10::bigint, 'dividend: 10¢ missing');
select is((tests.adj('tsx', '2028-12-29', 60.00) -> 0 ->> 'interest_cents')::bigint, 1::bigint, 'dividend: 1¢ of interest');

-- No change: $100 ÷ $10.50 = 9.52380953 units, fewer than the 10 she got.
select is(tests.adj('dow', '2028-12-26', 10.50), jsonb_build_array(jsonb_build_object(
  'kind', 'no_change', 'side', 'buy', 'account_id', (select acct from k where name = 'same'),
  'request_id', (select req from t where name = 'same'), 'got_units', 10.00000000, 'should_units', 9.52380953)),
  'no change: a buy that already got more units');

select * from finish();
rollback;

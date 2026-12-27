-- Fable review 3, F5 (Moose, Dec 12): a buy's close and the quarter-end close it earned a dividend at are
-- both fixed, in either order. Her dividend must come to exactly what one correct history pays: every
-- unit she should have had, at the quarter-end close as it really was.
--
-- Known answers (worked by hand; Q1 2028 has 91 days; Feb 1 to Mar 31 is 60 days; yield 4.0%):
--   * $600.00 bought Feb 1 at a stored $60.00: 10 units. Q1's dividend, paid Apr 3 at Mar 31's stored
--     $50.00: 10 × 60 × $50.00 × 4.0% ÷ 4 ÷ 91 = $3.2967 → $3.30.
--   * The true closes: Feb 1 $50.00 (600 ÷ 50 = 12 units), Mar 31 $60.00. One correct history pays
--     12 × 60 × $60.00 × 4.0% ÷ 4 ÷ 91 = $4.7473 → $4.75, so the fixes must add $1.45 of dividends.
--   * Kid x (Dow): the buy's close is fixed first, then the quarter-end close. Kid y (TSX): the other way.
begin;
select plan(15);

create schema tests;
create temp table k (name text primary key, acct uuid, fund text);
create function tests.clock(p_at text) returns void language sql as $$
  insert into public.settings (key, value, effective_date) values ('clock_override', p_at, date '2027-01-01');
$$;
create function tests.as_parent() returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', '00000000-0000-0000-0000-00000000000f', 'role', 'authenticated', 'aal', 'aal2')::text, true);
$$;
-- A buy as settle_trades leaves it: the request, its savings line and its fund line.
create function tests.buy(p_acct uuid, p_fund text, p_day date, p_cents bigint, p_units numeric, p_close numeric)
returns bigint language plpgsql as $$
declare
  v_req bigint;
  v_at timestamptz := public.close_time((select market from public.funds where id = p_fund), p_day);
begin
  insert into public.requests (account_id, type, from_vehicle, to_vehicle, fund_id, amount_cents, status,
                               created_at, decided_at, settled_at)
  values (p_acct, 'move', 'savings', 'stock', p_fund, p_cents, 'settled', v_at - interval '6 hours', v_at, v_at)
  returning id into v_req;
  insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, request_id, posting_key, effective_at, note)
  values (p_acct, 'savings', p_fund, 'transfer_out', -p_cents, v_req, 'trade:' || v_req || ':savings', v_at, 'test');
  insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, units, unit_price, request_id,
                                   posting_key, effective_at, note)
  values (p_acct, 'stock', p_fund, 'transfer_in', p_cents, p_units, p_close, v_req, 'trade:' || v_req || ':fund', v_at, 'test');
  return v_req;
end;
$$;
-- Her Q1 dividend money: what was paid, plus every dividend amount fixes have added to it (interest aside).
create function tests.dividend(p_name text) returns bigint language sql as $$
  select (select sum(amount_cents) from public.transactions where account_id = k.acct and type = 'dividend')
         + coalesce((select sum(case when l.kind = 'dividend' then l.cents else l.dividend_cents end)
                       from public.close_fix_lines l where l.account_id = k.acct), 0)
    from k where k.name = p_name;
$$;
create function tests.units(p_name text) returns numeric language sql as $$
  select sum(t.units) from public.transactions t join k on k.acct = t.account_id
   where k.name = p_name and t.vehicle = 'stock';
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-00000000000f', 'parent@test.invalid');
insert into public.profiles (user_id, role, username, display_name)
  values ('00000000-0000-0000-0000-00000000000f', 'parent', 'test_parent', 'Parent');
select tests.clock('2028-01-10 09:00');
insert into public.rates (vehicle, gic_term, rate, effective_date) values ('savings', null, 3.66, '2028-01-01');
insert into public.settings (key, value, effective_date)
values ('dividend_yield:dow', '4.0', date '2027-06-01'), ('dividend_yield:tsx', '4.0', date '2027-06-01');
do $$
declare v_id uuid;
begin
  insert into public.accounts (name, is_test) values ('Test two closes x', true) returning id into v_id;
  insert into k values ('x', v_id, 'dow');
  insert into public.accounts (name, is_test) values ('Test two closes y', true) returning id into v_id;
  insert into k values ('y', v_id, 'tsx');
end;
$$;
insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at, note)
select acct, 'savings', 'deposit', 100000, public.edmonton_at('2028-01-10 10:00'), 'test' from k;

select tests.clock('2028-04-05 21:30');
insert into public.fund_prices (fund_id, price_date, close) values
  ('dow', '2028-02-01', 60.00), ('dow', '2028-03-31', 50.00), ('tsx', '2028-02-01', 60.00), ('tsx', '2028-03-31', 50.00);
select tests.buy(acct, fund, date '2028-02-01', 60000, 10.00000000, 60.00) from k;
insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, posting_key, effective_at, note)
select acct, 'savings', fund, 'dividend', 330, 'dividend:2028Q2:' || fund || ':' || acct,
       public.edmonton_start(date '2028-04-03'), 'test'
  from k;

-- Fix 1 on Apr 10, fix 2 on Apr 12.
select tests.clock('2028-04-10 12:00');
select tests.as_parent();
select public.correct_fund_price('dow', date '2028-02-01', 50.00, 50.00, 'Official close');
select public.correct_fund_price('tsx', date '2028-03-31', 60.00, 60.00, 'Official close');
select is(tests.dividend('x'), 396::bigint, 'x, buy fixed first: 12 units at $50.00 = $3.9560 → $3.96, so 66¢ added');
select is(tests.dividend('y'), 396::bigint, 'y, quarter-end fixed first: 10 units at $60.00 = $3.9560 → $3.96, so 66¢ added');

select tests.clock('2028-04-12 12:00');
select tests.as_parent();
select public.correct_fund_price('dow', date '2028-03-31', 60.00, 60.00, 'Official close');
select public.correct_fund_price('tsx', date '2028-02-01', 50.00, 50.00, 'Official close');
select is(tests.units('x'), 12::numeric, 'x has the 12 units one correct history gives');
select is(tests.units('y'), 12::numeric, 'y too');
select is(tests.dividend('x'), 475::bigint, 'x: then the quarter-end fix: $4.75 in all, what one correct history pays');
select is(tests.dividend('y'), 475::bigint, 'y: then the buy''s fix: $4.75 in all, the same');

-- A third fix that changes nothing more adds nothing more.
select tests.clock('2028-04-13 12:00');
select tests.as_parent();
select public.correct_fund_price('dow', date '2028-02-01', 50.50, 50.50, 'Rechecked');
select is(tests.dividend('x'), 475::bigint, 'a later fix that gives her nothing more adds no dividend either');
select is((select count(*)::int from public.transactions t join k on k.acct = t.account_id
            where t.posting_key like 'fix:close:%' and t.amount_cents < 0), 0, 'and no fix ever takes money away');

-- 2. Test gap 3: a re-fix with two dividends in play -------------------------------------------------
-- Kid z: $600.00 of the Nasdaq-100 on Dec 1, 2028 at a stored $60.00 (10 units). Q4's dividend, at a
-- $50.00 quarter-end close: 10 × 31 × $50.00 × 4.0% ÷ 4 ÷ 92 = $1.6848 → $1.69. Fix 1 (Feb 15) to $55.00:
-- 10.90909091 units, so Q4 is 10.90909091 × 31 × $0.50 ÷ 92 = $1.8379 → $1.84 (15¢ added). Q1 2029's
-- dividend, paid after fix 1, counts those units all quarter: 10.90909091 × $0.50 = $5.4545 → $5.46.
-- Fix 2 (Apr 10) to $50.00: 12 units, so Q4 is 12 × 31 × $0.50 ÷ 92 = $2.0217 → $2.03 (19¢ more) and Q1 is
-- 12 × $0.50 = $6.00 (54¢ more): both dividends topped up by one fix, to one correct history.
insert into public.settings (key, value, effective_date) values ('dividend_yield:nasdaq100', '4.0', date '2027-06-01');
create temp table zd (q text primary key, last date, paid date);
insert into zd select 'q4', public.last_trading_day_before(f.market, date '2029-01-01'), public.first_trading_day_from(f.market, date '2029-01-01')
  from public.funds f where f.id = 'nasdaq100';
insert into zd select 'q1', public.last_trading_day_before(f.market, date '2029-04-01'), public.first_trading_day_from(f.market, date '2029-04-01')
  from public.funds f where f.id = 'nasdaq100';
do $$
declare v_id uuid;
begin
  insert into public.accounts (name, is_test) values ('Test two closes z', true) returning id into v_id;
  insert into k values ('z', v_id, 'nasdaq100');
end;
$$;
select tests.clock('2028-11-20 09:00');
insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at, note)
select acct, 'savings', 'deposit', 100000, public.edmonton_at('2028-11-20 10:00'), 'test' from k where name = 'z';
select tests.clock('2029-01-05 21:30');
insert into public.fund_prices (fund_id, price_date, close)
values ('nasdaq100', '2028-12-01', 60.00), ('nasdaq100', (select last from zd where q = 'q4'), 50.00);
create temp table zr as select tests.buy(acct, 'nasdaq100', date '2028-12-01', 60000, 10.00000000, 60.00) as req
  from k where name = 'z';
insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, posting_key, effective_at, note)
select acct, 'savings', 'nasdaq100', 'dividend', 169, 'dividend:2029Q1:nasdaq100:' || acct,
       public.edmonton_start((select paid from zd where q = 'q4')), 'test' from k where name = 'z';
select tests.clock('2029-02-15 12:00');
select tests.as_parent();
select public.correct_fund_price('nasdaq100', date '2028-12-01', 55.00, 55.00, 'First look');
select is(tests.dividend('z'), 184::bigint, 'z, fix 1: Q4 topped up to $1.84');
select tests.clock('2029-04-05 21:30');
insert into public.fund_prices (fund_id, price_date, close) values ('nasdaq100', (select last from zd where q = 'q1'), 50.00);
insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, posting_key, effective_at, note)
select acct, 'savings', 'nasdaq100', 'dividend', 546, 'dividend:2029Q2:nasdaq100:' || acct,
       public.edmonton_start((select paid from zd where q = 'q1')), 'test' from k where name = 'z';
select tests.clock('2029-04-10 12:00');
select tests.as_parent();
select public.correct_fund_price('nasdaq100', date '2028-12-01', 50.00, 50.00, 'Official close');
select results_eq(
  $$select p.cents from public.close_fix_dividend_parts p join public.close_fix_lines l on l.id = p.close_fix_line_id
     where l.request_id = (select req from zr) and l.revision = 2 order by p.dividend_id$$,
  $$values (19::bigint), (54::bigint)$$, 'fix 2 tops up both dividends: Q4 by 19¢ and Q1 by 54¢');
select is(tests.dividend('z'), 169 + 546 + 15 + 19 + 54::bigint, '...$2.03 for Q4 and $6.00 for Q1, one correct history each');

-- 3. Fixes made before this change are filled in, and a doubt stops the migration -------------------
-- A buy's fix that added 5¢ of dividends when x had one dividend: it all went to that dividend.
insert into public.close_fix_lines (fund_id, price_date, revision, account_id, request_id, kind, units, dividend_cents)
select 'dow', date '2028-02-01', 9, acct, (select r.id from public.requests r where r.account_id = k.acct), 'buy', 0.1, 5
  from k where name = 'x';
select is(private.close_fix_dividend_parts_backfill(), 1, 'the backfill puts an earlier fix''s dividend money to her one dividend');
select is(private.close_fix_dividend_parts_backfill(), 0, '...and run again, adds nothing');
-- The same for z, who had two dividends by then: which one got it can't be known.
insert into public.close_fix_lines (fund_id, price_date, revision, account_id, request_id, kind, units, dividend_cents)
values ('nasdaq100', date '2028-12-01', 9, (select acct from k where name = 'z'), (select req from zr), 'buy', 0.1, 5);
select throws_like('select private.close_fix_dividend_parts_backfill()',
  'close_fix_dividend_parts backfill: the nasdaq100 fix of request % added 5¢ of dividends to 2 dividends%',
  'a fix whose dividend money could have gone to two dividends stops the backfill');
select throws_like($$update public.close_fix_dividend_parts set cents = 1$$, '%append-only%', 'close_fix_dividend_parts is append-only');

select * from finish();
rollback;

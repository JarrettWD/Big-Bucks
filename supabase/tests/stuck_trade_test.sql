-- R1 (review fixes, docs/plans/review-fixes-plan.md): one trade that can't settle doesn't stop the rest.
--
-- Today every trade for both kids settles in one loop, so one request that can't settle undoes the
-- whole night's settlement, every night (Fable's review, 3.1 and M3). Decided (Moose, 2026-12-08):
--   * each request settles on its own: a stuck one is recorded (trade_failures) and raises one
--     trade_failed alert, and every other request still settles;
--   * her later requests in the same fund wait behind the stuck one (her average cost depends on order);
--   * a fund's quarterly dividend waits while a trade in it is stuck, then posts late with the right
--     units, never lost; while it waits it retries the stuck trade, so the night chain can move on;
--   * Dad can cancel a stuck trade (parent only, with the authenticator code): it releases her hold,
--     she gets a notice with his reason, and it's in the parent log.
-- Runs through the real nightly chain (run_daily), so the chain's waiting is tested, not just the jobs.
--
-- The stuck trade is the "short buy" (M3): money held for a buy goes missing (planted here with a
-- direct withdrawal line), so settle_trades refuses it.
--
-- Known answers (every close $50.00 from Mar 20 to Apr 5, 2028; dividend yield 2.0% for each fund;
-- Q1 2028 has 91 days; a dividend is unit-days × $50.00 × 2.0 ÷ (4 × 91), in cents, rounded up):
--   kid_d, Dow: 2 units Mar 27–29, 4 units Mar 30–31 (her $100.00 buy settles at Mar 30's close):
--               14 unit-days × 100 ÷ 364 = 3.85 → 4¢, paid on time on Apr 3.
--   kid_c, Nasdaq-100: 1 unit Mar 27–30, 0.8 on Mar 31 (she sells $10.00 = 0.2 units): 4.8 unit-days
--               → 480 ÷ 364 = 1.32 → 2¢, paid on time on Apr 3 although her TSX buy is stuck.
--   TSX waits for kid_c's stuck buy. Once her money is back (Apr 4), the buy settles at its own
--   Mar 30 close ($400.00 ÷ $50.00 = 8 units), then her Mar 31 TSX sale ($10.00 = 0.2 units), then:
--   kid_c, TSX: 1 unit Mar 27–29 (3), 9 units Mar 30, 8.8 units Mar 31: 20.8 unit-days → 2080 ÷ 364
--               = 5.71 → 6¢, late, never lost.
--   kid_d, TSX: 2 units all 5 days: 10 unit-days → 1000 ÷ 364 = 2.75 → 3¢, late.
begin;
select plan(45);

create schema tests;
-- Closes here use the market-close rule; the 9:00 pm rule is tested in price_confirm_test.sql.
insert into public.settings (key, value, effective_date) values ('closes_confirmed_from', '2100-01-01', date '2026-01-01');
create function tests.fetched_after_close() returns trigger language plpgsql as $t$
begin
  new.fetched_at := greatest(new.fetched_at,
    public.close_time((select f.market from public.funds f where f.id = new.fund_id), new.price_date)
      + interval '30 minutes');
  return new;
end;
$t$;
create trigger tests_fetched_after_close before insert on public.fund_prices
  for each row execute function tests.fetched_after_close();
grant usage on schema tests to authenticated, service_role;

create function tests.clock(p_at text) returns void language sql as $$
  insert into public.settings (key, value, effective_date) values ('clock_override', p_at, date '2026-01-01');
$$;
create function tests.as_user(p_user uuid, p_aal text default 'aal1') returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', p_user, 'role', 'authenticated', 'aal', p_aal)::text, true);
$$;
create function tests.nobody() returns void language sql as $$
  select set_config('request.jwt.claims', '', true);
$$;
create function tests.acct(p_username text) returns uuid language sql as $$
  select account_id from public.profiles where username = p_username;
$$;
create function tests.as_kid(p_username text) returns void language sql as $$
  select tests.as_user((select user_id from public.profiles where username = p_username));
$$;
create function tests.as_parent() returns void language sql as $$
  select tests.as_user('00000000-0000-0000-0000-00000000000f', 'aal2');
$$;
create function tests.new_kid(p_username text) returns uuid language plpgsql as $$
declare
  v_user uuid := gen_random_uuid();
  v_acct uuid;
begin
  insert into auth.users (id, email) values (v_user, p_username || '@test.invalid');
  insert into public.accounts (name, is_test) values ('Test ' || p_username, false) returning id into v_acct;
  insert into public.profiles (user_id, role, account_id, username, display_name)
    values (v_user, 'investor', v_acct, p_username, p_username);
  insert into public.agreement_signatures (account_id, version, signer, signed_by, copy)
    values (v_acct, (select max(av.version) from public.agreement_versions av), 'kid', v_user, '{}'::jsonb),
           (v_acct, (select max(av.version) from public.agreement_versions av), 'parent', v_user, null);
  return v_acct;
end;
$$;
-- The error a statement raises, or null if it works (so a failure today is reported, not fatal).
create function tests.err(p_sql text) returns text language plpgsql as $$
begin
  execute p_sql;
  return null;
exception when others then
  return sqlerrm;
end;
$$;
-- A trade as settle_trades leaves it: the request, its savings line and its fund line.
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
create function tests.units(p_acct uuid, p_fund text) returns numeric language sql as $$
  select coalesce(sum(units), 0) from public.transactions where account_id = p_acct and fund_id = p_fund and vehicle = 'stock';
$$;
create function tests.cost(p_acct uuid, p_fund text) returns bigint language sql as $$
  select coalesce(sum(amount_cents), 0)::bigint from public.transactions
   where account_id = p_acct and fund_id = p_fund and vehicle = 'stock';
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-00000000000f', 'parent@test.invalid');
insert into public.profiles (user_id, role, username, display_name)
  values ('00000000-0000-0000-0000-00000000000f', 'parent', 'test_parent', 'Parent');

-- A count from a query that may not work yet (a table this item adds): -1 if it fails.
create function tests.n(p_sql text) returns bigint language plpgsql as $$
declare
  v bigint;
begin
  execute p_sql into v;
  return v;
exception when others then
  return -1;
end;
$$;
create function tests.req(p_username text, p_fund text, p_created date) returns bigint language sql as $$
  select id from public.requests
   where account_id = tests.acct(p_username) and fund_id = p_fund and public.edmonton_local(created_at)::date = p_created
   order by id desc limit 1;
$$;
create function tests.status(p_req bigint) returns text language sql as $$
  select status::text from public.requests where id = p_req;
$$;
create function tests.dividend(p_username text, p_fund text) returns bigint language sql as $$
  select coalesce(sum(amount_cents), 0)::bigint from public.transactions
   where account_id = tests.acct(p_username) and fund_id = p_fund and type = 'dividend';
$$;
create function tests.failures(p_req bigint) returns bigint language sql as $$
  select tests.n('select count(*) from public.trade_failures where request_id = ' || p_req);
$$;
create function tests.alerts(p_req bigint, p_open boolean default null) returns bigint language sql as $$
  select count(*) from public.alerts al
   where al.kind::text = 'trade_failed' and al.details ->> 'request_id' = p_req::text
     and (p_open is null or (al.resolved_at is null) = p_open);
$$;
create function tests.night(p_day date) returns text language plpgsql as $$
begin
  perform tests.clock(p_day || ' 21:30');
  perform tests.nobody();
  return tests.err(format('select public.run_daily(%L::date)', p_day));
end;
$$;

-- Every close $50.00 on every trading day, for all three funds; a 2.0% yield for each.
insert into public.fund_prices (fund_id, price_date, close)
select f.id, d::date, 50.00
  from public.funds f, generate_series(date '2028-03-20', date '2028-04-05', interval '1 day') d
 where extract(isodow from d) < 6
   and not exists (select 1 from public.market_holidays h
                    where h.market = f.market and h.holiday_date = d::date and h.kind = 'closed');
insert into public.settings (key, value, effective_date)
values ('dividend_yield:dow', '2.0', date '2028-01-01'), ('dividend_yield:tsx', '2.0', date '2028-01-01'),
       ('dividend_yield:nasdaq100', '2.0', date '2028-01-01');

-- Three kids from Mar 27: c (whose TSX buy gets stuck), d (whose trades are fine), e (for the cancel).
select tests.clock('2028-03-27 08:00');
select tests.new_kid('kid_c');
select tests.new_kid('kid_d');
select tests.new_kid('kid_e');
insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at, note)
values (tests.acct('kid_c'), 'savings', 'deposit', 50000, public.edmonton_at('2028-03-27 09:00'), 'test'),
       (tests.acct('kid_d'), 'savings', 'deposit', 50000, public.edmonton_at('2028-03-27 09:00'), 'test'),
       (tests.acct('kid_e'), 'savings', 'deposit', 20000, public.edmonton_at('2028-03-27 09:00'), 'test');
select tests.clock('2028-03-27 21:30');
select tests.trade(tests.acct('kid_c'), 'tsx', '2028-03-27', 'buy', 5000, 1.00000000, 50.00);
select tests.trade(tests.acct('kid_c'), 'nasdaq100', '2028-03-27', 'buy', 5000, 1.00000000, 50.00);
select tests.trade(tests.acct('kid_d'), 'dow', '2028-03-27', 'buy', 10000, 2.00000000, 50.00);
select tests.trade(tests.acct('kid_d'), 'tsx', '2028-03-27', 'buy', 10000, 2.00000000, 50.00);
select is(tests.night('2028-03-27'), null, 'Mar 27''s night runs');
select is(tests.night('2028-03-28'), null, 'Mar 28''s night runs');
select is(tests.night('2028-03-29'), null, 'Mar 29''s night runs');

-- 1. Mar 30: one stuck buy, one good buy -------------------------------------------------------------

select tests.clock('2028-03-30 10:00');
select tests.as_kid('kid_c');
select lives_ok($$select public.request_trade('tsx', 'buy', 40000)$$, 'kid_c asks to buy $400.00 of the TSX fund');
select tests.as_kid('kid_d');
select lives_ok($$select public.request_trade('dow', 'buy', 10000)$$, 'kid_d asks to buy $100.00 of the Dow fund');
select tests.nobody();
-- The money held for kid_c's buy goes missing (the "short buy"): savings $300.00, $400.00 held.
insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at, note)
values (tests.acct('kid_c'), 'savings', 'withdraw', -10000, public.edmonton_at('2028-03-30 11:00'), 'test: the planted shortfall');
create temp table q (name text primary key, id bigint);
insert into q values ('c_buy', tests.req('kid_c', 'tsx', '2028-03-30')), ('d_buy', tests.req('kid_d', 'dow', '2028-03-30'));

select is(tests.night('2028-03-30'), null, 'Mar 30''s night runs');
select is((select status::text from public.job_runs where job = 'settle' and run_for_date = '2028-03-30' order by id desc limit 1),
  'ok', 'the settle job for Mar 30 is ok: one stuck trade doesn''t fail it');
select is(tests.status((select id from q where name = 'd_buy')), 'settled', 'kid_d''s good buy settles');
select is(tests.status((select id from q where name = 'c_buy')), 'pending', 'kid_c''s stuck buy stays pending');
select is(tests.failures((select id from q where name = 'c_buy')), 1::bigint, 'the stuck buy is recorded once in trade_failures');
select is(tests.alerts((select id from q where name = 'c_buy'), true), 1::bigint, 'one trade_failed alert is open for it');
select ok((select message like '%kid_c%' and message like '%TSX%' from public.alerts al
            where al.kind::text = 'trade_failed' and al.details ->> 'request_id' = (select id from q where name = 'c_buy')::text),
  'the alert names the kid and the fund');
select ok((select message like '%less than%' from public.alerts al
            where al.kind::text = 'trade_failed' and al.details ->> 'request_id' = (select id from q where name = 'c_buy')::text),
  'the alert gives the reason');

-- 2. Mar 31: her later trade in the same fund waits; her other fund doesn't ---------------------------

select tests.clock('2028-03-31 10:00');
select tests.as_kid('kid_c');
select lives_ok($$select public.request_trade('tsx', 'sell', 1000, false)$$, 'kid_c asks to sell $10.00 of the TSX fund');
select lives_ok($$select public.request_trade('nasdaq100', 'sell', 1000, false)$$, 'kid_c asks to sell $10.00 of the Nasdaq-100 fund');
select tests.nobody();
insert into q values ('c_tsx_sell', tests.req('kid_c', 'tsx', '2028-03-31')),
                     ('c_nasdaq_sell', tests.req('kid_c', 'nasdaq100', '2028-03-31'));

select is(tests.night('2028-03-31'), null, 'Mar 31''s night runs');
select is(tests.status((select id from q where name = 'c_nasdaq_sell')), 'settled', 'her Nasdaq-100 sale settles');
select is(tests.status((select id from q where name = 'c_tsx_sell')), 'pending', 'her TSX sale waits behind her stuck TSX buy');
select is(tests.status((select id from q where name = 'c_buy')), 'pending', 'the stuck buy is still pending');
select is(tests.failures((select id from q where name = 'c_buy')), 1::bigint, 'still one trade_failures row for it');
select is(tests.alerts((select id from q where name = 'c_buy')), 1::bigint, 'still one alert for it');

-- 3. Apr 3, the dividend day: Dow and Nasdaq-100 pay on time, the TSX fund waits -----------------------

select is(tests.night('2028-04-03'), null, 'Apr 3''s night runs');
select is(tests.dividend('kid_d', 'dow'), 4::bigint, 'kid_d''s Dow dividend is paid on time: 4¢');
select is(tests.dividend('kid_c', 'nasdaq100'), 2::bigint, 'kid_c''s Nasdaq-100 dividend is paid on time: 2¢');
select is((select count(*) from public.transactions where type = 'dividend' and fund_id = 'tsx'), 0::bigint,
  'the TSX dividend waits while a TSX trade is stuck');

-- 4. Apr 4: her money is back, so the stuck buy settles, in order, and the TSX dividend posts -----------

select tests.clock('2028-04-04 09:00');
insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at, note)
values (tests.acct('kid_c'), 'savings', 'deposit', 20000, public.edmonton_at('2028-04-04 09:00'), 'test: the money is back');
-- kid_e's buy gets stuck the same way (for the cancel in part 5).
select tests.clock('2028-04-04 10:00');
select tests.as_kid('kid_e');
select lives_ok($$select public.request_trade('dow', 'buy', 15000)$$, 'kid_e asks to buy $150.00 of the Dow fund');
select tests.nobody();
insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at, note)
values (tests.acct('kid_e'), 'savings', 'withdraw', -10000, public.edmonton_at('2028-04-04 11:00'), 'test: the planted shortfall');
insert into q values ('e_buy', tests.req('kid_e', 'dow', '2028-04-04'));

select is(tests.night('2028-04-04'), null, 'Apr 4''s night runs');
select is(tests.status((select id from q where name = 'c_buy')), 'settled', 'kid_c''s stuck buy settles once her money is back');
select is((select effective_at from public.transactions where posting_key = 'trade:' || (select id from q where name = 'c_buy') || ':fund'),
  public.close_time('tsx', '2028-03-30'), '...at its own Mar 30 close, never a later one');
select is(tests.units(tests.acct('kid_c'), 'tsx'), 8.80000000::numeric, 'then her TSX sale settles after it: 1 + 8 − 0.2 = 8.8 units');
select is(tests.dividend('kid_c', 'tsx'), 6::bigint, 'her late TSX dividend counts the bought units from Mar 30: 6¢');
select is(tests.dividend('kid_d', 'tsx'), 3::bigint, 'kid_d''s late TSX dividend: 3¢');
select is((select count(*) from public.transactions where type = 'dividend' and fund_id = 'tsx'), 2::bigint,
  'each TSX dividend is posted once');
select is(tests.alerts((select id from q where name = 'c_buy'), false), 1::bigint, 'kid_c''s alert settles itself');
select is(tests.failures((select id from q where name = 'e_buy')), 1::bigint, 'kid_e''s buy is stuck and recorded');

-- 5. Apr 5: Dad cancels kid_e's stuck buy ---------------------------------------------------------------

select tests.clock('2028-04-05 08:00');
select tests.as_kid('kid_d');
select lives_ok($$select public.request_trade('dow', 'sell', 1000, false)$$, 'kid_d asks to sell $10.00 of the Dow fund (not stuck)');
insert into q values ('d_sell', tests.req('kid_d', 'dow', '2028-04-05'));
select tests.clock('2028-04-05 09:00');
select tests.as_kid('kid_e');
select throws_like(format('select public.cancel_stuck_trade(%s, %L)', (select id from q where name = 'e_buy'), 'no'),
  '%Only a parent%', 'a kid can''t cancel a stuck trade');
select tests.as_parent();
select throws_like(format('select public.cancel_stuck_trade(%s, %L)', (select id from q where name = 'd_sell'), 'no'),
  '%couldn''t go through%', 'Dad can''t cancel a trade that isn''t stuck');
select lives_ok(format('select public.cancel_stuck_trade(%s, %L)', (select id from q where name = 'e_buy'),
                       'The money for it isn''t there.'), 'Dad cancels kid_e''s stuck buy');
select tests.nobody();
select is(tests.status((select id from q where name = 'e_buy')), 'declined', 'her buy is cancelled');
select is((select parent_note from public.requests where id = (select id from q where name = 'e_buy')),
  'The money for it isn''t there.', 'with Dad''s reason');
select is((select held_cents from public.account_balances where account_id = tests.acct('kid_e')), 0::bigint,
  'the money held for it is free again');
select ok(exists (select 1 from public.notifications n where n.account_id = tests.acct('kid_e')
                   and n.body like '%The money for it isn''t there.%'), 'she gets a notice with his reason');
select is((select count(*) from public.parent_actions where action = 'cancel_stuck_trade'
            and target_id::text = (select id from q where name = 'e_buy')::text), 1::bigint, 'it''s in the parent log');
select is(tests.alerts((select id from q where name = 'e_buy'), true), 0::bigint, 'and its alert is settled');

select * from finish();
rollback;

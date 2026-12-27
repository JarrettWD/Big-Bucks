-- "You paid" on the fund graph (Dad, 2026-12-18): kid_fund_paid, her average price per unit. Known answers
-- worked out by hand, and the average agrees with the cost a sale shows ("Those units cost you …").
begin;
select plan(18);

-- Test helpers ----------------------------------------------------------------

create schema tests;
-- This test's closes are stored or inserted by the market-close rule it was written for; the price
-- fix's 9:00 pm rule (and its cut-over) is tested in price_confirm_test.sql. A cut-over in 2100
-- keeps every close here under the old rule.
insert into public.settings (key, value, effective_date) values ('closes_confirmed_from', '2100-01-01', date '2026-01-01');

-- Test closes are stored ahead of the test clock. They count as fetched just after their
-- close, as the real price fetcher only stores a close once the market has closed
-- (settlement uses only final closes: pre-launch audit, 2026-10-08).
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

-- Freeze the app clock at an Edmonton date and time (works only in local dev).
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
create function tests.as_parent(p_aal text default 'aal2') returns void language sql as $$
  select tests.as_user('00000000-0000-0000-0000-00000000000f', p_aal);
$$;
-- A new kid with a login, created at the current app time.
create function tests.new_kid(p_username text, p_is_test boolean default false) returns uuid
language plpgsql as $$
declare
  v_user uuid := gen_random_uuid();
  v_acct uuid;
begin
  insert into auth.users (id, email) values (v_user, p_username || '@test.invalid');
  insert into public.accounts (name, is_test) values ('Test ' || p_username, p_is_test) returning id into v_acct;
  insert into public.profiles (user_id, role, account_id, username, display_name)
    values (v_user, 'investor', v_acct, p_username, p_username);
  -- Stage 8 B4: she has signed the agreement, so she can ask for deposits.
  insert into public.agreement_signatures (account_id, version, signer, signed_by, copy)
    values (v_acct, (select max(av.version) from public.agreement_versions av), 'kid', v_user, '{}'::jsonb),
           (v_acct, (select max(av.version) from public.agreement_versions av), 'parent', v_user, null); -- Dad's countersignature (pre-launch audit)
  return v_acct;
end;
$$;
-- Money in the normal way: the kid asks, the parent approves.
create function tests.fund(p_username text, p_cents bigint) returns bigint language plpgsql as $$
declare
  v_req bigint;
begin
  perform tests.as_kid(p_username);
  v_req := public.request_deposit(p_cents);
  perform tests.as_parent();
  perform public.approve_request(v_req);
  perform tests.nobody();
  return v_req;
end;
$$;
-- Run a daily job for each date in a range; returns the last status.
create function tests.run(p_job text, p_from date, p_to date default null) returns text
language plpgsql as $$
declare
  d date;
  r jsonb;
begin
  perform tests.nobody();
  for d in select generate_series(p_from, coalesce(p_to, p_from), interval '1 day')::date loop
    execute format('select public.%I($1)', p_job) into r using d;
  end loop;
  return r ->> 'status';
end;
$$;
create function tests.bal(p_username text) returns public.account_balances language sql as $$
  select * from public.account_balances where account_id = tests.acct(p_username);
$$;
create function tests.gic(p_username text, p_term int, p_start date) returns bigint language sql as $$
  select id from public.gic_holdings
   where account_id = tests.acct(p_username) and term_months = p_term and start_date = p_start
   order by id limit 1;
$$;
create function tests.gic_balance(p_gic bigint) returns bigint language sql as $$
  select coalesce(sum(amount_cents), 0)::bigint from public.transactions where gic_id = p_gic and vehicle = 'gic';
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-00000000000f', 'parent@test.invalid');
insert into public.profiles (user_id, role, username, display_name)
  values ('00000000-0000-0000-0000-00000000000f', 'parent', 'test_parent', 'Parent');


create function tests.price(p_fund text, p_date date, p_close numeric) returns void language sql as $$
  insert into public.fund_prices (fund_id, price_date, close) values (p_fund, p_date, p_close);
$$;
create function tests.trade(p_username text, p_fund text, p_created date) returns public.requests language sql as $$
  select * from public.requests
   where account_id = tests.acct(p_username) and fund_id = p_fund
     and public.edmonton_local(created_at)::date = p_created
   order by id desc limit 1;
$$;
create function tests.units(p_username text, p_fund text) returns numeric language sql as $$
  select coalesce(sum(units), 0) from public.transactions
   where account_id = tests.acct(p_username) and fund_id = p_fund and vehicle = 'stock';
$$;
create function tests.edm(p text) returns timestamptz language sql as $$
  select public.edmonton_at(p::timestamp);
$$;

-- The tests' own helpers. Two kids, real requests and the real nightly settlement.
select tests.clock('2027-02-01 09:00');
select tests.new_kid('kid_p');
select tests.new_kid('kid_q', true);
select tests.fund('kid_p', 30000);
create function tests.paid() returns jsonb language sql as $$
  select public.kid_fund_paid(tests.acct('kid_p'), 'dow');
$$;
-- One trade, settled at that day's close.
create function tests.deal(p_day date, p_side text, p_cents bigint, p_close numeric, p_all boolean default false)
returns void language plpgsql as $$
begin
  perform tests.clock(p_day || ' 10:00');
  perform tests.as_kid('kid_p');
  perform public.request_trade('dow', p_side, case when p_all then null else p_cents end, p_all);
  perform tests.price('dow', p_day, p_close);
  perform tests.clock(p_day || ' 16:30');
  perform tests.run('settle_trades', p_day);
end;
$$;
-- The cost of her newest sale, as her history line says it ("Those units cost you …").
create function tests.shown_cost() returns bigint language sql as $$
  select (x ->> 'cost_cents')::bigint
    from jsonb_array_elements(public.kid_sale_results(tests.acct('kid_p'))) x
   order by (x ->> 'request_id')::bigint desc limit 1;
$$;
-- What the average says a sale of the newest sale's units costs, from the answer before that sale.
create function tests.average_says(p_before jsonb) returns bigint language sql as $$
  select least(greatest(round((p_before ->> 'cost_cents')::numeric * -t.units / (p_before ->> 'units')::numeric), 1),
               (p_before ->> 'cost_cents')::numeric)::bigint
    from public.transactions t
   where t.account_id = tests.acct('kid_p') and t.type = 'transfer_out' and t.vehicle = 'stock'
   order by t.id desc limit 1;
$$;

select is(tests.paid(), null, 'no units: nothing to show');

select tests.deal('2027-02-01', 'buy', 10000, 420);
select is(tests.paid(), '{"paid_cents": 42000, "cost_cents": 10000, "units": 0.23809524}'::jsonb,
  'one buy: $100.00 for 0.23809524 units is $420.00 a unit, the price she bought at');
create temp table b1 as select tests.paid() as p;

select tests.deal('2027-02-02', 'sell', 5000, 430);
select is(tests.shown_cost(), 4884::bigint, 'selling $50.00 at $430: "Those units cost you $48.84"');
select is(tests.average_says((select p from b1)), tests.shown_cost(),
  '... exactly what the average before the sale says those units cost');
select is(tests.paid(), '{"paid_cents": 41998, "cost_cents": 5116, "units": 0.12181618}'::jsonb,
  'a sale keeps the average: $51.16 for 0.12181618 units, $419.98 (costs are whole cents)');

select tests.deal('2027-02-03', 'buy', 6000, 400);
select is(tests.paid(), '{"paid_cents": 40895, "cost_cents": 11116, "units": 0.27181618}'::jsonb,
  'a second buy at $400: $111.16 for 0.27181618 units is $408.95 a unit');
create temp table b2 as select tests.paid() as p;

select tests.deal('2027-02-04', 'sell', 3000, 410);
select is(tests.shown_cost(), 2992::bigint, 'selling $30.00 at $410: "Those units cost you $29.92"');
select is(tests.average_says((select p from b2)), tests.shown_cost(), '... the average agrees again');
select is((tests.paid() ->> 'cost_cents')::bigint,
  (select cost_cents from public.fund_positions where account_id = tests.acct('kid_p') and fund_id = 'dow'),
  'the same cost as "You paid" under "Since I bought"');

-- Who may ask ------------------------------------------------------------------------------------------
select tests.as_kid('kid_p');
set local role authenticated;
select is(public.kid_fund_paid(public.my_account_id(), 'dow') ->> 'cost_cents', '8124', 'she reads her own');
reset role;
select tests.as_kid('kid_q');
set local role authenticated;
select throws_ok('select public.kid_fund_paid(null, ''dow'')', '42501',
  'You can only see your own account.', 'no account, no answer');
reset role;
select ok(not has_function_privilege('anon', 'public.kid_fund_paid(uuid, text)', 'execute'), 'anon can''t call it');
create temp table ids as select tests.acct('kid_p') as p;
grant select on ids to authenticated;
select tests.as_kid('kid_q');
set local role authenticated;
select throws_ok(format('select public.kid_fund_paid(%L, ''dow'')', (select p from ids)), '42501',
  'You can only see your own account.', 'another kid can''t read it');
reset role;
select tests.as_parent();
set local role authenticated;
select is(public.parent_view((select p from ids), 'kid_fund_paid', '{"p_fund_id": "dow"}') ->> 'cost_cents', '8124',
  'Dad sees the same through View as');
reset role;
select tests.nobody();
select throws_ok($$select public.kid_fund_paid((select p from ids), 'gold')$$, 'P0001', 'There''s no fund called gold.',
  'an unknown fund is refused');

-- A 2-for-1 split: twice the units, the same cost, half the average ---------------------------------------
insert into public.fund_splits (fund_id, split_date, ratio_from, ratio_to) values ('dow', '2027-02-05', 1, 2);
select tests.price('dow', '2027-02-05', 205);
select tests.clock('2027-02-05 16:30');
select 'ran: ' || tests.run('apply_split', '2027-02-05');
select is(tests.paid(), '{"paid_cents": 20448, "cost_cents": 8124, "units": 0.3972909}'::jsonb,
  'after a 2-for-1 split: $81.24 for 0.3972909 units, $204.48 a unit');

-- Too little left to average, then nothing left -----------------------------------------------------------
select tests.deal('2027-02-08', 'sell', 8050, 205);
select is(tests.paid(), null,
  'under $1.00 of cost left, whole cents would bend the average a long way, so there is no line');
select tests.deal('2027-02-09', 'sell', 0, 205, true);
select is(tests.paid(), null, 'all sold: nothing to show');

select * from finish();
rollback;

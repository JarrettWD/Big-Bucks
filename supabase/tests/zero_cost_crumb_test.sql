-- R1 (review fixes, docs/plans/review-fixes-plan.md): a crumb of units whose cost is $0.
--
-- Fable's review, 3.1, scenario B. A sale by amount takes units in proportion to their cost; when the
-- share of cost for nearly all of a holding rounds to the whole cost, the crumb left behind costs 0¢.
-- Selling that crumb posted a 0¢ fund line, which the ledger rule refused, stopping every trade.
--
-- Known answers, worked by hand (Dow Jones fund):
--   Mar 1, 2028: she holds 1.5 units that cost $15.00 (1500¢), bought at $10.00.
--   Mar 8: the fund is at $100.00, so they show as $150.00. She sells $149.99 by amount:
--          $149.99 ÷ $100.00 = 1.4999 units (rounded down); 1.4999 × $100.00 = $149.99 = 14999¢;
--          their cost 1500 × 1.4999 ÷ 1.5 = 1499.9, rounded to 1500¢: the whole cost.
--          Left: 0.0001 units at 0¢.
--   Mar 9: she sells all of the crumb at $100.00: 0.0001 × $100.00 = $0.01 = 1¢ into savings; the fund
--          line carries 0¢ of cost and −0.0001 units; she's left with nothing.
begin;
select plan(16);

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

select tests.clock('2028-02-28 09:00');
select tests.new_kid('kid_crumb');
insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at, note)
values (tests.acct('kid_crumb'), 'savings', 'deposit', 50000, public.edmonton_at('2028-02-28 10:00'), 'test');
insert into public.fund_prices (fund_id, price_date, close)
values ('dow', '2028-03-01', 10.00), ('dow', '2028-03-07', 100.00), ('dow', '2028-03-08', 100.00), ('dow', '2028-03-09', 100.00);
select tests.clock('2028-03-01 21:30');
select tests.trade(tests.acct('kid_crumb'), 'dow', '2028-03-01', 'buy', 1500, 1.50000000, 10.00);
create temp table q (name text primary key, id bigint);

-- 1. The sale that leaves the crumb (this works today) ---------------------------------------------------

select tests.clock('2028-03-08 10:00');
select tests.as_kid('kid_crumb');
select lives_ok($$select public.request_trade('dow', 'sell', 14999, false)$$, 'she asks to sell $149.99 of her $150.00');
select tests.nobody();
insert into q values ('first', (select max(id) from public.requests where account_id = tests.acct('kid_crumb')));
select tests.clock('2028-03-08 21:30');
select is(tests.err($$select public.settle_trades('2028-03-08')$$), null, 'Mar 8''s settlement runs');
select is((select units from public.transactions where posting_key = 'trade:' || (select id from q where name = 'first') || ':fund'),
  -1.49990000::numeric, '$149.99 ÷ $100.00 = 1.4999 units leave');
select is((select amount_cents from public.transactions where posting_key = 'trade:' || (select id from q where name = 'first') || ':savings'),
  14999::bigint, '...for $149.99');
select is((select amount_cents from public.transactions where posting_key = 'trade:' || (select id from q where name = 'first') || ':fund'),
  -1500::bigint, 'their share of cost, 1499.9¢, rounds to the whole 1500¢');
select is(tests.units(tests.acct('kid_crumb'), 'dow'), 0.00010000::numeric, 'a crumb of 0.0001 units is left');
select is(tests.cost(tests.acct('kid_crumb'), 'dow'), 0::bigint, '...at a cost of $0');

-- 2. Selling the crumb -------------------------------------------------------------------------------

select tests.clock('2028-03-09 10:00');
select tests.as_kid('kid_crumb');
select lives_ok($$select public.request_trade('dow', 'sell', null, true)$$, 'she asks to sell all of the crumb');
select tests.nobody();
insert into q values ('crumb', (select max(id) from public.requests where account_id = tests.acct('kid_crumb')));
select tests.clock('2028-03-09 21:30');
select is(tests.err($$select public.settle_trades('2028-03-09')$$), null, 'Mar 9''s settlement runs without an error');
select is((select status::text from public.requests where id = (select id from q where name = 'crumb')), 'settled',
  'the crumb''s sale is settled');
select is((select amount_cents from public.transactions where posting_key = 'trade:' || (select id from q where name = 'crumb') || ':fund'),
  0::bigint, 'its fund-side line carries $0 of cost');
select is((select units from public.transactions where posting_key = 'trade:' || (select id from q where name = 'crumb') || ':fund'),
  -0.00010000::numeric, '...and takes the 0.0001 units out');
select is((select amount_cents from public.transactions where posting_key = 'trade:' || (select id from q where name = 'crumb') || ':savings'),
  1::bigint, '0.0001 × $100.00 = $0.01 goes into her savings');
select is(tests.units(tests.acct('kid_crumb'), 'dow'), 0::numeric, 'she has no units left');
select is(tests.cost(tests.acct('kid_crumb'), 'dow'), 0::bigint, '...and no cost left');

select is((select coalesce(jsonb_agg(x), '[]'::jsonb)
             from jsonb_array_elements(public.reconcile_account(tests.acct('kid_crumb'), date '2028-03-10',
                                                                date '2028-02-28', date '2028-02-28')) x
            where x ->> 'code' in ('posting', 'worth', 'app_figures', 'fund_cost', 'negative')
              and x ->> 'message' <> 'A deposit line doesn''t match an approved request.'),
  '[]'::jsonb, 'reconcile finds nothing wrong after the $0-cost sale (its starting deposit goes straight in)');

select * from finish();
rollback;

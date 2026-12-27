-- R1 (review fixes, docs/plans/review-fixes-plan.md): selling units that cost $0.
--
-- "Fix a close" adds units at no cost (a fund line's cents are what she paid). Selling them posts a
-- fund-side cost line of 0 cents, which the ledger rule tx_sign refused, and the refusal undid the
-- whole night's settlement for both kids (Fable's review, 3.1, scenario A).
--
-- The rule (Moose, 2026-12-08): a $0 line is allowed ONLY for a sale's fund-side cost line where units
-- still move: transfer_out, stock, units < 0, belonging to a trade, under that trade's own fund key.
-- $0 stays refused everywhere else.
--
-- Known answers, worked by hand:
--   Mar 1, 2028: she buys $50.00 of the TSX fund at the stored close $50.00: 1 unit, cost 5000¢.
--   Mar 3: she sells all of it at $56.70: 5670¢.
--   Mar 13: Dad fixes Mar 1's close to $40.00: $50.00 ÷ $40.00 = 1.25 units, so 0.25 units are added
--           at no cost (no dividend between Mar 1 and the fix).
--   Mar 14: she sells all 0.25 units at $60.00: 0.25 × $60.00 = $15.00 = 1500¢ into savings; the fund
--           line carries 0¢ of cost and −0.25 units; she's left with 0 units and 0¢ of cost.
begin;
select plan(23);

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

-- 1. The ledger rule ----------------------------------------------------------------------------------

select tests.clock('2028-02-28 09:00');
select tests.new_kid('kid_rule');
-- A settled sale request for the rule's lines to belong to.
create temp table r (name text primary key, id bigint);
insert into public.requests (account_id, type, from_vehicle, to_vehicle, fund_id, sell_all, status, created_at, decided_at, settled_at)
values (tests.acct('kid_rule'), 'move', 'stock', 'savings', 'tsx', true, 'settled',
        public.edmonton_at('2028-02-28 08:00'), public.edmonton_at('2028-02-28 08:00'), public.edmonton_at('2028-02-28 08:00'));
insert into r values ('sale', (select max(id) from public.requests));

-- A line in the one allowed shape, and lines that differ from it in one way each.
create function tests.line(p_vehicle text, p_type text, p_cents bigint, p_units numeric, p_request boolean, p_key text)
returns text language sql as $$
  select format($f$insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, units, unit_price,
                      request_id, posting_key, effective_at, note)
            values (%L, %L, %L, %L, %s, %s, %s, %s, %L, %L, 'rule test')$f$,
                tests.acct('kid_rule'), p_vehicle, case when p_vehicle = 'stock' then 'tsx' end, p_type, p_cents,
                coalesce(p_units::text, 'null'), case when p_units is null then 'null' else '50' end,
                case when p_request then (select id from r where name = 'sale')::text else 'null' end,
                replace(p_key, '<r>', (select id from r where name = 'sale')::text),
                public.edmonton_at('2028-02-28 08:00'));
$$;

select lives_ok(tests.line('stock', 'transfer_out', 0, -0.25, true, 'trade:<r>:fund'),
  'allowed: a sale''s fund-side cost line of $0 with units leaving, under the trade''s own fund key');
select throws_like(tests.line('stock', 'transfer_out', 0, -0.25, true, 'fix:close:tsx:2028-02-01:<r>:x'), '%"tx_sign"%',
  'refused: $0 with units leaving, but not under a trade key');
select throws_like(tests.line('stock', 'transfer_out', 0, -0.25, false, 'not-a-trade:1'), '%"tx_sign"%',
  'refused: $0 with units leaving, but no trade');
-- Fable review 3, F2: with no key at all, the key comparison is "unknown", which a CHECK rule lets through.
select throws_like(tests.line('stock', 'transfer_out', 0, -0.25, true, null), '%"tx_sign"%',
  'refused: $0 with units leaving and a trade, but no posting key (F2)');
-- (A stock line with no units is refused first by tx_stock_has_fund_and_units; either rule will do.)
select throws_like(tests.line('stock', 'transfer_out', 0, null, true, 'trade:<r>:fund'), '%violates check constraint%',
  'refused: $0 with no units moving');
select throws_like(tests.line('stock', 'transfer_out', 0, 0, true, 'trade:<r>:fund'), '%"tx_sign"%',
  'refused: $0 with zero units');
select throws_like(tests.line('savings', 'transfer_out', 0, null, true, 'trade:<r>:savings'), '%"tx_sign"%',
  'refused: a $0 money line on the savings side');
select throws_like(tests.line('stock', 'transfer_in', 0, 0.25, true, 'trade:<r>:fund'), '%"tx_sign"%',
  'refused: a $0 buy (units coming in)');
select throws_like(tests.line('savings', 'deposit', 0, null, false, 'rule:deposit'), '%"tx_sign"%',
  'refused: a $0 deposit');
select throws_like(tests.line('stock', 'transfer_out', 5, -0.25, true, 'trade:<r>:fund'), '%"tx_sign"%',
  'refused: a sale''s fund line with a positive amount');

-- 2. Fable's scenario A: sell all after Fix a close added units to a sold-out holding --------------------

select tests.new_kid('kid_zero');
insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at, note)
values (tests.acct('kid_zero'), 'savings', 'deposit', 50000, public.edmonton_at('2028-02-28 10:00'), 'test');

select tests.clock('2028-03-13 21:30');
insert into public.fund_prices (fund_id, price_date, close)
values ('tsx', '2028-03-01', 50.00), ('tsx', '2028-03-03', 56.70), ('tsx', '2028-03-13', 56.70),
       ('tsx', '2028-03-14', 60.00);
select tests.trade(tests.acct('kid_zero'), 'tsx', '2028-03-01', 'buy', 5000, 1.00000000, 50.00);
select tests.trade(tests.acct('kid_zero'), 'tsx', '2028-03-03', 'sell', 5670, 1.00000000, 56.70, 5000, true);

select tests.as_parent();
select lives_ok($$select public.correct_fund_price('tsx', '2028-03-01', 40.00, 40.00, 'test: the real close')$$,
  'Dad fixes Mar 1''s close from $50.00 to $40.00');
select tests.nobody();
select is(tests.units(tests.acct('kid_zero'), 'tsx'), 0.25000000::numeric, 'the fix added 0.25 units to her sold-out holding');
select is(tests.cost(tests.acct('kid_zero'), 'tsx'), 0::bigint, '...at no cost');

select tests.clock('2028-03-14 10:00');
select tests.as_kid('kid_zero');
select lives_ok($$select public.request_trade('tsx', 'sell', null, true)$$, 'she asks to sell all of it');
select tests.nobody();
create temp table q (name text primary key, id bigint);
insert into q values ('sale', (select max(id) from public.requests where account_id = tests.acct('kid_zero')));

select tests.clock('2028-03-14 21:30');
select is(tests.err($$select public.settle_trades('2028-03-14')$$), null, 'the night''s settlement runs without an error');
select is((select status::text from public.requests where id = (select id from q)), 'settled', 'her sale is settled');
select is((select amount_cents from public.transactions where posting_key = 'trade:' || (select id from q) || ':fund'),
  0::bigint, 'its fund-side line carries $0 of cost');
select is((select units from public.transactions where posting_key = 'trade:' || (select id from q) || ':fund'),
  -0.25000000::numeric, '...and takes the 0.25 units out');
select is((select amount_cents from public.transactions where posting_key = 'trade:' || (select id from q) || ':savings'),
  1500::bigint, '0.25 × $60.00 = $15.00 goes into her savings');
select is(tests.units(tests.acct('kid_zero'), 'tsx'), 0::numeric, 'she has no units left');
select is(tests.cost(tests.acct('kid_zero'), 'tsx'), 0::bigint, '...and no cost left');
select ok(exists (select 1 from public.notifications n where n.account_id = tests.acct('kid_zero')
                   and n.title like '%sale is done'), 'she''s told her sale is done');

select is((select coalesce(jsonb_agg(x), '[]'::jsonb)
             from jsonb_array_elements(public.reconcile_account(tests.acct('kid_zero'), date '2028-03-15',
                                                                date '2028-02-28', date '2028-02-28')) x
            where x ->> 'code' in ('posting', 'worth', 'app_figures', 'fund_cost', 'negative')
              and x ->> 'message' <> 'A deposit line doesn''t match an approved request.'),
  '[]'::jsonb, 'reconcile finds nothing wrong after the $0-cost sale (its starting deposit goes straight in)');

select * from finish();
rollback;

-- R2: fixing a close a second time (docs/plans/r2-build-plan.md; Dad and Moose, Dec 11).
-- Half A:
--   * the close is typed twice: correct_fund_price takes the close and the close again, and refuses a
--     mismatch or a missing repeat before anything changes; the old four-argument function is gone;
--   * anything unexpected inside a fix comes back to Dad in plain words, with nothing saved; his own
--     plain refusals pass through unchanged;
--   * until Half B, a second fix of a close to a different value that would post anything is refused in
--     plain words, never with "duplicate key"; the preview says so before he presses Yes.
-- Known answers are dated 2028–29, past anything the local demo or end-to-end runs store.
begin;
select plan(23);

create schema tests;
create function tests.clock(p_at text) returns void language sql as $$
  insert into public.settings (key, value, effective_date) values ('clock_override', p_at, date '2027-01-01');
$$;
create function tests.as_parent() returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', '00000000-0000-0000-0000-00000000000f', 'role', 'authenticated', 'aal', 'aal2')::text, true);
$$;
create function tests.err(p_sql text) returns text language plpgsql as $$
begin
  execute p_sql;
  return null;
exception when others then
  return sqlerrm;
end;
$$;
create function tests.err_detail(p_sql text) returns text language plpgsql as $$
declare v_detail text;
begin
  execute p_sql;
  return null;
exception when others then
  get stacked diagnostics v_detail = pg_exception_detail;
  return v_detail;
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
-- Everything a fix can change, in one value: compared before and after a refused fix.
create function tests.footprint() returns jsonb language sql as $$
  select jsonb_build_object(
    'closes', (select jsonb_agg(jsonb_build_array(fund_id, price_date, close, fetched_at) order by fund_id, price_date)
                 from public.fund_prices where price_date >= '2028-01-01'),
    'corrections', (select count(*) from public.fund_price_corrections),
    'lines', (select count(*) from public.transactions),
    'notices', (select count(*) from public.notifications),
    'log', (select count(*) from public.parent_actions));
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-00000000000f', 'parent@test.invalid');
insert into public.profiles (user_id, role, username, display_name)
  values ('00000000-0000-0000-0000-00000000000f', 'parent', 'test_parent', 'Parent');
select tests.clock('2028-02-28 09:00');
create temp table k (name text primary key, acct uuid);
do $$
declare v_n text; v_id uuid;
begin
  foreach v_n in array array['a', 'b'] loop
    insert into public.accounts (name, is_test) values ('Test refix ' || v_n, true) returning id into v_id;
    insert into k values (v_n, v_id);
  end loop;
end;
$$;
insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at, note)
select acct, 'savings', 'deposit', 50000, public.edmonton_at('2028-02-28 10:00'), 'test' from k;

-- a: $100.00 of the Dow fund at a stored $10.00 on Mar 1 (10 units). b: $100.00 at a stored $20.00 on Mar 2.
select tests.clock('2028-03-03 21:30');
insert into public.fund_prices (fund_id, price_date, close) values ('dow', '2028-03-01', 10.00), ('dow', '2028-03-02', 20.00);
create temp table t (name text primary key, req bigint);
insert into t values
  ('a', tests.trade((select acct from k where name = 'a'), 'dow', '2028-03-01', 'buy', 10000, 10.00000000, 10.00)),
  ('b', tests.trade((select acct from k where name = 'b'), 'dow', '2028-03-02', 'buy', 10000, 5.00000000, 20.00));

select tests.clock('2028-03-06 12:00');
select tests.as_parent();

-- 1. The close typed twice ----------------------------------------------------------------------------

create temp table before as select tests.footprint() f;
select is(tests.err($$select public.correct_fund_price('dow', date '2028-03-01', 9.00, 9.10, 'Official close')$$),
  'The two closes don''t match, so nothing was saved. Type it again carefully.',
  'a mismatch is refused in plain words');
select is(tests.footprint(), (select f from before), '...and nothing changed');
select is(tests.err($$select public.correct_fund_price('dow', date '2028-03-01', 9.00, null, 'Official close')$$),
  'Type the close again, so a slip can''t change it.', 'a missing repeat is refused in plain words');
select is(tests.footprint(), (select f from before), '...and nothing changed');
select ok(to_regprocedure('public.correct_fund_price(text, date, numeric, text)') is null,
  'the old function without the repeat is gone, so nothing can skip the check');
select is(
  array(select r from unnest(array['anon', 'authenticated', 'service_role']) r
         where has_function_privilege(r, 'public.correct_fund_price(text, date, numeric, numeric, text)', 'execute')),
  array['authenticated'], 'only signed-in users can call it (and then only Dad gets past its check)');

-- 2. The same close twice fixes it, as before ---------------------------------------------------------

select lives_ok($$select public.correct_fund_price('dow', date '2028-03-01', 9.00, 9.00, 'Official close')$$,
  'the close typed the same twice fixes it');
select is(tests.units((select acct from k where name = 'a'), 'dow'), 11.11111112::numeric,
  'her buy got its missing units: 100 ÷ 9 = 11.11111112');
select is((select close from public.fund_prices where fund_id = 'dow' and price_date = '2028-03-01'), 9.00::numeric,
  'the close is stored');

-- 3. His own plain refusals pass through unchanged ----------------------------------------------------

select is(tests.err($$select public.correct_fund_price('dow', date '2028-03-02', 19.00, 19.00, ' ')$$),
  'Say where the right close comes from, so the fix explains itself.', 'a blank "where it comes from" keeps its words');
select is(tests.err($$select public.correct_fund_price('dow', date '2028-03-05', 19.00, 19.00, 'x')$$),
  'There''s no close stored for Dow Jones on Mar 5.', 'a day with no close keeps its words');
select is(tests.err($$select public.correct_fund_price('dow', date '2028-03-02', 0, 0, 'x')$$),
  'A close is a price above $0, with at most 8 decimal places.', 'a price of $0 keeps its words');

-- 4. A second fix to a different value: refused in plain words until Half B ---------------------------

delete from before;
insert into before select tests.footprint();
select is(tests.err($$select public.correct_fund_price('dow', date '2028-03-01', 8.50, 8.50, 'Better source')$$),
  'This close was already fixed once. Fixing it again needs a change that''s coming soon; nothing was saved. Ask Buck.',
  'a second fix that would add more is refused in plain words, not "duplicate key"');
select is(tests.footprint(), (select f from before), '...and nothing changed');
-- The preview says so before he presses Yes.
select is(public.close_fix_preview('dow', date '2028-03-01', 8.50) ->> 'blocked',
  'This close was already fixed once. Fixing it again needs a change that''s coming soon; nothing was saved. Ask Buck.',
  'the preview says a second fix can''t be saved yet');
select is(public.close_fix_preview('dow', date '2028-03-02', 19.00) ? 'blocked', false,
  '...but not for a close that was never fixed');
-- A second fix where nothing changes for anyone still works: at $10.50 her buy was in her favour.
select lives_ok($$select public.correct_fund_price('dow', date '2028-03-01', 10.50, 10.50, 'Second look')$$,
  'a second fix that changes nothing for anyone still works');
select is(tests.units((select acct from k where name = 'a'), 'dow'), 11.11111112::numeric, '...and she keeps her units');

-- 5. Anything unexpected comes back in plain words, with nothing saved ---------------------------------

-- A planted fault: any fix line refused by a check rule.
create function tests.planted() returns trigger language plpgsql as $$
begin
  if new.posting_key like 'fix:close:%' then
    raise exception using errcode = '23514', message = 'planted check failure';
  end if;
  return new;
end;
$$;
create trigger planted before insert on public.transactions for each row execute function tests.planted();
delete from before;
insert into before select tests.footprint();
select is(tests.err($$select public.correct_fund_price('dow', date '2028-03-02', 19.00, 19.00, 'Official close')$$),
  'This fix couldn''t be saved. Nothing changed. Ask Buck. (The Dow Jones fund, Mar 2.)',
  'an unexpected refusal comes back in plain words, with the fund and day');
select is(tests.err_detail($$select public.correct_fund_price('dow', date '2028-03-02', 19.00, 19.00, 'Official close')$$),
  '23514: planted check failure', '...and the database''s own words are kept in the detail, for Buck');
select is(tests.footprint(), (select f from before), '...and nothing changed: no line, notice, close or log row');
drop trigger planted on public.transactions;
select lives_ok($$select public.correct_fund_price('dow', date '2028-03-02', 19.00, 19.00, 'Official close')$$,
  'with the fault gone, the same fix goes through');
select is(tests.units((select acct from k where name = 'b'), 'dow'), 5.26315790::numeric,
  'her buy got its missing units: 100 ÷ 19 = 5.26315790');

select * from finish();
rollback;

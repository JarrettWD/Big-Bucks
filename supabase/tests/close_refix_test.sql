-- R2: fixing a close a second time (docs/plans/r2-build-plan.md; Dad and Moose, Dec 11).
-- Half A:
--   * the close is typed twice: correct_fund_price takes the close and the close again, and refuses a
--     mismatch or a missing repeat before anything changes; the old four-argument function is gone;
--   * anything unexpected inside a fix comes back to Dad in plain words, with nothing saved; his own
--     plain refusals pass through unchanged;
-- Half B:
--   * a second (third…) fix of a close adds only what's still missing, under its own keys (:r2, :r3…);
--     what each fix gave is kept in close_fix_lines; a fix that adds nothing still stores the close;
--   * fixes made before revisions are filled in from the parent log, checked against the ledger.
-- Known answers are dated 2028–29, past anything the local demo or end-to-end runs store.
begin;
select plan(83);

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

-- 4. A second fix that adds nothing: the close is stored, and she keeps her units -------------------

select is(public.close_fix_preview('dow', date '2028-03-02', 19.00) ? 'revision', false,
  'a close never fixed has no revision words in its preview');
select is(public.close_fix_preview('dow', date '2028-03-01', 10.50) ->> 'revision_words',
  'This is the second fix of this close: it adds only what earlier fixes didn''t.',
  'a second fix''s preview says so');
-- At $10.50 her buy would have got fewer units than the first fix gave her.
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
-- F6 (Fable review 3): a refusal written for Buck, not Dad, also comes back in plain words.
create function tests.planted_words() returns trigger language plpgsql as $$
begin
  if new.posting_key like 'fix:close:%' then
    raise exception 'ceil_div needs a divisor above zero (got 0).';
  end if;
  return new;
end;
$$;
create trigger planted_words before insert on public.transactions for each row execute function tests.planted_words();
select is(tests.err($$select public.correct_fund_price('dow', date '2028-03-02', 19.00, 19.00, 'Official close')$$),
  'This fix couldn''t be saved. Nothing changed. Ask Buck. (The Dow Jones fund, Mar 2.)',
  'a refusal written for Buck comes back in plain words too (F6)');
select is(tests.err_detail($$select public.correct_fund_price('dow', date '2028-03-02', 19.00, 19.00, 'Official close')$$),
  'P0001: ceil_div needs a divisor above zero (got 0).', '...with its words kept in the detail');
drop trigger planted_words on public.transactions;
select lives_ok($$select public.correct_fund_price('dow', date '2028-03-02', 19.00, 19.00, 'Official close')$$,
  'with the fault gone, the same fix goes through');
select is(tests.units((select acct from k where name = 'b'), 'dow'), 5.26315790::numeric,
  'her buy got its missing units: 100 ÷ 19 = 5.26315790');

-- 4. Half B: a second fix adds only what's still missing ----------------------------------------------
-- Every known answer below is worked out by hand in docs/plans/r2-build-plan.md (Half B's tests). The
-- savings rate is 3.66% in leap-year 2028, so 1¢ earns exactly 0.0001¢ a day.

-- The second fix of Mar 1's close, refused in Half A, now works: 100 ÷ 8.50 = 11.76470589, rounded up,
-- less the 11.11111112 she has: 0.65359477 more (revision 3: the $10.50 fix above was the second).
select lives_ok($$select public.correct_fund_price('dow', date '2028-03-01', 8.50, 8.50, 'Better source')$$,
  'a second fix of a close now works');
select is(tests.units((select acct from k where name = 'a'), 'dow'), 11.76470589::numeric,
  '...and adds only what was still missing: 11.76470589 units in all');

select tests.clock('2028-03-14 17:00');
insert into public.rates (vehicle, gic_term, rate, effective_date) values ('savings', null, 3.66, '2028-01-01');
insert into public.settings (key, value, effective_date)
values ('dividend_yield:tsx', '2.8', date '2027-06-01'), ('dividend_yield:dow', '4.0', date '2027-06-01');
do $$
declare v_n text; v_id uuid;
begin
  foreach v_n in array array['f1', 'f2', 'f3', 'f4', 'f5', 'f6', 'f7', 'f8', 'f9', 'f10'] loop
    insert into public.accounts (name, is_test) values ('Test refix ' || v_n, true) returning id into v_id;
    insert into k values (v_n, v_id);
  end loop;
end;
$$;
insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at, note)
select acct, 'savings', 'deposit', 100000, public.edmonton_at('2027-08-01 10:00'), 'test' from k where name like 'f%';
-- f8's close, stored at 5:00 pm: not final yet.
insert into public.fund_prices (fund_id, price_date, close) values ('dow', '2028-03-14', 10.00);
select tests.clock('2028-03-14 21:30');
insert into public.fund_prices (fund_id, price_date, close) values
  ('dow', '2028-03-06', 10.00), ('dow', '2028-03-08', 10.00), ('dow', '2028-03-09', 10.00),
  ('dow', '2028-03-10', 10.00), ('dow', '2028-03-13', 10.00), ('dow', '2027-09-01', 400.00), ('dow', '2027-12-31', 400.00),
  ('tsx', '2027-12-01', 60.00), ('tsx', '2027-12-31', 50.00);
-- f1 (Fable's example): $100.00 at a stored $10.00: 10 units.
insert into t values ('f1', tests.trade((select acct from k where name = 'f1'), 'dow', '2028-03-08', 'buy', 10000, 10.00000000, 10.00));
-- f2: 2 units on Mar 6, then a $10.00 sale at a stored $10.00 (1 unit).
select tests.trade((select acct from k where name = 'f2'), 'dow', '2028-03-06', 'buy', 2000, 2.00000000, 10.00);
insert into t values ('f2', tests.trade((select acct from k where name = 'f2'), 'dow', '2028-03-09', 'sell', 1000, 1.00000000, 10.00, 1000));
-- f3: 1 unit on Mar 6, all of it sold at a stored $10.00 for $10.00.
select tests.trade((select acct from k where name = 'f3'), 'dow', '2028-03-06', 'buy', 1000, 1.00000000, 10.00);
insert into t values ('f3', tests.trade((select acct from k where name = 'f3'), 'dow', '2028-03-10', 'sell', 1000, 1.00000000, 10.00, 1000, true));
-- f4: 1 Dow unit from Sep 1, 2027, all of Q4. Q4's dividend, paid Mon Jan 3, 2028 at Dec 31's stored
-- $400.00: 1 × 92 × $400.00 × 4.0% ÷ 4 ÷ 92 = $4.00.
select tests.trade((select acct from k where name = 'f4'), 'dow', '2027-09-01', 'buy', 40000, 1.00000000, 400.00);
insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, posting_key, effective_at, note)
values ((select acct from k where name = 'f4'), 'savings', 'dow', 'dividend', 400,
        'dividend:2028Q1:dow:' || (select acct from k where name = 'f4'), public.edmonton_start(date '2028-01-03'), 'test');
-- f5 (close_fix_test's case h): $600.00 of the TSX fund on Dec 1, 2027 at a stored $60.00 (10 units), and
-- Q4's dividend paid Tue Jan 4, 2028 on them: 10 × 31 × $50.00 × 2.8% ÷ 4 ÷ 92 = $1.1793 → $1.18.
insert into t values ('f5', tests.trade((select acct from k where name = 'f5'), 'tsx', '2027-12-01', 'buy', 60000, 10.00000000, 60.00));
insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, posting_key, effective_at, note)
values ((select acct from k where name = 'f5'), 'savings', 'tsx', 'dividend', 118,
        'dividend:2028Q1:tsx:' || (select acct from k where name = 'f5'), public.edmonton_start(date '2028-01-04'), 'test');
-- f6 and f7 use the same close: a buy (10 units at $10.00) and a $10.00 sale (1 of 2 units).
insert into t values ('f6', tests.trade((select acct from k where name = 'f6'), 'dow', '2028-03-13', 'buy', 10000, 10.00000000, 10.00));
select tests.trade((select acct from k where name = 'f7'), 'dow', '2028-03-06', 'buy', 2000, 2.00000000, 10.00);
insert into t values ('f7', tests.trade((select acct from k where name = 'f7'), 'dow', '2028-03-13', 'sell', 1000, 1.00000000, 10.00, 1000));
-- f8: $100.00 at Mar 14's not-yet-final $10.00.
insert into t values ('f8', tests.trade((select acct from k where name = 'f8'), 'dow', '2028-03-14', 'buy', 10000, 10.00000000, 10.00));

create function tests.key(p_name text) returns text language sql as $$
  select 'fix:close:' || r.fund_id || ':' || public.edmonton_local(r.settled_at)::date || ':' || r.id
    from public.requests r where r.id = (select req from t where name = p_name);
$$;
create function tests.amount(p_key text) returns bigint language sql as $$
  select amount_cents from public.transactions where posting_key = p_key;
$$;
create function tests.line_units(p_key text) returns numeric language sql as $$
  select units from public.transactions where posting_key = p_key;
$$;

-- Fix 1 of each close, on Mar 16 (interest counts to Mar 15).
select tests.clock('2028-03-16 12:00');
select tests.as_parent();
select public.correct_fund_price('dow', date '2028-03-08', 9.90, 9.90, 'First look');
select public.correct_fund_price('dow', date '2028-03-09', 11.00, 11.00, 'First look');
select public.correct_fund_price('dow', date '2028-03-10', 10.555, 10.555, 'First look');
select public.correct_fund_price('dow', date '2027-12-31', 410.00, 410.00, 'First look');
select public.correct_fund_price('tsx', date '2027-12-01', 55.00, 55.00, 'First look');
select public.correct_fund_price('dow', date '2028-03-13', 9.00, 9.00, 'First look');
select public.correct_fund_price('dow', date '2028-03-14', 10.00, 10.00, 'Confirmed');
select public.correct_fund_price('dow', date '2028-03-14', 9.00, 9.00, 'First look');

-- 4a. Fable's example: $9.90, then $9.00.
select is(tests.line_units(tests.key('f1')), 0.10101011::numeric, 'fix 1 to $9.90: 100 ÷ 9.90 = 10.10101011, so 0.10101011 more');
-- The preview of fix 2 says what it is and adds only the difference.
create temp table pv2 as select public.close_fix_preview('dow', date '2028-03-08', 9.00) p;
select is((select p ->> 'revision_words' from pv2), 'This is the second fix of this close: it adds only what earlier fixes didn''t.',
  'the preview says this is the second fix');
select is((select p -> 'adjustments' -> 0 ->> 'extra_units' from pv2), '1.01010101',
  '...and that it adds 11.11111112 − 10.10101011 = 1.01010101 units');
select tests.clock('2028-03-20 12:00');
select tests.as_parent();
select public.correct_fund_price('dow', date '2028-03-08', 9.00, 9.00, 'Official close');
select is(tests.line_units(tests.key('f1') || ':r2'), 1.01010101::numeric, 'fix 2 posts 1.01010101 units under its own key');
select is(tests.line_units(tests.key('f1') || ':r2'), (select (p -> 'adjustments' -> 0 ->> 'extra_units')::numeric from pv2),
  '...exactly what the preview said');
select is(tests.units((select acct from k where name = 'f1'), 'dow'), 11.11111112::numeric,
  'she has exactly 11.11111112 units, the same as one fix straight to $9.00');
select is((select count(*)::int from public.notifications where dedupe_key like tests.key('f1') || '%'), 2,
  'two fixes, two notices (the second isn''t lost to the first one''s key)');
select is((select body from public.notifications where dedupe_key = tests.key('f1') || ':r2'),
  'The Dow Jones fund''s Mar 8 close was really $9.00, not $9.90, so your buy should have got a little more. We added the missing bit — worth about $9.09. A fix like this can only add, never take away.',
  'her second notice: the close fix 1 stored is the "not"');
select results_eq(
  $$select revision, units from public.close_fix_lines where request_id = (select req from t where name = 'f1') order by revision$$,
  $$values (1, 0.10101011::numeric), (2, 1.01010101::numeric)$$, 'each fix''s units are recorded with its revision');
select ok((select summary from public.parent_actions where action = 'correct_fund_price' order by id desc limit 1)
          like 'Fixed the Dow Jones close for Mar 8: $9.9000 → $9.0000. (Fix 2 of this close.) 1 trade corrected.',
  'the log says which fix it was');
select is((select (details ->> 'revision')::int from public.parent_actions where action = 'correct_fund_price' order by id desc limit 1), 2,
  '...and keeps the revision');

-- 4b. A sale by amount: $11.00, then $12.00.
select tests.as_parent();
select public.correct_fund_price('dow', date '2028-03-09', 12.00, 12.00, 'Official close');
select is(tests.line_units(tests.key('f2')), 0.09090910::numeric, 'sale fix 1 to $11.00: 10 ÷ 11 = 0.90909090, so 0.09090910 back');
select is(tests.line_units(tests.key('f2') || ':r2'), 0.07575757::numeric, 'sale fix 2 to $12.00: 0.83333333, so 0.07575757 more back');
select is(tests.units((select acct from k where name = 'f2'), 'dow'), 1.16666667::numeric,
  '...0.16666667 back in all, the same as one fix: 2 − 0.83333333 = 1.16666667 units');
select is((select count(*)::int from public.transactions where posting_key like tests.key('f2') || '%money'), 0,
  '...and no money missing either time (the proceeds round up to $10.00)');

-- 4c. A sale of everything: the money isn't paid twice.
select is(tests.amount(tests.key('f3')), 57::bigint, 'fix 1 to $10.555: 56¢ missing, plus 6 days × 56 × 0.0001¢ = 0.0336¢ → 1¢');
select tests.as_parent();
select public.correct_fund_price('dow', date '2028-03-10', 10.70, 10.70, 'Official close');
select is(tests.amount(tests.key('f3') || ':r2'), 15::bigint,
  'fix 2 to $10.70: $10.70 − $10.00 − 56¢ = 14¢, plus interest on the 14¢ only: 10 days × 0.0014¢ → 1¢');
select is((select sum(cents)::int from public.close_fix_lines where request_id = (select req from t where name = 'f3')), 70,
  '...70¢ of missing money in all, never paid twice');

-- 4d. A quarter's dividend at a fixed quarter-end close.
select is(tests.amount('fix:close:dow:2027-12-31:dividend:' || (select acct from k where name = 'f4')), 11::bigint,
  'dividend fix 1 to $410: 10¢ missing, plus 73 days × 0.001¢ → 1¢');
select tests.as_parent();
select public.correct_fund_price('dow', date '2027-12-31', 420.00, 420.00, 'Official close');
select is(tests.amount('fix:close:dow:2027-12-31:dividend:' || (select acct from k where name = 'f4') || ':r2'), 11::bigint,
  'dividend fix 2 to $420: 10¢ more, plus 77 days × 0.001¢ → 1¢');
select is((select sum(cents)::int from public.close_fix_lines where dividend_id is not null
            and account_id = (select acct from k where name = 'f4')), 20, '...$4.20 in all, the dividend at the right close');

-- 4e. Dividends on added units across two fixes (close_fix_test's case h, in two steps).
select is(tests.line_units(tests.key('f5')), 0.90909091::numeric, 'case h fix 1 to $55: 600 ÷ 55 = 10.90909091, so 0.90909091 more');
select is((select dividend_cents from public.close_fix_lines where request_id = (select req from t where name = 'f5') and revision = 1),
  11::bigint, '...and Q4''s dividend with them: 129¢ − 118¢ = 11¢');
select tests.as_parent();
select public.correct_fund_price('tsx', date '2027-12-01', 50.00, 50.00, 'Official close');
select is(tests.line_units(tests.key('f5') || ':r2'), 1.09090909::numeric, 'fix 2 to $50: 1.09090909 more');
select is((select dividend_cents from public.close_fix_lines where request_id = (select req from t where name = 'f5') and revision = 2),
  13::bigint, '...and the dividend on all 2 added units, 142¢ − 118¢, less the 11¢ already added: 13¢');
select is(tests.units((select acct from k where name = 'f5'), 'tsx'), 12::numeric, '2 units and 24¢ in all: exactly what one fix to $50 gives');
select is(tests.amount(tests.key('f5') || ':r2:dividends'), 14::bigint, '...the 13¢ with 76 days × 0.0013¢ → 1¢ of interest');

-- 4f. Two kids, one close: her buy gains, her sister's sale was already in her favour.
select tests.as_parent();
select public.correct_fund_price('dow', date '2028-03-13', 8.50, 8.50, 'Official close');
select is(tests.units((select acct from k where name = 'f6'), 'dow'), 11.76470589::numeric, 'the buy gets its units over two fixes');
select is((select count(*)::int from public.transactions where posting_key like tests.key('f7') || '%'), 0, 'the sale gets nothing');
select is((select count(*)::int from public.notifications where account_id = (select acct from k where name = 'f7')), 0,
  '...and no notice');

-- 4g. A confirm isn't a revision.
select ok(tests.line_units(tests.key('f8')) = 1.11111112 and tests.line_units(tests.key('f8') || ':r2') is null,
  'confirming a not-yet-final close, then fixing it, uses the first fix''s keys');

-- 4h. Back toward the old value: nothing posts, the close is stored (D1), and it says why.
select tests.clock('2028-03-21 12:00');
select tests.as_parent();
create temp table pv3 as select public.close_fix_preview('dow', date '2028-03-08', 9.90) p;
select is((select p ->> 'nothing_words' from pv3),
  'An earlier fix already gave her more than this one would. A fix can only add, so nothing changes. If the earlier fix was a mistake, ask Buck.',
  'fix 3 back to $9.90: the preview says nothing changes, and why');
select is((select p -> 'adjustments' -> 0 ->> 'words' from pv3), 'No change: an earlier fix already gave her more.',
  '...for her buy too');
create temp table before3 as select (select count(*) from public.transactions) n, (select count(*) from public.notifications) m;
select lives_ok($$select public.correct_fund_price('dow', date '2028-03-08', 9.90, 9.90, 'Second look')$$,
  'fix 3 goes through');
select ok((select count(*) from public.transactions) = (select n from before3)
          and (select count(*) from public.notifications) = (select m from before3), '...posting nothing and telling no one');
select is((select close from public.fund_prices where fund_id = 'dow' and price_date = '2028-03-08'), 9.90::numeric,
  '...but the corrected close is stored (Dad, Dec 11)');
select is((select summary from public.parent_actions where action = 'correct_fund_price' order by id desc limit 1),
  'Fixed the Dow Jones close for Mar 8: $9.0000 → $9.9000. (Fix 3 of this close.) 1 left as it was: no change to her units (an earlier fix already gave her more).',
  '...and the log says "no change to her units"');
-- Fix 4 to $8.50: 100 ÷ 8.50 = 11.76470589, so 0.65359477 more, as revision 4.
select tests.clock('2028-03-22 12:00');
select tests.as_parent();
select public.correct_fund_price('dow', date '2028-03-08', 8.50, 8.50, 'Official close, rechecked');
select is(tests.line_units(tests.key('f1') || ':r4'), 0.65359477::numeric, 'fix 4 to $8.50 adds 0.65359477 more, as revision 4');

-- 4i. The books still add up, and nothing twice.
create function tests.recon(p_name text) returns jsonb language sql as $$
  select coalesce(jsonb_agg(p), '[]'::jsonb)
    from jsonb_array_elements(public.reconcile_account((select acct from k where name = p_name), date '2028-03-22',
                                                       date '2027-08-01', date '2027-08-01')) p
   where p ->> 'code' in ('posting', 'worth', 'app_figures', 'fund_cost', 'negative', 'duplicate')
     and p ->> 'message' <> 'A deposit line doesn''t match an approved request.';
$$;
select is(tests.recon('f1'), '[]'::jsonb, 'reconcile: four fixes of a buy check out');
select is(tests.recon('f2'), '[]'::jsonb, '...two fixes of a sale by amount');
select is(tests.recon('f3'), '[]'::jsonb, '...two fixes of a sale of everything');
select is(tests.recon('f4'), '[]'::jsonb, '...two fixes of a dividend');
select is(tests.recon('f5'), '[]'::jsonb, '...two fixes with dividends on added units');
select is((select count(*)::int from public.parent_actions where action = 'correct_fund_price'
            and details ->> 'fund_id' = 'dow' and details ->> 'price_date' = '2028-03-08'), 4, 'four fixes, four log rows');

-- 4j. Fixes made before revisions are filled in from the parent log, checked against the ledger.
-- f9: a fix as the old function left it: its units line and its log row, with no close_fix_lines row.
select tests.clock('2028-03-22 21:30');
insert into public.fund_prices (fund_id, price_date, close) values ('dow', '2028-03-15', 10.00);
insert into t values ('f9', tests.trade((select acct from k where name = 'f9'), 'dow', '2028-03-15', 'buy', 10000, 10.00000000, 10.00));
insert into t values ('f10', tests.trade((select acct from k where name = 'f10'), 'dow', '2028-03-15', 'buy', 5000, 5.00000000, 10.00));
insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, units, posting_key, effective_at, note, corrects_id)
values ((select acct from k where name = 'f9'), 'stock', 'dow', 'correction', 0, 1.11111112, tests.key('f9'), public.app_now(), 'old fix',
        (select id from public.transactions where posting_key = 'trade:' || (select req from t where name = 'f9') || ':fund'));
insert into public.parent_actions (done_by, action, summary, details)
values ('00000000-0000-0000-0000-00000000000f', 'correct_fund_price', 'Fixed the Dow Jones close for Mar 15 (old fix).',
        jsonb_build_object('fund_id', 'dow', 'price_date', '2028-03-15', 'adjustments', jsonb_build_array(jsonb_build_object(
          'kind', 'buy', 'vehicle', 'stock', 'account_id', (select acct from k where name = 'f9'),
          'request_id', (select req from t where name = 'f9'), 'extra_units', 1.11111112, 'cents', 0, 'interest_cents', 0,
          'dividend_cents', 0, 'dividend_interest_cents', 0))));
select is(private.close_fix_lines_backfill(), 1, 'the backfill fills in a fix made the old way');
select results_eq($$select revision, kind, units from public.close_fix_lines where request_id = (select req from t where name = 'f9')$$,
  $$values (1, 'buy', 1.11111112::numeric)$$, '...as revision 1, with its units');
select is(private.close_fix_lines_backfill(), 0, '...and run again, adds nothing');
-- f10: the log says 0.55 units, the ledger has 0.5: the backfill stops.
insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, units, posting_key, effective_at, note, corrects_id)
values ((select acct from k where name = 'f10'), 'stock', 'dow', 'correction', 0, 0.5, tests.key('f10'), public.app_now(), 'old fix',
        (select id from public.transactions where posting_key = 'trade:' || (select req from t where name = 'f10') || ':fund'));
insert into public.parent_actions (done_by, action, summary, details)
values ('00000000-0000-0000-0000-00000000000f', 'correct_fund_price', 'Fixed the Dow Jones close for Mar 15 (old fix).',
        jsonb_build_object('fund_id', 'dow', 'price_date', '2028-03-15', 'adjustments', jsonb_build_array(jsonb_build_object(
          'kind', 'buy', 'vehicle', 'stock', 'account_id', (select acct from k where name = 'f10'),
          'request_id', (select req from t where name = 'f10'), 'extra_units', 0.55))));
select throws_like('select private.close_fix_lines_backfill()', 'close_fix_lines backfill: fix:close:dow:2028-03-15:% doesn''t match parent log row %',
  'a log row that doesn''t match its ledger line stops the backfill');

-- 4k. Permissions: append-only, and parent only.
select throws_like($$update public.close_fix_lines set units = 9 where revision = 1$$, '%append-only%',
  'close_fix_lines is append-only');
select is(array(select r from unnest(array['anon', 'authenticated', 'service_role']) r
                 where has_table_privilege(r, 'public.close_fix_lines', 'insert')), '{}'::text[],
  'nobody writes close_fix_lines directly');

-- 4l. Fable review 3, test gaps 4 and 5 ---------------------------------------------------------------
-- Gap 4, g4: a sale by amount with other trades before and after it. 1 unit at $10.00 (Mar 17) and 2.5
-- at $8.00 (Mar 20); a $10.00 sale at a stored $10.00 on Mar 21 (1 unit); then 1 more unit at $10.00
-- (Mar 22). Fix 1 to $11.00: 10 ÷ 11 = 0.90909090, so 0.09090910 back; fix 2 to $12.00: 0.83333333, so
-- 0.07575757 more back. 1 + 2.5 − 0.83333333 + 1 = 3.66666667 units.
-- Gap 4, g6: a Sell all after two buys. 1 unit at $10.00 and 2.5 at $8.00; all 3.5 sold at a stored
-- $10.00 on Mar 23 for $35.00. Fix 1 to $10.50: $36.75, so $1.75 missing; fix 2 to $11.00: $38.50, so
-- $1.75 more, never the first $1.75 again.
-- Gap 5, g5: a trade that settles after its close was already fixed once. Mar 17's Dow close is fixed
-- from $10.00 to $9.00 with no trade at it; then a stuck $100.00 buy settles at its own close as it is
-- now, $9.00: 11.11111112 units. Fix 2 to $8.50: 100 ÷ 8.50 = 11.76470589, so 0.65359477 more, the last
-- difference only.
select tests.clock('2028-03-24 21:30');
do $$
declare v_n text; v_id uuid;
begin
  foreach v_n in array array['g4', 'g5', 'g6'] loop
    insert into public.accounts (name, is_test) values ('Test refix ' || v_n, true) returning id into v_id;
    insert into k values (v_n, v_id);
  end loop;
end;
$$;
insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at, note)
select acct, 'savings', 'deposit', 100000, public.edmonton_at('2028-03-16 10:00'), 'test' from k where name like 'g%';
insert into public.fund_prices (fund_id, price_date, close) values
  ('nasdaq100', '2028-03-17', 10.00), ('nasdaq100', '2028-03-20', 8.00), ('nasdaq100', '2028-03-21', 10.00),
  ('nasdaq100', '2028-03-22', 10.00), ('nasdaq100', '2028-03-23', 10.00), ('dow', '2028-03-17', 10.00);
select tests.trade((select acct from k where name = 'g4'), 'nasdaq100', '2028-03-17', 'buy', 1000, 1.00000000, 10.00);
select tests.trade((select acct from k where name = 'g4'), 'nasdaq100', '2028-03-20', 'buy', 2000, 2.50000000, 8.00);
insert into t values ('g4', tests.trade((select acct from k where name = 'g4'), 'nasdaq100', '2028-03-21', 'sell', 1000, 1.00000000, 10.00, 857));
select tests.trade((select acct from k where name = 'g4'), 'nasdaq100', '2028-03-22', 'buy', 1000, 1.00000000, 10.00);
select tests.trade((select acct from k where name = 'g6'), 'nasdaq100', '2028-03-17', 'buy', 1000, 1.00000000, 10.00);
select tests.trade((select acct from k where name = 'g6'), 'nasdaq100', '2028-03-20', 'buy', 2000, 2.50000000, 8.00);
insert into t values ('g6', tests.trade((select acct from k where name = 'g6'), 'nasdaq100', '2028-03-23', 'sell', 3500, 3.50000000, 10.00, 3000, true));
select tests.clock('2028-03-27 12:00');
select tests.as_parent();
select public.correct_fund_price('dow', date '2028-03-17', 9.00, 9.00, 'First look');
select public.correct_fund_price('nasdaq100', date '2028-03-21', 11.00, 11.00, 'First look');
select public.correct_fund_price('nasdaq100', date '2028-03-23', 10.50, 10.50, 'First look');
-- g5's stuck buy settles now, at its own close as stored: $9.00.
insert into t values ('g5', tests.trade((select acct from k where name = 'g5'), 'dow', '2028-03-17', 'buy', 10000, 11.11111112, 9.00));
select tests.clock('2028-03-29 12:00');
select tests.as_parent();
select public.correct_fund_price('dow', date '2028-03-17', 8.50, 8.50, 'Official close');
select public.correct_fund_price('nasdaq100', date '2028-03-21', 12.00, 12.00, 'Official close');
select public.correct_fund_price('nasdaq100', date '2028-03-23', 11.00, 11.00, 'Official close');
select results_eq($$select revision, units from public.close_fix_lines where request_id = (select req from t where name = 'g4') order by revision$$,
  $$values (1, 0.09090910::numeric), (2, 0.07575757::numeric)$$, 'gap 4: a sale by amount between other trades gets its units back over two fixes');
select is(tests.units((select acct from k where name = 'g4'), 'nasdaq100'), 3.66666667::numeric,
  '...3.66666667 units in all, as one fix to $12.00 gives');
select results_eq($$select revision, cents from public.close_fix_lines where request_id = (select req from t where name = 'g6') order by revision$$,
  $$values (1, 175::bigint), (2, 175::bigint)$$, 'gap 4: a Sell all after two buys gets $1.75, then $1.75 more');
select is(tests.units((select acct from k where name = 'g6'), 'nasdaq100'), 0::numeric, '...and still holds no units');
select is((select count(*)::int from public.close_fix_lines where request_id = (select req from t where name = 'g5')), 1,
  'gap 5: the buy that settled after fix 1 is touched by fix 2 only');
select is(tests.line_units(tests.key('g5') || ':r2'), 0.65359477::numeric, '...which adds just the last difference: 0.65359477');
select is(tests.units((select acct from k where name = 'g5'), 'dow'), 11.76470589::numeric, '...11.76470589 units in all');

-- F6: the one refusal written for Dad from inside a fix keeps its words.
insert into public.fund_splits (fund_id, split_date, ratio_from, ratio_to, source) values ('tsx', '2028-01-10', 1, 2, 'test');
select throws_like($$select public.correct_fund_price('tsx', date '2027-12-01', 49.00, 49.00, 'Official close')$$,
  'The TSX fund split after Dec 1, so this fix needs working out by hand. Ask Buck.',
  'a split since the close keeps Dad''s own words (F6)');

select * from finish();
rollback;

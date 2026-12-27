-- Fable review 3 (Moose's triage, Dec 12): three fixes to stuck trades (R1).
--   F1: while a stuck trade is still waiting, its alert can't be acknowledged ("Cancel the trade or let it
--       settle first"): acknowledging used to take the Cancel button away, and the alert never came back.
--   F3: a passing database hiccup (a deadlock, a serialization failure, a lock timeout) isn't a stuck
--       trade: the night's settle fails and the next run tries again; nothing is recorded or alerted.
--   F4: a stuck trade's alert gives its latest reason, not the first night's; so does the parent log
--       when Dad cancels it. (trade_failures keeps the first night's, as it always has.)
begin;
select plan(17);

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
create function tests.clock(p_at text) returns void language sql as $$
  insert into public.settings (key, value, effective_date) values ('clock_override', p_at, date '2026-01-01');
$$;
create function tests.as_user(p_user uuid, p_aal text default 'aal1') returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', p_user, 'role', 'authenticated', 'aal', p_aal)::text, true);
$$;
create function tests.as_parent() returns void language sql as $$
  select tests.as_user('00000000-0000-0000-0000-00000000000f', 'aal2');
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
create function tests.err(p_sql text) returns text language plpgsql as $$
begin
  execute p_sql;
  return null;
exception when others then
  return sqlerrm;
end;
$$;
create function tests.req(p_username text, p_fund text) returns bigint language sql as $$
  select id from public.requests where account_id = tests.acct(p_username) and fund_id = p_fund order by id desc limit 1;
$$;
create function tests.alert(p_req bigint) returns public.alerts language sql as $$
  select * from public.alerts al where al.kind::text = 'trade_failed' and al.details ->> 'request_id' = p_req::text
   order by al.id desc limit 1;
$$;
-- A planted refusal on one request's ledger lines, with the given error code and words.
create table tests.planted (request_id bigint primary key, code text, words text);
create function tests.planted_fault() returns trigger language plpgsql as $t$
declare v tests.planted;
begin
  select * into v from tests.planted p where p.request_id = new.request_id;
  if found then
    raise exception using errcode = v.code, message = v.words;
  end if;
  return new;
end;
$t$;
create trigger tests_planted before insert on public.transactions for each row execute function tests.planted_fault();

insert into auth.users (id, email) values ('00000000-0000-0000-0000-00000000000f', 'parent@test.invalid');
insert into public.profiles (user_id, role, username, display_name)
  values ('00000000-0000-0000-0000-00000000000f', 'parent', 'test_parent', 'Parent');
insert into public.fund_prices (fund_id, price_date, close)
select f.id, d::date, 50.00
  from public.funds f, generate_series(date '2028-05-01', date '2028-05-12', interval '1 day') d
 where extract(isodow from d) < 6
   and not exists (select 1 from public.market_holidays h
                    where h.market = f.market and h.holiday_date = d::date and h.kind = 'closed');

select tests.clock('2028-05-01 08:00');
select tests.new_kid('kid_f');
select tests.new_kid('kid_g');
insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at, note)
values (tests.acct('kid_f'), 'savings', 'deposit', 30000, public.edmonton_at('2028-05-01 09:00'), 'test'),
       (tests.acct('kid_g'), 'savings', 'deposit', 30000, public.edmonton_at('2028-05-01 09:00'), 'test');

-- 1. F1: a stuck trade's alert stays up while the trade waits --------------------------------------

select tests.clock('2028-05-01 10:00');
select tests.as_kid('kid_f');
select public.request_trade('tsx', 'buy', 25000);
select tests.nobody();
-- The money held for it goes missing (the "short buy"), so it can't settle.
insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at, note)
values (tests.acct('kid_f'), 'savings', 'withdraw', -10000, public.edmonton_at('2028-05-01 11:00'), 'test: the planted shortfall');
select tests.clock('2028-05-01 21:30');
select public.settle_trades(date '2028-05-01');
select ok((tests.alert(tests.req('kid_f', 'tsx'))).resolved_at is null
          and (tests.alert(tests.req('kid_f', 'tsx'))).message like '%less than%', 'her buy is stuck, with an open alert giving the reason');

select tests.as_parent();
select is(tests.err(format('select public.acknowledge_alert(%s)', (tests.alert(tests.req('kid_f', 'tsx'))).id)),
  'This trade is still waiting. Cancel the trade or let it settle first.',
  'Dad can''t acknowledge it while the trade waits, in plain words (F1)');
select ok((tests.alert(tests.req('kid_f', 'tsx'))).resolved_at is null, '...so the alert, and its Cancel button, stay up');
select is((select count(*)::int from public.parent_actions where action = 'acknowledge_alert'), 0, '...and nothing is logged');
-- Any other alert can still be acknowledged.
insert into public.alerts (kind, account_id, message) values ('test', tests.acct('kid_f'), 'Test alert');
select lives_ok(format('select public.acknowledge_alert(%s)', (select id from public.alerts where kind = 'test')),
  'an ordinary alert can still be acknowledged');

-- 2. F4: the alert gives the latest reason ----------------------------------------------------------

select tests.nobody();
-- Her money is back, but something else now refuses it.
insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at, note)
values (tests.acct('kid_f'), 'savings', 'deposit', 10000, public.edmonton_at('2028-05-02 09:00'), 'test: the money back');
insert into tests.planted values (tests.req('kid_f', 'tsx'), 'P0001', 'Planted: a second reason.');
select tests.clock('2028-05-02 21:30');
select public.settle_trades(date '2028-05-02');
select is((select count(*)::int from public.alerts al where al.kind::text = 'trade_failed'
            and al.details ->> 'request_id' = tests.req('kid_f', 'tsx')::text), 1, 'still one alert for it');
select ok((tests.alert(tests.req('kid_f', 'tsx'))).message like '%Planted: a second reason.%'
          and (tests.alert(tests.req('kid_f', 'tsx'))).message not like '%less than%',
  'the alert now gives the latest reason (F4)');
select is((tests.alert(tests.req('kid_f', 'tsx'))).details ->> 'error', 'Planted: a second reason.', '...in its details too');
select ok((select error like '%less than%' from public.trade_failures where request_id = tests.req('kid_f', 'tsx')),
  'trade_failures keeps the first night''s reason (append-only)');
select tests.clock('2028-05-03 09:00');
select tests.as_parent();
select public.cancel_stuck_trade(tests.req('kid_f', 'tsx'), 'Test: cancelled');
select is((select details ->> 'error' from public.parent_actions where action = 'cancel_stuck_trade'), 'Planted: a second reason.',
  'the parent log of the cancel gives the latest reason too');
select ok((tests.alert(tests.req('kid_f', 'tsx'))).resolved_at is not null, 'once cancelled, the alert settles');

-- 3. F3: a passing hiccup is tried again, not recorded as stuck -------------------------------------

select tests.clock('2028-05-04 10:00');
select tests.as_kid('kid_g');
select public.request_trade('dow', 'buy', 10000);
select tests.nobody();
select tests.clock('2028-05-04 21:30');
insert into tests.planted values (tests.req('kid_g', 'dow'), '40P01', 'deadlock detected');
select throws_ok('select public.settle_trades(date ''2028-05-04'')', '40P01', 'deadlock detected',
  'a deadlock fails the night''s settle, so the next run tries again (F3)');
update tests.planted set code = '40001', words = 'could not serialize access' where request_id = tests.req('kid_g', 'dow');
select throws_ok('select public.settle_trades(date ''2028-05-04'')', '40001', 'could not serialize access',
  '...so does a serialization failure');
update tests.planted set code = '55P03', words = 'lock timeout' where request_id = tests.req('kid_g', 'dow');
select throws_ok('select public.settle_trades(date ''2028-05-04'')', '55P03', 'lock timeout', '...and a lock timeout');
select ok(not exists (select 1 from public.trade_failures where request_id = tests.req('kid_g', 'dow'))
          and (tests.alert(tests.req('kid_g', 'dow'))).id is null, '...and none is recorded or alerted as a stuck trade');
delete from tests.planted;
select public.settle_trades(date '2028-05-04');
select is((select status::text from public.requests where id = tests.req('kid_g', 'dow')), 'settled',
  'once the hiccup passes, it settles at its own close');
select is((select units from public.transactions where request_id = tests.req('kid_g', 'dow') and vehicle = 'stock'),
  2.00000000::numeric, '...$100.00 at $50.00: 2 units');

select * from finish();
rollback;

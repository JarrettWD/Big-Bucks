-- Stage 12 block 1, item 6: the "Record a market closure" screen's preview
-- (parent_change_preview's record_market_closure and record_early_close actions).
--   * the preview changes nothing: holidays, requests, notices, the log and the preview flag;
--   * it shows exactly the notices and the log line the real call then writes;
--   * it lists the trades that move (and, for an early close, those that still happen at it);
--   * it refuses what the real call refuses, in the same words;
--   * only Dad, with his authenticator code, can ask.
begin;
select plan(25);

-- Test helpers ----------------------------------------------------------------

create schema tests;
grant usage on schema tests to authenticated, service_role;

create function tests.clock(p_at text) returns void language sql as $$
  insert into public.settings (key, value, effective_date) values ('clock_override', p_at, date '2026-01-01');
$$;
create function tests.as_user(p_user uuid, p_aal text default 'aal1') returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', p_user, 'role', 'authenticated', 'aal', p_aal)::text, true);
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
create function tests.err(p_sql text) returns text language plpgsql as $$
begin
  execute p_sql;
  return null;
exception when others then
  return sqlerrm;
end;
$$;
-- A kid who has signed (and Dad has countersigned) the latest agreement, with $100.00 in savings.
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
  insert into public.agreement_signatures (account_id, version, signer, signed_by, copy)
    values (v_acct, (select max(av.version) from public.agreement_versions av), 'kid', v_user, '{}'::jsonb);
  insert into public.agreement_signatures (account_id, version, signer, signed_by)
    values (v_acct, (select max(av.version) from public.agreement_versions av), 'parent', v_user);
  insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at)
    values (v_acct, 'savings', 'deposit', 10000, public.edmonton_at('2026-12-01 09:00'));
  return v_acct;
end;
$$;
-- A buy she asks for at an Alberta time.
create function tests.buy(p_username text, p_fund text, p_at text) returns bigint language plpgsql as $$
declare
  v_id bigint;
begin
  perform tests.clock(p_at);
  perform tests.as_kid(p_username);
  v_id := public.request_trade(p_fund, 'buy', 1000);
  perform set_config('request.jwt.claims', '', true);
  return v_id;
end;
$$;
-- Everything a preview must leave alone, as one line.
create function tests.state() returns text language sql as $$
  select (select count(*) from public.market_holidays) || ' holidays, '
      || (select count(*) from public.notifications) || ' notices, '
      || (select count(*) from public.parent_actions) || ' log lines, '
      || (select string_agg(r.id || ':' || r.status, ',' order by r.id) from public.requests r) || ', flag "'
      || coalesce(current_setting('bigbucks.preview', true), '') || '"';
$$;
-- The moving or staying list from a preview, as rows.
create function tests.trades(p_preview jsonb, p_list text)
returns table (kid text, is_test boolean, fund text, side text, amount_cents bigint, body text)
language sql as $$
  select x.kid, x.is_test, x.fund, x.side, x.amount_cents, x.body
    from jsonb_to_recordset(p_preview -> 'facts' -> p_list)
         as x(kid text, is_test boolean, fund text, side text, amount_cents bigint, body text);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-00000000000f', 'parent@test.invalid');
insert into public.profiles (user_id, role, username, display_name)
  values ('00000000-0000-0000-0000-00000000000f', 'parent', 'test_parent', 'Parent');

select tests.new_kid('kid_a');
select tests.new_kid('kid_b');
select tests.new_kid('kid_t', true);

-- 1. A whole day closed: Mon Dec 7 ----------------------------------------------------------------

create temp table r (k text primary key, id bigint);
insert into r values
  ('a_dow',  tests.buy('kid_a', 'dow',       '2026-12-07 08:00')),
  ('t_nas',  tests.buy('kid_t', 'nasdaq100', '2026-12-07 08:30')),
  ('b_tsx',  tests.buy('kid_b', 'tsx',       '2026-12-07 09:00'));   -- Toronto: stays on Dec 7
select tests.clock('2026-12-07 10:00');

select tests.as_kid('kid_a');
select is(tests.err($$select public.parent_change_preview('record_market_closure',
                        '{"market": "nyse", "date": "2026-12-07", "note": "Snow day"}')$$),
  'Only a parent signed in with the second step (the authenticator code) can do this.', 'a kid can''t ask for the preview');
select tests.as_parent('aal1');
select is(tests.err($$select public.parent_change_preview('record_market_closure',
                        '{"market": "nyse", "date": "2026-12-07", "note": "Snow day"}')$$),
  'Only a parent signed in with the second step (the authenticator code) can do this.', '...nor Dad without his code');

select tests.as_parent();
create temp table before as select tests.state() as s;
create temp table p as select public.parent_change_preview('record_market_closure',
  '{"market": "nyse", "date": "2026-12-07", "note": "Snow day"}') as j;

select is((select j ->> 'problem' from p), null, 'the preview finds no problem');
select is((select j ->> 'summary' from p),
  'Recorded that the New York Stock Exchange was closed on Dec 7: Snow day.', 'it shows the log line');
select results_eq($$select * from tests.trades((select j from p), 'moving')$$,
  $$values ('Test kid_a', false, 'Dow Jones', 'buy', 1000::bigint,
            'The New York Stock Exchange was closed on Dec 7, so your Dow Jones buy will happen at the next close, on Dec 8.'),
           ('Test kid_t', true, 'Nasdaq-100', 'buy', 1000::bigint,
            'The New York Stock Exchange was closed on Dec 7, so your Nasdaq-100 buy will happen at the next close, on Dec 8.')$$,
  'it lists the two New York buys that move, the test account last, each with her notice; the Toronto buy isn''t there');
select is((select jsonb_array_length(j -> 'notices') from p), 2, 'two notices, one for each girl''s trade');
select is((select j -> 'facts' -> 'staying' from p), null, 'a whole closed day has no "still happens" list');
select is(tests.state(), (select s from before), 'the preview changed nothing: holidays, notices, log, requests, flag');
select is(public.is_trading_day('nyse', '2026-12-07'), true, '...and Dec 7 is still a trading day');

select lives_ok($$select public.record_market_closure('nyse', '2026-12-07', 'Snow day')$$, 'Dad records it');
select results_eq(
  $$select n.title, n.body from public.notifications n where n.dedupe_key like 'closure:nyse:2026-12-07:%' order by n.id$$,
  $$select x.title, x.body from jsonb_to_recordset((select j -> 'facts' -> 'moving' from p)) as x(title text, body text)$$,
  'the real call writes exactly the notices the preview showed');
select is((select summary from public.parent_actions order by id desc limit 1), (select j ->> 'summary' from p),
  '...and exactly the log line');

-- 2. It refuses what the real call refuses, in the same words -----------------------------------

select is((public.parent_change_preview('record_market_closure',
             '{"market": "nyse", "date": "2026-12-07", "note": "Again"}')) ->> 'problem',
  tests.err($$select public.record_market_closure('nyse', '2026-12-07', 'Again')$$),
  'a day already closed: the same refusal as the real call');
select is((public.parent_change_preview('record_market_closure',
             '{"market": "nyse", "date": "2026-12-07", "note": "Again"}')) ->> 'problem',
  'The New York Stock Exchange already doesn''t trade on Dec 7.', '...which says so');
select is((public.parent_change_preview('record_market_closure',
             '{"market": "tsx", "date": "2026-12-08", "note": " "}')) ->> 'problem',
  'Say why the market was closed (for example "National day of mourning").', 'a note is required');
select is((public.parent_change_preview('record_market_closure', '{"market": "lse", "date": "2026-12-08", "note": "x"}'))
            ->> 'problem',
  'Choose the market: New York or Toronto.', 'an unknown market gets a plain message, not a cast error');
select is((public.parent_change_preview('record_market_closure', '{"market": "tsx", "note": "x"}')) ->> 'problem',
  'Choose the day.', 'so does a missing day');

-- 3. An early close: Wed Dec 9 at 1:00 pm Toronto time (11:00 am Alberta) -------------------------

insert into r values
  ('a_nas', tests.buy('kid_a', 'nasdaq100', '2026-12-09 08:00')),   -- before the early close: stays
  ('b_dow', tests.buy('kid_b', 'dow',       '2026-12-09 12:00'));   -- after it: moves to Dec 10
select tests.clock('2026-12-09 12:30');
select tests.as_parent();
drop table before;
create temp table before as select tests.state() as s;
create temp table e as select public.parent_change_preview('record_early_close',
  '{"market": "nyse", "date": "2026-12-09", "closes_at": "13:00", "note": "Systems outage"}') as j;

select is((select j ->> 'summary' from e),
  'Recorded that the New York Stock Exchange closed early on Dec 9 at 1:00 pm Toronto time: Systems outage.',
  'the early close''s log line');
select results_eq($$select * from tests.trades((select j from e), 'moving')$$,
  $$values ('Test kid_b', false, 'Dow Jones', 'buy', 1000::bigint,
            'The New York Stock Exchange closed early on Dec 9, before your Dow Jones buy could happen. It will happen at the next close, on Dec 10.')$$,
  'the buy asked for after 1:00 pm Toronto time moves, with her notice');
select results_eq($$select kid, fund, side, amount_cents from tests.trades((select j from e), 'staying')$$,
  $$values ('Test kid_a', 'Nasdaq-100', 'buy', 1000::bigint)$$,
  'the buy asked for before it still happens at the early close');
select is(tests.state(), (select s from before), 'the early-close preview changed nothing either');
select is((public.parent_change_preview('record_early_close',
             '{"market": "nyse", "date": "2026-12-09", "closes_at": "1pm", "note": "x"}')) ->> 'problem',
  'Choose the time it closed (Toronto time).', 'a time it can''t read gets a plain message');
select is((public.parent_change_preview('record_early_close',
             '{"market": "nyse", "date": "2026-12-09", "closes_at": "17:00", "note": "x"}')) ->> 'problem',
  tests.err($$select public.record_early_close('nyse', '2026-12-09', '17:00', 'x')$$),
  'a time outside trading hours: the same refusal as the real call');

select lives_ok($$select public.record_early_close('nyse', '2026-12-09', '13:00', 'Systems outage')$$,
  'Dad records the early close');
select results_eq(
  $$select n.body from public.notifications n where n.dedupe_key like 'early_close:nyse:2026-12-09:%' order by n.id$$,
  $$select x.body from jsonb_to_recordset((select j -> 'facts' -> 'moving' from e)) as x(body text)$$,
  'the real call writes exactly the notice the preview showed');

select * from finish();
rollback;

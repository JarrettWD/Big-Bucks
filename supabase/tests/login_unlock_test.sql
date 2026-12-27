-- R4 (review fixes, docs/plans/review-fixes-plan.md): a parent "Unlock", and shorter locks (S1).
--
-- Today the only way to lift a lock is a PIN reset, and locks grow to 24 hours (a second within a week
-- lasts an hour, a third 24 hours). Siblings share devices, so that's too harsh. Decided (Moose,
-- 2026-12-08):
--   * a lock lasts 15 minutes, then 1 hour for another of the same kind within 24 hours; never longer;
--   * the escalation starts over after she signs in successfully;
--   * a right PIN also resets the day's count of wrong PINs (the 20 that lock her username everywhere);
--   * Dad can Unlock her (parent with the authenticator code, logged): every lock on her username is
--     lifted, her PIN and her sessions are untouched, and the lockout alert settles;
--   * Dad's alert says when it's the second lock today.
-- Kept as is (tested in logins_test, audit_second_test): a right PIN during a lock is refused, and
-- 5 wrong in a row lock one device.
begin;
select plan(26);

create schema tests;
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
create function tests.user_of(p_username text) returns uuid language sql as $$
  select user_id from public.profiles where username = p_username;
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
create function tests.new_kid(p_username text) returns uuid language plpgsql as $$
declare
  v_user uuid := gen_random_uuid();
  v_acct uuid;
begin
  insert into auth.users (id, email, encrypted_password)
    values (v_user, p_username || '@test.invalid', extensions.crypt('x', extensions.gen_salt('bf', 4)));
  insert into public.accounts (name, is_test) values ('Test ' || p_username, false) returning id into v_acct;
  insert into public.profiles (user_id, role, account_id, username, display_name)
    values (v_user, 'investor', v_acct, p_username, p_username);
  return v_acct;
end;
$$;
-- Five wrong PINs in a row from one device: the lock's end.
create function tests.lock(p_username text, p_client text) returns timestamptz language sql as $$
  select max((public.record_login_attempt(p_username, false, p_client) ->> 'locked_until')::timestamptz)
    from generate_series(1, 5);
$$;
-- Wrong PINs from several devices, never 5 in a row from one: n devices, 4 each.
create function tests.spread(p_username text, p_devices int, p_first int default 1) returns timestamptz language sql as $$
  select max((public.record_login_attempt(p_username, false, '198.51.100.' || d) ->> 'locked_until')::timestamptz)
    from generate_series(p_first, p_first + p_devices - 1) d, generate_series(1, 4);
$$;
create function tests.locked(p_username text, p_client text) returns boolean language sql as $$
  select (public.login_precheck(p_username, p_client) ->> 'locked_until') is not null;
$$;
create function tests.logins_row(p_username text) returns jsonb language sql as $$
  select r from jsonb_array_elements(public.parent_logins()) r where r ->> 'username' = p_username;
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-00000000000f', 'parent@test.invalid');
insert into public.profiles (user_id, role, username, display_name)
  values ('00000000-0000-0000-0000-00000000000f', 'parent', 'test_parent', 'Parent');

select tests.clock('2027-03-01 09:00');
select tests.new_kid('kid_e');   -- escalation
select tests.new_kid('kid_s');   -- a successful sign-in starts it over
select tests.new_kid('kid_w');   -- a right PIN resets the day's count
select tests.new_kid('kid_u');   -- Unlock
select tests.nobody();

-- 1. Lock lengths: 15 minutes, then 1 hour within 24 hours, never longer --------------------------------

select is(tests.lock('kid_e', '192.0.2.1'), public.app_now() + interval '15 minutes', 'the first lock lasts 15 minutes');
select tests.clock('2027-03-01 09:20');
select is(tests.lock('kid_e', '192.0.2.1'), public.app_now() + interval '1 hour',
  'a second within 24 hours lasts an hour');
select is((select message from public.alerts where kind = 'lockout' and resolved_at is null
            and details ->> 'username' = 'kid_e'),
  'kid_e''s login is locked for an hour on one device after 5 wrong PINs in a row. It''s the second lock today.',
  'Dad''s alert says it''s the second lock today');
select tests.clock('2027-03-01 10:30');
select is(tests.lock('kid_e', '192.0.2.1'), public.app_now() + interval '1 hour',
  'a third within 24 hours lasts an hour too, not 24 hours');
select tests.clock('2027-03-04 10:30');
select is(tests.lock('kid_e', '192.0.2.1'), public.app_now() + interval '15 minutes',
  'a lock 3 days later starts over at 15 minutes (it looks back 24 hours, not a week)');
select is(lower(public.login_lock_length('kid_e', '', 'username')::text), '00:15:00',
  'a first username-wide lock would last 15 minutes');

-- 2. A successful sign-in starts the escalation over ------------------------------------------------------

select tests.clock('2027-03-05 09:00');
select is(tests.lock('kid_s', '192.0.2.1'), public.app_now() + interval '15 minutes', 'kid_s: the first lock, 15 minutes');
select tests.clock('2027-03-05 09:20');
select is(public.record_login_attempt('kid_s', true, '192.0.2.2') ->> 'locked_until', null,
  'she signs in on her own phone');
select tests.clock('2027-03-05 09:30');
select is(tests.lock('kid_s', '192.0.2.1'), public.app_now() + interval '15 minutes',
  'the next lock is 15 minutes again, not an hour');

-- 3. A right PIN resets the day's count of wrong PINs --------------------------------------------------------

select tests.clock('2027-03-06 09:00');
select is(tests.spread('kid_w', 4), null, 'kid_w: 16 wrong PINs from 4 devices, not locked');
select is(public.record_login_attempt('kid_w', true, '192.0.2.2') ->> 'locked_until', null, 'then she signs in');
select is(tests.spread('kid_w', 1, 5), null,
  '4 more wrong PINs (20 in the day) don''t lock her username: her right PIN started the count over');
select tests.clock('2027-03-07 12:00');
select ok(tests.spread('kid_w', 5, 10) is not null, 'with no right PIN in between, 20 in a day still lock her username');

-- 4. Dad's Unlock ---------------------------------------------------------------------------------------------

select tests.clock('2027-03-08 09:00');
-- 60 tries: her username locks after 20 wrong PINs from 5 devices; the other 40 are refused while it's locked.
select tests.spread('kid_u', 5);
select tests.lock('kid_u', '192.0.2.1');
select tests.spread('kid_u', 8, 20);
select ok(tests.locked('kid_u', '192.0.2.1') and tests.locked('kid_u', '203.0.113.77'),
  'kid_u is locked out on her own phone and on any new device');
insert into auth.sessions (id, user_id) values ('11111111-0000-0000-0000-000000000001', tests.user_of('kid_u'));
create temp table before_unlock as
  select encrypted_password from auth.users where id = tests.user_of('kid_u');

select tests.as_parent();
select is((tests.logins_row('kid_u') ->> 'locked')::boolean, true, 'Settings → Logins shows she''s locked');
select is((tests.logins_row('kid_e') ->> 'locked')::boolean, false, '...and that a kid whose lock ran out isn''t');

select tests.as_user(tests.user_of('kid_e'));
select is(tests.err($$select public.unlock_kid_login(tests.acct('kid_u'))$$),
  'Only a parent signed in with the second step (the authenticator code) can do this.', 'a kid can''t unlock');
select tests.as_parent('aal1');
select is(tests.err($$select public.unlock_kid_login(tests.acct('kid_u'))$$),
  'Only a parent signed in with the second step (the authenticator code) can do this.',
  'a parent without the authenticator code can''t either');

select tests.as_parent();
select is(tests.err($$select public.unlock_kid_login(tests.acct('kid_u'))$$), null, 'Dad unlocks her');
select ok(not tests.locked('kid_u', '192.0.2.1') and not tests.locked('kid_u', '198.51.100.20')
          and not tests.locked('kid_u', '203.0.113.77'), 'every lock on her username is lifted');
select is((select count(*) from public.alerts where kind = 'lockout' and resolved_at is null
            and details ->> 'username' = 'kid_u'), 0::bigint, 'her lockout alert has settled');
select results_eq(
  $$select action, account_id, summary from public.parent_actions where action = 'unlock_kid_login'$$,
  $$values ('unlock_kid_login'::text, tests.acct('kid_u'), 'Unlocked kid_u''s login. Her PIN didn''t change.'::text)$$,
  'one row in the parent log');
select ok((select encrypted_password from auth.users where id = tests.user_of('kid_u'))
            = (select encrypted_password from before_unlock)
          and exists (select 1 from auth.sessions where id = '11111111-0000-0000-0000-000000000001'),
  'her PIN and her sessions are untouched');
select is((tests.logins_row('kid_u') ->> 'locked')::boolean, false, 'Settings → Logins no longer shows her locked');
select is(tests.err($$select public.unlock_kid_login(tests.acct('kid_u'))$$), 'kid_u''s login isn''t locked.',
  'unlocking a login that isn''t locked is refused in plain words');

select tests.nobody();
select is(public.record_login_attempt('kid_u', true, '192.0.2.1') ->> 'locked_until', null,
  'her same PIN signs her in on her own phone');

select * from finish();
rollback;

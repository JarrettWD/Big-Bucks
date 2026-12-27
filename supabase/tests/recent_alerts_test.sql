-- Block 2, S3: the Dashboard's recent alerts, and the safety net's record. Every alert raised in
-- the last 24 hours shows, open or resolved; older ones don't. The safety net records the screen
-- (ids taken out, never the error), at most 20 an hour per sign-in; only Dad can read it.
begin;
select plan(17);

create schema tests;
create function tests.clock(p_at text) returns void language sql as $$
  insert into public.settings (key, value, effective_date) values ('clock_override', p_at, date '2027-01-01');
$$;
create function tests.as_user(p_id uuid, p_aal text default 'aal1') returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', p_id, 'role', 'authenticated', 'aal', p_aal)::text, true);
$$;

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-00000000000f', 'parent@test.invalid'),
  ('00000000-0000-0000-0000-0000000000a1', 'kid@test.invalid');
insert into public.accounts (id, name, is_test) values ('00000000-0000-0000-0000-0000000000b1', 'Test Alerts', true);
insert into public.profiles (user_id, role, username, display_name, account_id) values
  ('00000000-0000-0000-0000-00000000000f', 'parent', 'test_parent', 'Parent', null),
  ('00000000-0000-0000-0000-0000000000a1', 'investor', 'test_alerts', 'Test Alerts',
   '00000000-0000-0000-0000-0000000000b1');

-- Alerts: one two days old (resolved), one raised and resolved within the last day, one still open.
select tests.clock('2028-05-10 09:00');
insert into public.alerts (kind, message, created_at, resolved_at) values
  ('missing_price', 'Old alert.', public.app_now() - interval '48 hours', public.app_now() - interval '47 hours'),
  ('missing_price', 'The Dow close for May 9 is missing.', public.app_now() - interval '12 hours',
   public.app_now() - interval '12 hours' + interval '28 seconds'),
  ('missing_price', 'The TSX close for May 9 is missing.', public.app_now() - interval '2 hours', null);

-- 1. Recent alerts ---------------------------------------------------------------------------
select tests.as_user('00000000-0000-0000-0000-00000000000f', 'aal2');
select is(jsonb_array_length(public.parent_recent_alerts() -> 'alerts'), 2,
  'the last 24 hours only: the two-day-old alert isn''t listed');
select is(public.parent_recent_alerts() -> 'alerts' -> 0 ->> 'message', 'The TSX close for May 9 is missing.',
  'newest first');
select is((public.parent_recent_alerts() -> 'alerts' -> 0 ->> 'open')::boolean, true, 'the open one says so');
select is((public.parent_recent_alerts() -> 'alerts' -> 1) - 'id',
  '{"kind": "missing_price", "kid": null, "is_test": false, "message": "The Dow close for May 9 is missing.",
    "raised": "May 9 at 9:00 pm", "resolved": "May 9 at 9:00 pm", "open": false}'::jsonb,
  'one raised and resolved within seconds still shows, with when it was raised and resolved');
select tests.as_user('00000000-0000-0000-0000-00000000000f', 'aal1');
select throws_ok('select public.parent_recent_alerts()', '42501', null, 'Dad without the second step can''t read it');
select tests.as_user('00000000-0000-0000-0000-0000000000a1');
select throws_ok('select public.parent_recent_alerts()', '42501', null, 'a kid can''t read it');

-- 2. The safety net's record -------------------------------------------------------------------
set local role authenticated;
select is(public.record_screen_error('/kid/graphs?g=funds'), true, 'a kid''s screen is recorded');
select is(public.record_screen_error('/parent/viewas/00000000-0000-0000-0000-0000000000b1/home'), true,
  'and a path with an id');
select is((select count(*)::int from public.screen_errors), 0, 'a kid can''t read the record');
select throws_ok($$insert into public.screen_errors (user_id, screen) values (auth.uid(), '/x')$$, '42501', null,
  'nobody writes the table directly');
reset role;
select is((select array_agg(screen order by id) from public.screen_errors),
  array['/kid/graphs', '/parent/viewas/:id/home'], 'the query is dropped and an id becomes :id');
select throws_ok('delete from public.screen_errors', null, null, 'the record is append-only');

-- At most 20 an hour per sign-in.
select tests.as_user('00000000-0000-0000-0000-0000000000a1');
set local role authenticated;
select is((select count(*)::int from generate_series(1, 25) g where public.record_screen_error('/kid/home')), 18,
  'past 20 an hour it quietly records nothing (2 already, then 18 more)');
reset role;
select tests.clock('2028-05-10 10:01');
select tests.as_user('00000000-0000-0000-0000-0000000000a1');
set local role authenticated;
select is(public.record_screen_error('/kid/home'), true, 'an hour later it records again');

-- Dad sees them, with her name, in the recent alerts.
reset role;
select tests.as_user('00000000-0000-0000-0000-00000000000f', 'aal2');
set local role authenticated;
select is(jsonb_array_length(public.parent_recent_alerts() -> 'screens'), 21, 'every time it fired');
select is(public.parent_recent_alerts() -> 'screens' -> 0,
  '{"screen": "/kid/home", "who": "Test Alerts", "is_test": true, "at": "May 10 at 10:01 am"}'::jsonb,
  'which screen, who and when');
reset role;
select ok('public.screen_errors' = any (private.prelaunch_tables()), 'the pre-launch reset clears it');

select * from finish();
rollback;

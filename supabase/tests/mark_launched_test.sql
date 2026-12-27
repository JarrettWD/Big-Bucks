-- mark_launched(): sets launched_at once, right after the pre-launch reset (Dad, 2026-12-26;
-- docs/plans/launched-at-plan.md). Only the database owner, only within 2 hours of a reset,
-- only while nothing has happened since and no girl's account exists, and only once.
-- The day here is the launch day itself: Sat Jan 9, 2027.
begin;
select plan(38);

create schema tests;
grant usage on schema tests to anon, authenticated, service_role, backup_reader;
create function tests.clock(p_at text) returns void language sql as $$
  insert into public.settings (key, value, effective_date) values ('clock_override', p_at, date '2026-01-01');
$$;
create function tests.err(p_sql text) returns text language plpgsql as $$
begin
  execute p_sql;
  return null;
exception when others then
  return sqlerrm;
end;
$$;
grant execute on function tests.err(text) to anon, authenticated, service_role, backup_reader;
-- What mark_launched() says after p_setup. Everything is rolled back, p_setup included. It also
-- fails the test if a refusal left anything written.
create function tests.after(p_setup text) returns text language plpgsql as $$
declare
  v_said text;
begin
  begin
    execute p_setup;
    v_said := tests.err('select public.mark_launched()');
    if v_said is not null and exists (select 1 from public.settings where key = 'launched_at') then
      v_said := 'IT REFUSED BUT WROTE launched_at: ' || v_said;
    end if;
    raise exception using errcode = 'TSTRB', message = coalesce(v_said, 'it launched');
  exception when sqlstate 'TSTRB' then
    return sqlerrm;
  end;
end;
$$;
create function tests.backup() returns void language sql as $$
  insert into public.job_runs (job, run_for_date, status, started_at, finished_at, details)
  values ('backup', public.app_today(), 'ok', public.app_now(), public.app_now(),
          jsonb_build_object('counts', (
            select jsonb_object_agg(t, (xpath('/row/n/text()', query_to_xml('select count(*) as n from ' || t, false, true, '')))[1]::text::bigint)
              from unnest(private.prelaunch_tables()) t)));
$$;

-- Production on launch day: one parent and the test kid. No girls yet.
select tests.clock('2027-01-09 12:00');
insert into auth.users (id, email) values ('00000000-0000-0000-0000-00000000000f', 'launch_parent@test.invalid'),
  ('00000000-0000-0000-0000-0000000001a1', 'launch_kid@test.invalid');
insert into public.profiles (user_id, role, username, display_name)
values ('00000000-0000-0000-0000-00000000000f', 'parent', 'launch_parent', 'Parent');
insert into public.accounts (id, name, is_test) values ('00000000-0000-0000-0000-0000000001a2', 'Test launch', true);
insert into public.profiles (user_id, role, account_id, username, display_name)
values ('00000000-0000-0000-0000-0000000001a1', 'investor', '00000000-0000-0000-0000-0000000001a2', 'launch_kid', 'Launch');
select is((select count(*)::int from public.accounts where not is_test), 0, 'the starting rows have no girl''s account');
select is((select count(*)::int from public.profiles where role = 'parent'), 1, '...and one parent');

-- 1. Who may run it ---------------------------------------------------------------------------------

select is((select array_agg(r order by r) from unnest(array['anon', 'authenticated', 'service_role', 'backup_reader']) r
            where has_function_privilege(r, 'public.mark_launched()', 'execute')), null,
  'no role but the owner may run it, the backup login included');
set local role anon;
select alike(tests.err('select public.mark_launched()'), 'permission denied for function mark_launched%', 'anonymous visitors: refused');
reset role;
set local role authenticated;
select alike(tests.err('select public.mark_launched()'), 'permission denied for function mark_launched%', 'the app: refused');
reset role;
set local role service_role;
select alike(tests.err('select public.mark_launched()'), 'permission denied for function mark_launched%', 'the server: refused');
reset role;
select is(tests.after($$select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000f","role":"authenticated","aal":"aal2"}', true)$$),
  'Only the database owner can mark the launch, from the Supabase SQL Editor.', 'nor anything carrying a sign-in, even as the owner');

-- 2. No reset, or an old one ------------------------------------------------------------------------

select is(tests.err('select public.mark_launched()'),
  'Run the pre-launch reset first: there hasn''t been one in the last 2 hours. Nothing was changed.', 'refused when there has never been a reset');
select tests.backup();
select alike(public.prelaunch_reset('clear the test history'), 'Test history cleared:%', '12:00 pm: the real pre-launch reset');
select is(tests.after($$select tests.clock('2027-01-09 14:00')$$), 'it launched', 'exactly 2 hours after the reset is still fine');
select is(tests.after($$select tests.clock('2027-01-09 14:01')$$),
  'Run the pre-launch reset first: there hasn''t been one in the last 2 hours. Nothing was changed.', '2 hours and 1 minute is too late');
select is(tests.after($$select tests.clock('2027-01-10 12:30')$$),
  'Run the pre-launch reset first: there hasn''t been one in the last 2 hours. Nothing was changed.', '...and so is the next day');

-- 3. A girl's account -------------------------------------------------------------------------------

select tests.clock('2027-01-09 12:10');
select is(tests.after($$insert into public.accounts (name, is_test) values ('Girl', false)$$),
  'There is already a real (not test) account. Mark the launch before making the girls'' accounts. Nothing was changed.',
  'refused once a girl''s account exists');
select is(tests.after($$insert into public.accounts (name, is_test) values ('Second test', true)$$), 'it launched',
  '...but another test account doesn''t matter');

-- 4. Anything since the reset -----------------------------------------------------------------------

create temp table activity (what text, setup text, tbl text);
insert into activity values
  ('a ledger row', $$insert into public.transactions (account_id, vehicle, type, amount_cents, posting_key)
      values ('00000000-0000-0000-0000-0000000001a2', 'savings', 'interest', 5, 'test:launch')$$, 'public.transactions'),
  ('a request', $$insert into public.requests (account_id, type, amount_cents) values ('00000000-0000-0000-0000-0000000001a2', 'deposit', 500)$$, 'public.requests'),
  ('a notice', $$select public.notify('00000000-0000-0000-0000-0000000001a2', 'agreement', 'Hi', 'Hello.', 'test:launch')$$, 'public.notifications'),
  ('a sign-in try', $$insert into public.login_attempts (username, succeeded) values ('launch_kid', true)$$, 'public.login_attempts'),
  ('a wish', $$insert into public.wishlist_items (account_id, name, price_cents, stars)
      values ('00000000-0000-0000-0000-0000000001a2', 'Kite', 2500, 4)$$, 'public.wishlist_items'),
  ('an alert', $$insert into public.alerts (kind, message) values ('test', 'Test')$$, 'public.alerts');
select is(tests.after(setup),
  'Something happened since the reset (' || tbl || ' has 1 row). Take a new backup, run the pre-launch reset again, then this. Nothing was changed.',
  'refused after ' || what) from activity;
select is((select count(*)::int from activity where tbl <> all (private.prelaunch_tables())), 0, 'those are all tables the reset clears');
select ok((select prosrc like '%private.prelaunch_tables()%' from pg_proc where oid = 'public.mark_launched()'::regprocedure),
  'it checks the reset''s own list, so a table added to the reset is covered here too');
select is(tests.after($$update public.accounts set onboarding_step = 'tour' where is_test$$),
  'Something happened since the reset (someone has started setting up an account). Take a new backup, run the pre-launch reset again, then this. Nothing was changed.',
  'refused after the test kid opens the app and starts onboarding');
select is(tests.after($$select tests.clock('2027-01-09 12:11');
    insert into public.parent_actions (done_by, action, summary) values ('00000000-0000-0000-0000-00000000000f', 'set_setting', 'Test')$$),
  'Something happened since the reset (a parent action was logged). Take a new backup, run the pre-launch reset again, then this. Nothing was changed.',
  'refused after a parent action');

-- 5. The parent log needs one parent ---------------------------------------------------------------

select is(tests.after($$insert into auth.users (id, email) values ('00000000-0000-0000-0000-0000000001a3', 'p2@test.invalid');
    insert into public.profiles (user_id, role, username, display_name) values ('00000000-0000-0000-0000-0000000001a3', 'parent', 'parent_two', 'Two')$$),
  'The parent log needs exactly one parent login to name, and there are 2. Nothing was changed.', 'refused with two parents');
select is(tests.after($$delete from public.profiles where role = 'parent'$$),
  'The parent log needs exactly one parent login to name, and there are 0. Nothing was changed.', '...and with none');

-- 6. The launch -------------------------------------------------------------------------------------

select is((select count(*)::int from public.settings where key = 'launched_at'), 0, 'after every refusal, launched_at is still not set');
create temp table log_before as select count(*) as n from public.parent_actions;
create temp table settings_before as select count(*) as n from public.settings;
create temp table other_before as select (select count(*) from public.accounts) as a, (select count(*) from public.notifications) as n,
  (select count(*) from public.transactions) as t, (select count(*) from public.outbox) as o;
select tests.clock('2027-01-09 12:40');
select is(public.mark_launched(),
  'Big Bucks has launched: 2027-01-09 12:40, Alberta time. The pre-launch reset can never run again.', '12:40 pm: the one line launches it');
select is((select array_agg(value || ' / ' || effective_date || ' / ' || changed_by) from public.settings where key = 'launched_at'),
  array['2027-01-09 12:40 / 2027-01-09 / 00000000-0000-0000-0000-00000000000f'], 'launched_at is set once, dated today, in Dad''s name');
select is((select count(*) from public.settings) - (select n from settings_before), 2::bigint, '...the only setting written (the other is this test''s clock)');
select is((select count(*) from public.parent_actions) - (select n from log_before), 1::bigint, 'one row in the parent log');
select is((select action || ' / ' || done_by || ' / ' || summary from public.parent_actions order by id desc limit 1),
  'set_setting / 00000000-0000-0000-0000-00000000000f / Launch time set to 2027-01-09 12:40.', '...saying who and what');
select is((select target_id from public.parent_actions order by id desc limit 1),
  (select id from public.settings where key = 'launched_at'), '...and pointing at the setting');
select is((select array[a, n, t, o] from other_before),
  array[(select count(*) from public.accounts), (select count(*) from public.notifications),
        (select count(*) from public.transactions), (select count(*) from public.outbox)], 'nothing else changed: no money, no notices');

-- 7. Never twice ------------------------------------------------------------------------------------

select is(tests.err('select public.mark_launched()'),
  'Big Bucks has already launched (2027-01-09 12:40); the launch time can''t change. Nothing was changed.', 'a second run is refused');
select is((select count(*)::int from public.settings where key = 'launched_at'), 1, '...and there is still one launched_at');
select tests.backup();
select alike(tests.err('select public.prelaunch_reset(''clear the test history'')'),
  'Big Bucks has launched (launched_at is set), so the pre-launch reset can never run again.%', 'the pre-launch reset is off for good');
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-00000000000f","role":"authenticated","aal":"aal2"}', true);
select is(tests.err($$select public.set_setting('launched_at', '2027-02-01 09:00')$$),
  'Big Bucks has already launched; the launch time can''t change.', '...and the app can''t change it either');

select * from finish();
rollback;

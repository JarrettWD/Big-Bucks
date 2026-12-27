-- Block 2, M1 (Dad, 2026-11-28 and 11-30): the catch-up does one day per database call, and the
-- nightly reports its slowest call; past 4 seconds (half the 8-second limit) the database raises a
-- "nightly_slow" alert, once a night, which the morning health check reports. Known answers,
-- written first; dated 2028, past the demo.
begin;
select plan(16);

create schema tests;
create function tests.clock(p_at text) returns void language sql as $$
  insert into public.settings (key, value, effective_date) values ('clock_override', p_at, date '2026-01-01');
$$;

-- 1. One day per call: a 4-day gap takes 4 calls, in order, "more" until the last ------------------------
select tests.clock('2028-04-05 21:30');
insert into public.job_runs (job, run_for_date, status, started_at, finished_at)
select j, date '2028-03-31', 'ok', public.app_now(), public.app_now()
  from unnest(enum_range(null::public.job_name)) j;
create temp table calls (n serial, r jsonb);
insert into calls (r) select public.reconcile_through('2028-04-04', 1);
insert into calls (r) select public.reconcile_through('2028-04-04', 1);
insert into calls (r) select public.reconcile_through('2028-04-04', 1);
insert into calls (r) select public.reconcile_through('2028-04-04', 1);
insert into calls (r) select public.reconcile_through('2028-04-04', 1);
select is((select array_agg(r -> 'reconciled' ->> 0 order by n) from calls where n <= 4),
  array['2028-04-01', '2028-04-02', '2028-04-03', '2028-04-04'], 'reconcile: one day a call, in order');
select is((select array_agg((r ->> 'more')::boolean order by n) from calls where n <= 4),
  array[true, true, true, false], '"more" until the last day');
select is((select r -> 'reconciled' from calls where n = 5), '[]'::jsonb, 'then nothing left to check');
select is((select count(*)::int from public.job_runs where job = 'reconcile' and run_for_date between '2028-04-01' and '2028-04-04'),
  4, 'each day checked once');

-- 2. The slowest call is reported; past 4 seconds, an alert, once a night ------------------------------
select is(public.report_nightly_timing('2028-04-04', 1700, 6, 4000), '{"slow": false, "slowest_ms": 1700}'::jsonb,
  '1.7 s: fine, nothing raised');
select is((select count(*)::int from public.alerts where kind::text = 'nightly_slow'), 0, 'no alert');
select is(public.report_nightly_timing('2028-04-04', 4000, 6, 4000), '{"slow": false, "slowest_ms": 4000}'::jsonb,
  'exactly 4 s is still fine ("more than 4 seconds")');
select is(public.report_nightly_timing('2028-04-04', 4350, 6, 4000), '{"slow": true, "slowest_ms": 4350}'::jsonb,
  '4.35 s: slow');
select is((select message from public.alerts where kind::text = 'nightly_slow'),
  'Last night''s slowest database call took 4.4 seconds, more than half of the 8-second limit. Nothing failed, '
  || 'but the evening checks are slowing as history grows: plan the faster reconcile (PROGRESS, after launch).',
  'the alert says how slow, and what to do');
select is((select is_quiet from public.alerts where kind::text = 'nightly_slow'), false,
  'not quiet: it shows on the Dashboard and in the morning health check');
select is((select details from public.alerts where kind::text = 'nightly_slow'),
  '{"date": "2028-04-04", "calls": 6, "slowest_ms": 4350, "limit_ms": 4000}'::jsonb, 'with its figures');
select ok((public.health_check() -> 'problems') @> '[{"kind": "alert", "alert_kind": "nightly_slow"}]',
  'the morning health check reports it');
select is(public.report_nightly_timing('2028-04-04', 5200, 7, 4000) ->> 'slow', 'true', 'a second slow run that night');
select is((select count(*)::int from public.alerts where kind::text = 'nightly_slow'), 1, '... raises no second alert');

-- 3. Only the nightly (service_role) reports, and the limit can't be raised past the database's own --------
select throws_ok($$select public.report_nightly_timing('2028-04-05', 9000, 1, 9000)$$, null,
  'The warning limit is between 1 and 8 seconds.', 'the warning can''t be set past the 8-second limit');
select is((select array_agg(r.rolname::text order by r.rolname)
             from pg_roles r
            where has_function_privilege(r.oid, 'public.report_nightly_timing(date, integer, integer, integer)', 'EXECUTE')
              and r.rolname in ('anon', 'authenticated', 'service_role')),
  array['service_role'], 'only the nightly (service_role) can report');

select * from finish();
rollback;

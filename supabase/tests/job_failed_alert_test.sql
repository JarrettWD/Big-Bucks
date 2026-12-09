-- R3 (review fixes, docs/plans/review-fixes-plan.md): an alert the same evening when a nightly job fails.
--
-- Today run_daily catches a failed job and writes 'failed' and the error into job_runs, and nothing more:
-- the job_failed alert kind exists, but nothing raises one (Fable's review, 3.2). Dad hears only from the
-- next morning's health check, without the reason. Decided (Moose, 2026-12-08): the alert on the
-- Dashboard that evening, plus the morning email (the health check lists every open alert's words), is
-- enough; no new path out of the database.
--   * a failed job raises one open job_failed alert per job and day, naming the job, the day and the
--     error in plain words;
--   * the next half-hourly call failing the same way doesn't raise another;
--   * when the job later succeeds for that day, the alert settles itself;
--   * a failure inside a preview raises nothing;
--   * the reconcile run gets the same treatment: a crash is caught, alerted, and that day is retried.
--
-- The failures are planted: inside this test (which rolls back) the real mature_gics and
-- reconcile_account are renamed and wrapped by ones that fail on the days tests.fail lists.
begin;
select plan(19);

create schema tests;
grant usage on schema tests to authenticated, service_role;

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

-- The planted failures.
create table tests.fail (job text, day date);
grant select on tests.fail to service_role;
alter function public.mature_gics(date) rename to mature_gics_real;
create function public.mature_gics(p_date date) returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  if exists (select 1 from tests.fail f where f.job = 'gic_maturity' and f.day = p_date) then
    raise exception 'Planted failure: the GIC table is unreadable.';
  end if;
  return public.mature_gics_real(p_date);
end;
$$;
alter function public.reconcile_account(uuid, date, date, date) rename to reconcile_account_real;
create function public.reconcile_account(p_account uuid, p_date date, p_jobs_done date, p_interest_done date)
returns jsonb language plpgsql set search_path = '' as $$
begin
  if exists (select 1 from tests.fail f where f.job = 'reconcile' and f.day = p_date) then
    raise exception 'Planted failure: the ledger can''t be read.';
  end if;
  return public.reconcile_account_real(p_account, p_date, p_jobs_done, p_interest_done);
end;
$$;

create function tests.failed_alerts() returns setof public.alerts language sql as $$
  select * from public.alerts where kind = 'job_failed' order by id;
$$;

-- One account, opened Mar 1, 2028.
select tests.clock('2028-03-01 08:00');
insert into public.accounts (name, is_test) values ('Test kid_f', false);

-- 1. A failed job raises one alert, with the job, the day and the reason -------------------------------

insert into tests.fail values ('gic_maturity', date '2028-03-02');
select tests.clock('2028-03-02 21:30');
select public.run_daily(date '2028-03-02');

select is((select status::text from public.job_runs where job = 'gic_maturity' and run_for_date = date '2028-03-02'),
          'failed', 'the planted failure is recorded as today: gic_maturity failed for Mar 2');
select is((select count(*) from tests.failed_alerts()), 1::bigint, 'one job_failed alert goes up');
select ok((select message from tests.failed_alerts()) like '%GIC%'
          and (select message from tests.failed_alerts()) like '%Mar 2%'
          and (select message from tests.failed_alerts()) like '%Planted failure: the GIC table is unreadable.%',
          'its words name the job (GICs), the day (Mar 2) and the error');
select is((select details ->> 'job' from tests.failed_alerts()), 'gic_maturity', 'its details carry the job');
select is((select details ->> 'run_for_date' from tests.failed_alerts()), '2028-03-02', '...and the day');
select is((select resolved_at from tests.failed_alerts()), null, 'it is open');
select is((select is_quiet from tests.failed_alerts()), false, 'it is not quiet (it''s about everyone''s money)');

-- 2. The next call failing the same way doesn't raise another -------------------------------------------

select tests.clock('2028-03-02 22:00');
select public.run_daily(date '2028-03-02');
select is((select count(*) from public.job_runs where job = 'gic_maturity' and status = 'failed'), 2::bigint,
          'the half-hourly retry failed again');
select is((select count(*) from tests.failed_alerts()), 1::bigint, '...and there is still one alert, not one per call');

-- 3. When the job succeeds for that day, the alert settles itself -----------------------------------------

delete from tests.fail;
select tests.clock('2028-03-02 22:30');
select public.run_daily(date '2028-03-02');
select is((select status::text from public.job_runs where job = 'gic_maturity' and run_for_date = date '2028-03-02'
            order by id desc limit 1), 'ok', 'the job succeeds for Mar 2');
select isnt((select resolved_at from tests.failed_alerts()), null, '...and its alert settles itself');

-- 4. A failure inside a preview raises nothing -------------------------------------------------------------

insert into tests.fail values ('gic_maturity', date '2028-03-03');
select tests.clock('2028-03-03 21:30');
select set_config('bigbucks.preview', 'on', true);
select public.run_daily(date '2028-03-03');
select set_config('bigbucks.preview', '', true);
select is((select count(*) from tests.failed_alerts()), 1::bigint, 'a failure inside a preview raises no alert');
select public.run_daily(date '2028-03-03');
select is((select count(*) from tests.failed_alerts() where resolved_at is null), 1::bigint,
          'the same failure outside a preview does');
delete from tests.fail;
select public.run_daily(date '2028-03-03');

-- 5. The reconcile run: a crash is caught, alerted, and the day is retried -----------------------------------

select is((select count(*) from public.job_runs where job = 'reconcile'), 0::bigint, 'nothing reconciled yet');
-- The first ever reconcile run checks the day it's asked for (Mar 2).
insert into tests.fail values ('reconcile', date '2028-03-02');
select is(tests.err($$select public.reconcile_through(date '2028-03-02', 5)$$), null,
          'a reconcile that crashes doesn''t stop the nightly run with an error');
select is((select count(*) from tests.failed_alerts() where resolved_at is null and details ->> 'job' = 'reconcile'
              and details ->> 'run_for_date' = '2028-03-02'
              and message like '%Mar 2%' and message like '%Planted failure: the ledger can''t be read.%'),
          1::bigint, 'it raises one job_failed alert for reconcile on Mar 2, with the reason');
select is((select count(*) from public.job_runs where job = 'reconcile'), 0::bigint,
          'no reconcile row is written for Mar 2, so the next call checks that day again');
delete from tests.fail;
select public.reconcile_through(date '2028-03-02', 5);
select is((select array_agg(run_for_date::text order by run_for_date) from public.job_runs where job = 'reconcile'),
          array['2028-03-02'], 'once it works, Mar 2 is checked');
select is((select count(*) from tests.failed_alerts() where resolved_at is null), 0::bigint,
          '...and the reconcile alert has settled itself');

select * from finish();
rollback;

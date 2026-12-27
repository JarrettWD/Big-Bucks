-- R3 (review fixes, docs/plans/review-fixes-plan.md): an alert the same evening when a nightly job fails.
-- Today run_daily records a failed job in job_runs and nothing more (Fable's review, 3.2). Now a failed job
-- raises one open job_failed alert per job and day, in plain words with the reason, and settles it once the
-- job succeeds for that day. The Dashboard shows it that evening; the morning health check already lists
-- every open alert's words, so the email carries the reason too (Moose, Dec 8: no new path out).
-- A crash in the reconcile run gets the same treatment, and that day is checked again on the next call.
-- Previews raise nothing (they roll back anyway; the check makes it plain).

-- 1. What each nightly job holds up when it fails, in Dad's words ---------------------------------------

create function public.job_failed_words(p_job text, p_day date, p_error text)
returns text
language sql
immutable
set search_path = ''
as $$
  select 'The nightly ' || case p_job
           when 'expire'       then 'job that closes requests that ran out of time'
           when 'splits'       then 'fund split job'
           when 'settle'       then 'trade settling job'
           when 'dividends'    then 'dividend job'
           when 'notes'        then 'big-market-day notes job'
           when 'gic_maturity' then 'GIC maturity job'
           when 'auto_move'    then 'job that moves unclaimed GICs'
           when 'monthly'      then 'monthly interest job'
           when 'rate_notices' then 'rate notices job'
           when 'interest'     then 'savings interest job'
           when 'reconcile'    then 'safety check (reconcile)'
           else p_job || ' job' end
      || ' failed for ' || public.fmt_date(p_day) || ': ' || coalesce(nullif(btrim(p_error), ''), 'no reason given.')
      || case when right(btrim(coalesce(p_error, '')), 1) in ('.', '!', '?') then ' ' else '. ' end
      || case p_job
           when 'notes'     then 'Only that day''s big-market-day notes are missing; nothing else waits.'
           when 'reconcile' then 'Nothing is posted by the check, so no money waits, but that day isn''t checked until it''s fixed.'
           when 'splits'    then 'Fund trades and dividends wait until it''s fixed.'
           when 'settle'    then 'Trades for that day, and fund work after it, wait until it''s fixed.'
           when 'dividends' then 'Dividends, and fund work after them, wait until it''s fixed.'
           else 'Later days'' interest and nightly work wait until it''s fixed.' end
      || ' It tries again on every nightly run; ask Buck if it keeps failing.';
$$;

-- 2. Raise one alert per job and day; settle it when the job succeeds -----------------------------------

create function public.raise_job_failed(p_job text, p_day date, p_error text, p_sqlstate text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if public.in_preview() then
    return;
  end if;
  if not exists (select 1 from public.alerts al
                  where al.kind = 'job_failed' and al.resolved_at is null
                    and al.details ->> 'job' = p_job and al.details ->> 'run_for_date' = p_day::text) then
    insert into public.alerts (kind, message, details)
    values ('job_failed', public.job_failed_words(p_job, p_day, p_error),
            jsonb_build_object('job', p_job, 'run_for_date', p_day, 'error', p_error, 'sqlstate', p_sqlstate));
  end if;
end;
$$;

create function public.settle_job_failed(p_job text, p_day date)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.alerts al set resolved_at = public.app_now()
   where al.kind = 'job_failed' and al.resolved_at is null
     and al.details ->> 'job' = p_job and al.details ->> 'run_for_date' = p_day::text;
$$;

-- 3. The nightly run: from 20261018020000_audit_jobs.sql, raising and settling the alert ----------------

create or replace function public.run_daily(p_through date)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  -- job name, function, chain, blocks its chain's later work when not ok
  v_jobs constant text[][] := array[
    ['expire',       'expire_requests',                'core', 'true'],
    ['splits',       'apply_split',                    'fund', 'true'],
    ['settle',       'settle_trades',                  'fund', 'true'],
    ['dividends',    'pay_quarterly_dividends',        'fund', 'true'],
    ['notes',        'write_market_move_notes',        'fund', 'false'],
    ['gic_maturity', 'mature_gics',                    'core', 'true'],
    ['auto_move',    'auto_move_unclaimed_maturities', 'core', 'true'],
    ['monthly',      'post_monthly_interest',          'core', 'true'],
    ['rate_notices', 'send_rate_notices',              'core', 'true'],
    ['interest',     'accrue_savings_interest',        'core', 'true']];
  v_names public.job_name[];
  v_today date := public.app_today();
  v_start date;
  v_day date;
  v_i integer;
  v_job public.job_name;
  v_result jsonb;
  v_status public.job_status;
  v_fund_blocked boolean := false;  -- an earlier day's fund work is still waiting: later days' wait too
  v_core_blocked boolean;           -- today's core work isn't all done: interest waits
  v_core_problem boolean := false;  -- a core job failed or waited (not just "the day isn't over")
  v_problems jsonb := '[]'::jsonb;
  v_overall text := 'ok';
  v_last_done date;
  v_core_done date;
begin
  if p_through > v_today then
    raise exception 'Can''t run the jobs for % because it hasn''t happened yet (it''s in the future).', p_through;
  end if;

  select array_agg(v_jobs[i][1]::public.job_name) into v_names from generate_subscripts(v_jobs, 1) i;

  -- Start at the earliest date with an unfinished job, else the day after the last
  -- finished one, else (first ever run) the day the first account was opened.
  select least(
           (select min(jr.run_for_date) from public.job_runs jr
             where jr.job = any (v_names) and jr.status <> 'ok'
               and not exists (select 1 from public.job_runs ok
                                where ok.job = jr.job and ok.run_for_date = jr.run_for_date and ok.status = 'ok')),
           (select max(jr.run_for_date) + 1 from public.job_runs jr where jr.job = any (v_names) and jr.status = 'ok'))
    into v_start;
  v_start := coalesce(v_start,
                      (select min(public.edmonton_local(a.created_at)::date) from public.accounts a),
                      p_through);

  v_day := v_start;
  while v_day <= p_through loop
    v_core_blocked := false;
    for v_i in 1 .. array_length(v_jobs, 1) loop
      v_job := v_jobs[v_i][1]::public.job_name;
      continue when exists (select 1 from public.job_runs jr
                             where jr.job = v_job and jr.run_for_date = v_day and jr.status = 'ok');
      -- Fund work goes in order, day by day: nothing for a later day while an earlier one waits.
      continue when v_jobs[v_i][3] = 'fund' and v_fund_blocked;

      if v_job = 'interest' and v_core_blocked then
        v_status := 'retrying';
        v_result := jsonb_build_object('status', 'waiting', 'reason', 'waiting for the other jobs for this day');
      else
        begin
          execute format('select public.%I($1)', v_jobs[v_i][2]) into v_result using v_day;
          v_status := case when v_result ->> 'status' = 'ok' then 'ok' else 'retrying' end;
        exception when others then
          v_status := 'failed';
          v_result := jsonb_build_object('status', 'failed', 'error', sqlerrm, 'sqlstate', sqlstate);
        end;
      end if;

      insert into public.job_runs (job, run_for_date, status, details, finished_at)
      values (v_job, v_day, v_status, v_result, public.app_now());

      -- R3: Dad hears that evening. A failure raises one alert per job and day; success settles it.
      if v_status = 'failed' then
        perform public.raise_job_failed(v_job::text, v_day, v_result ->> 'error', v_result ->> 'sqlstate');
      elsif v_status = 'ok' then
        perform public.settle_job_failed(v_job::text, v_day);
      end if;

      if v_status <> 'ok' and v_jobs[v_i][4] = 'true' then
        if v_jobs[v_i][3] = 'fund' then
          v_fund_blocked := true;
        else
          v_core_blocked := true;
        end if;
        -- Tonight's accrual waiting for the day to end is normal, not a problem.
        if not (v_job = 'interest' and v_day >= v_today and v_result ->> 'reason' = 'the day isn''t over yet') then
          v_problems := v_problems || jsonb_build_object('date', v_day, 'job', v_job, 'status', v_status, 'details', v_result);
          v_overall := case when v_status = 'failed' or v_overall = 'failed' then 'failed' else 'waiting' end;
          if v_jobs[v_i][3] = 'core' then
            v_core_problem := true;
          end if;
        end if;
      end if;
    end loop;

    -- A core job that can't finish holds up every later day.
    exit when v_core_problem;
    v_core_done := v_day;
    if not v_fund_blocked then
      v_last_done := v_day;
    end if;
    v_day := v_day + 1;
  end loop;

  return jsonb_build_object('status', v_overall, 'from', v_start, 'through', p_through,
                            'completed_through', v_last_done, 'core_completed_through', v_core_done,
                            'problems', v_problems);
end;
$$;

-- 4. The reconcile run: a crash is caught and alerted ----------------------------------------------------

create function public.reconcile_caught(p_date date)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_r jsonb;
begin
  begin
    v_r := public.reconcile(p_date);
  exception when others then
    perform public.raise_job_failed('reconcile', p_date, sqlerrm, sqlstate);
    return jsonb_build_object('status', 'crashed', 'date', p_date, 'error', sqlerrm, 'sqlstate', sqlstate);
  end;
  perform public.settle_job_failed('reconcile', p_date);
  return v_r;
end;
$$;

-- From 20261113000000_price_confirm.sql (the nightly Edge Function's call), stopping at a crash.
create or replace function public.reconcile_through(p_through date, p_max_days integer)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_from date;
  v_to date;
  v_day date;
  v_r jsonb;
  v_days jsonb := '[]'::jsonb;
  v_problems integer := 0;
  v_held boolean := false;
begin
  if p_max_days is null or p_max_days < 1 then
    raise exception 'A bounded check needs at least 1 day.';
  end if;
  select max(jr.run_for_date) + 1 into v_from from public.job_runs jr where jr.job = 'reconcile';
  v_from := coalesce(v_from, p_through);
  v_to := least(p_through, v_from + p_max_days - 1);
  if v_to = public.app_today() and public.app_now() < public.confirm_time('nyse', v_to)
     and not (public.nightly_status(v_to) ->> 'jobs_waiting' = '[]'
              and public.nightly_status(v_to) ->> 'closes_missing' = '[]') then
    v_to := v_to - 1;
    v_held := true;
  end if;
  v_day := v_from;
  while v_day <= v_to loop
    v_r := public.reconcile_caught(v_day);
    -- R3: a crash is alerted and leaves no row, so the next call checks this day again.
    if v_r ->> 'status' = 'crashed' then
      return jsonb_build_object('reconciled', v_days, 'days_with_problems', v_problems,
                                'held_for_tonight', v_held, 'more', false,
                                'failed', jsonb_build_object('date', v_day, 'error', v_r ->> 'error'));
    end if;
    v_days := v_days || to_jsonb(v_day);
    if v_r ->> 'status' <> 'ok' then
      v_problems := v_problems + 1;
    end if;
    v_day := v_day + 1;
  end loop;
  return jsonb_build_object('reconciled', v_days, 'days_with_problems', v_problems,
                            'held_for_tonight', v_held, 'more', v_to < p_through and not v_held);
end;
$$;

-- The one-day version (from 20261021000000_stage4_nightly.sql), stopping at a crash the same way.
create or replace function public.reconcile_through(p_through date)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_from date;
  v_day date;
  v_r jsonb;
  v_days jsonb := '[]'::jsonb;
  v_problems integer := 0;
begin
  select max(jr.run_for_date) + 1 into v_from from public.job_runs jr where jr.job = 'reconcile';
  v_day := coalesce(v_from, p_through);
  while v_day <= p_through loop
    v_r := public.reconcile_caught(v_day);
    if v_r ->> 'status' = 'crashed' then
      return jsonb_build_object('reconciled', v_days, 'days_with_problems', v_problems,
                                'failed', jsonb_build_object('date', v_day, 'error', v_r ->> 'error'));
    end if;
    v_days := v_days || to_jsonb(v_day);
    if v_r ->> 'status' <> 'ok' then
      v_problems := v_problems + 1;
    end if;
    v_day := v_day + 1;
  end loop;
  return jsonb_build_object('reconciled', v_days, 'days_with_problems', v_problems);
end;
$$;

-- 5. Grants: the helpers run only inside the nightly functions; the rest keep theirs ---------------------

revoke all on function public.job_failed_words(text, date, text) from public, anon, authenticated, service_role;
revoke all on function public.raise_job_failed(text, date, text, text) from public, anon, authenticated, service_role;
revoke all on function public.settle_job_failed(text, date) from public, anon, authenticated, service_role;
revoke all on function public.reconcile_caught(date) from public, anon, authenticated, service_role;
revoke all on function public.run_daily(date) from public, anon, authenticated, service_role;
grant execute on function public.run_daily(date) to service_role;
revoke all on function public.reconcile_through(date, integer) from public, anon, authenticated, service_role;
grant execute on function public.reconcile_through(date, integer) to service_role;
revoke all on function public.reconcile_through(date) from public, anon, authenticated, service_role;
grant execute on function public.reconcile_through(date) to service_role;

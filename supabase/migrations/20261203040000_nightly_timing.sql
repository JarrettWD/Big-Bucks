-- Block 2, M1: the catch-up does one day per database call, and its slowest call is watched
-- (Dad, 2026-11-28: a must-have before launch; 2026-11-30: the 4-second warning).
--
-- Why: every nightly database call runs under the 8-second statement limit of `authenticator`, the
-- role Supabase's API logs in as (service_role sets none of its own, so the switch to it changes
-- nothing). One day's reconcile checks each account's whole history, so its time grows: 5 days in
-- one call reached about 8.5 s on the local demo and was cancelled, and the next call tried the
-- same 5 days again. The Edge Function now asks for ONE day per call (run_daily(through, 1) and
-- reconcile_through(through, 1), which already take it); no SQL money function changes.
--
-- This migration adds only the watch: the nightly reports its slowest call, and past the warning
-- limit (4 seconds, half the database's) report_nightly_timing raises a "nightly_slow" alert, once
-- a night. It shows on the Dashboard and in the morning health check (which reports every open,
-- non-quiet alert). It never changes the night's work. Known answers:
-- supabase/tests/nightly_timing_test.sql.

alter type public.alert_kind add value if not exists 'nightly_slow';

create function public.report_nightly_timing(p_date date, p_slowest_ms integer, p_calls integer,
                                             p_limit_ms integer)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_slow boolean;
begin
  if p_limit_ms is null or p_limit_ms < 1000 or p_limit_ms > 8000 then
    raise exception 'The warning limit is between 1 and 8 seconds.';
  end if;
  v_slow := coalesce(p_slowest_ms, 0) > p_limit_ms;
  if v_slow and not exists (select 1 from public.alerts al
                             where al.kind::text = 'nightly_slow' and al.details ->> 'date' = p_date::text) then
    insert into public.alerts (kind, is_quiet, message, details)
    values ('nightly_slow'::public.alert_kind, false,
            'Last night''s slowest database call took ' || to_char(round(p_slowest_ms / 1000.0, 1), 'FM990.0')
              || ' seconds, more than half of the 8-second limit. Nothing failed, but the evening checks are '
              || 'slowing as history grows: plan the faster reconcile (PROGRESS, after launch).',
            jsonb_build_object('date', p_date, 'calls', p_calls, 'slowest_ms', p_slowest_ms, 'limit_ms', p_limit_ms));
  end if;
  return jsonb_build_object('slow', v_slow, 'slowest_ms', p_slowest_ms);
end;
$$;
comment on function public.report_nightly_timing(date, integer, integer, integer) is
  'Block 2, M1: the nightly''s slowest database call that night; past the warning limit (4 s, half of the 8-second statement limit) a nightly_slow alert, once a night. service_role only.';
revoke all on function public.report_nightly_timing(date, integer, integer, integer)
  from public, anon, authenticated, service_role;
grant execute on function public.report_nightly_timing(date, integer, integer, integer) to service_role;

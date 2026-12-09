-- R4 (review fixes, docs/plans/review-fixes-plan.md): a parent "Unlock", and shorter locks (S1).
-- Decided (Moose, 2026-12-08), for siblings sharing devices:
--   * a lock lasts 15 minutes, then 1 hour for another of the same kind within 24 hours; never longer
--     (before: an hour, then 24 hours, looking back a week);
--   * the escalation starts over after she signs in successfully;
--   * a right PIN also starts over the day's count of wrong PINs (the 20 that lock her username);
--   * Dad's alert says when it's the second lock today;
--   * unlock_kid_login: Dad (with the authenticator code, logged) lifts every lock on her username,
--     without touching her PIN or her sessions, and her lockout alert settles. Settings → Logins shows
--     "Unlock" while she's locked.
-- Kept: a right PIN during a lock is refused; 5 wrong in a row lock one device; every failure looks the
-- same and takes 1.5 s (kid-login, unchanged, so no redeploy is needed for this).

-- 1. Lock lengths: from 20261020000000_audit3.sql -------------------------------------------------------

create or replace function public.login_lock_length(p_username text, p_client text, p_scope text)
returns interval
language sql
stable
set search_path = ''
as $$
  select case count(*) when 0 then interval '15 minutes' else interval '1 hour' end
    from public.login_attempts la
   where la.username = p_username and la.lock_scope = p_scope
     and (p_scope = 'username' or la.client = p_client)
     and la.attempted_at > public.app_now() - interval '24 hours'
     -- Only locks after her last right PIN (attempt order, not time: two can share a moment).
     and la.id > coalesce((select max(ok.id) from public.login_attempts ok
                            where ok.username = p_username and ok.succeeded), 0);
$$;

-- 2. Recording a try: from 20261020000000_audit3.sql, with the day's count starting over at a right PIN,
--    and "the second lock today" in Dad's alert.

CREATE OR REPLACE FUNCTION public.record_login_attempt(p_username text, p_succeeded boolean, p_client text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_username text := public.login_username(p_username);
  v_client text := public.login_client(p_client);
  v_now timestamptz := public.app_now();
  v_locked timestamptz;
  v_kid record;
  v_after bigint;
  v_since timestamptz;
  v_fails int;
  v_all_fails int;
  v_scope text;
  v_length interval;
  v_until timestamptz;
  v_known boolean;
  v_again text := '';
  v_ok_id bigint;
begin
  if v_username = '' then
    raise exception 'A username is needed.';
  end if;
  -- One at a time per username, so two quick tries can't both slip under the limit.
  perform pg_advisory_xact_lock(hashtext('login:' || v_username));

  -- Old attempts aren't needed: the counts look back at most 24 hours.
  delete from public.login_attempts la where la.attempted_at < v_now - interval '30 days';

  v_locked := public.login_locked_until(v_username, v_client);
  if v_locked > v_now then
    return jsonb_build_object('locked_until', v_locked, 'tries_left', 0);
  end if;

  select p.user_id, p.account_id, p.display_name, a.is_test into v_kid
    from public.profiles p join public.accounts a on a.id = p.account_id
   where p.username = v_username and p.role = 'investor';
  v_known := v_kid.account_id is not null;

  if p_succeeded then
    insert into public.login_attempts (username, user_id, succeeded, client)
    values (v_username, v_kid.user_id, true, v_client);
    return jsonb_build_object('locked_until', null, 'tries_left', 5);
  end if;

  -- This device's wrong PINs in a row: since its last right PIN or lock, or the last lock for everyone.
  select coalesce(max(la.id), 0) into v_after
    from public.login_attempts la
   where la.username = v_username
     and (la.lock_scope = 'username' or (la.client = v_client and (la.succeeded or la.lock_scope = 'device')));
  select count(*) + 1 into v_fails
    from public.login_attempts la
   where la.username = v_username and la.client = v_client and la.id > v_after and not la.succeeded;

  -- Every wrong PIN for this username in the last 24 hours, since the last lock for everyone
  -- and since her last right PIN (R4: a right PIN starts the day's count over; attempt order).
  select greatest(v_now - interval '24 hours',
                  coalesce(max(la.attempted_at) filter (where la.lock_scope = 'username'), '-infinity')),
         coalesce(max(la.id) filter (where la.succeeded), 0)
    into v_since, v_ok_id
    from public.login_attempts la where la.username = v_username;
  select count(*) + 1 into v_all_fails
    from public.login_attempts la
   where la.username = v_username and not la.succeeded and la.attempted_at > v_since and la.id > v_ok_id;

  if v_all_fails >= 20 then
    v_scope := 'username';
  elsif v_fails >= 5 then
    v_scope := 'device';
  end if;
  if v_scope is not null then
    v_length := public.login_lock_length(v_username, v_client, v_scope);
    v_until := v_now + v_length;
    if v_length > interval '15 minutes' then
      v_again := ' It''s the second lock today.';
    end if;
  end if;
  insert into public.login_attempts (username, user_id, succeeded, locked_until, lock_scope, client)
    values (v_username, v_kid.user_id, false, v_until, v_scope, v_client);

  -- One open alert per username; usernames that aren't a kid's share one quiet alert.
  -- A new lock while it's open updates it, so it always says how long the latest lasts.
  if v_scope is not null and v_known then
    update public.alerts al
       set message = case when v_scope = 'username'
                        then format('%s''s login is locked for %s: 20 wrong PINs in a day, from more than one device.',
                                    v_kid.display_name, public.lock_length_words(v_length)) || v_again
                        else format('%s''s login is locked for %s on one device after 5 wrong PINs in a row.',
                                    v_kid.display_name, public.lock_length_words(v_length)) || v_again end,
           details = al.details || jsonb_build_object('locked_until', v_until, 'scope', v_scope)
     where al.kind = 'lockout' and al.resolved_at is null and al.details ->> 'username' = v_username;
  end if;
  if v_scope is not null and not exists (
       select 1 from public.alerts al
        where al.kind = 'lockout' and al.resolved_at is null
          and case when v_known then al.details ->> 'username' = v_username
                   else al.details ->> 'not_a_kid' = 'true' end) then
    insert into public.alerts (kind, account_id, is_quiet, message, details)
    values ('lockout', v_kid.account_id, not v_known or v_kid.is_test,
            case when not v_known
              then 'Someone typed wrong PINs for a username that isn''t a kid''s login (' || v_username
                   || '). Nothing to do: there''s no account behind it.'
              when v_scope = 'username'
              then format('%s''s login is locked for %s: 20 wrong PINs in a day, from more than one device.',
                          v_kid.display_name, public.lock_length_words(v_length)) || v_again
              else format('%s''s login is locked for %s on one device after 5 wrong PINs in a row.',
                          v_kid.display_name, public.lock_length_words(v_length)) || v_again
            end,
            jsonb_build_object('username', v_username, 'locked_until', v_until, 'scope', v_scope,
                               'not_a_kid', not v_known));
  end if;

  return jsonb_build_object('locked_until', v_until, 'tries_left', greatest(5 - v_fails, 0));
end;
$function$;

-- 3. Settings → Logins: from 20261020000000_audit3.sql, with whether she's locked -----------------------

CREATE OR REPLACE FUNCTION public.parent_logins()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  perform public.require_parent();
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'account_id', a.id, 'name', a.name, 'is_test', a.is_test, 'username', p.username,
             'reset_pending', r.account_id is not null and r.expires_at > public.app_now(),
             'reset_expires', case when r.expires_at > public.app_now() then public.fmt_date(public.edmonton_local(r.expires_at)::date) end,
             -- A code that ran out: her old PIN no longer works, so she needs another reset.
             'reset_expired', r.account_id is not null and r.expires_at <= public.app_now(),
             -- R4: a lock in force on any device, so Dad can Unlock her.
             'locked', exists (select 1 from public.login_attempts la
                                where la.username = p.username and la.locked_until > public.app_now()))
           order by a.is_test, a.name)
      from public.accounts a
      join public.profiles p on p.account_id = a.id and p.role = 'investor'
      left join private.kid_pin_resets r on r.account_id = a.id), '[]'::jsonb);
end;
$function$;

-- 4. Dad's Unlock -------------------------------------------------------------------------------------------

-- The parent log's actions: from 20261209000100_stuck_trades.sql, plus unlocking a kid's login.
alter table public.parent_actions drop constraint parent_actions_action_check;
alter table public.parent_actions add constraint parent_actions_action_check
  check (action in ('approve_request', 'decline_request', 'answer_question', 'acknowledge_alert',
                    'add_rate', 'set_setting', 'edit_note', 'edit_glossary', 'cancel_change',
                    'correct_savings', 'countersign_agreement', 'correct_fund_price', 'record_market_closure',
                    'reset_kid_pin', 'record_early_close', 'download_backup', 'wishlist_mark', 'check_badges',
                    'cancel_stuck_trade', 'unlock_kid_login'));

create function public.unlock_kid_login(p_account_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_kid record;
begin
  perform public.require_parent();
  select p.user_id, p.username, p.display_name into v_kid
    from public.profiles p where p.account_id = p_account_id and p.role = 'investor';
  if not found then
    raise exception 'There''s no kid''s login for that account.';
  end if;
  if not exists (select 1 from public.login_attempts la
                  where la.username = v_kid.username and la.locked_until > public.app_now()) then
    raise exception '%''s login isn''t locked.', v_kid.display_name;
  end if;
  -- Every lock and wrong-PIN count for her username, and her lockout alert (as a PIN reset does).
  perform public.clear_kid_lockouts(v_kid.user_id);
  perform public.log_parent_action('unlock_kid_login', p_account_id, null,
    format('Unlocked %s''s login. Her PIN didn''t change.', v_kid.display_name), '{}'::jsonb);
end;
$$;
comment on function public.unlock_kid_login(uuid) is
  'Parent with MFA: lifts every lock on her login without changing her PIN or ending her sessions. Logged.';

-- 5. Grants --------------------------------------------------------------------------------------------------

revoke all on function public.login_lock_length(text, text, text) from public, anon, authenticated, service_role;
revoke all on function public.record_login_attempt(text, boolean, text) from public, anon, authenticated, service_role;
grant execute on function public.record_login_attempt(text, boolean, text) to service_role;
revoke all on function public.parent_logins() from public, anon, authenticated, service_role;
grant execute on function public.parent_logins() to authenticated;
revoke all on function public.unlock_kid_login(uuid) from public, anon, authenticated, service_role;
grant execute on function public.unlock_kid_login(uuid) to authenticated;

-- mark_launched(): marks the launch, once, right after the pre-launch reset (Dad, 2026-12-26;
-- docs/plans/launched-at-plan.md). On launch day Dad runs one line in the SQL Editor:
--
--   select public.mark_launched();
--
-- It sets launched_at, after which prelaunch_reset() can never run again, and writes it in the
-- parent log. Like prelaunch_reset() and mark_production(), only the database owner can run it:
-- never the app, the server or anything carrying a sign-in. It moves no money.
--
-- It refuses, and changes nothing:
--   * once launched_at is set;
--   * without a pre-launch reset in the last 2 hours (the reset's own rule for its backup);
--   * once a real (not test) account exists: the girls' accounts come after this;
--   * if anything happened since the reset: a row in any table the reset clears, an account whose
--     setup has begun, or a parent action;
--   * unless there's exactly one parent login, whose name goes in the parent log.
-- Known answers: supabase/tests/mark_launched_test.sql.

create function public.mark_launched()
returns text
language plpgsql
set search_path = ''
as $$
declare
  v_now    timestamptz := public.app_now();
  v_said   text := to_char(public.edmonton_local(v_now), 'YYYY-MM-DD HH24:MI');
  v_before text;
  v_reset  timestamptz;
  v_t      text;
  v_rows   bigint;
  v_parent uuid;
  v_id     bigint;
begin
  if current_user <> 'postgres' or coalesce(current_setting('request.jwt.claims', true), '') <> '' then
    raise exception 'Only the database owner can mark the launch, from the Supabase SQL Editor.'
      using errcode = '42501';
  end if;

  -- One at a time, and nothing may change between the checks and the writing.
  lock table public.settings, public.accounts, public.profiles, public.parent_actions in share row exclusive mode;
  foreach v_t in array private.prelaunch_tables() loop
    execute format('lock table %s in share mode', v_t);
  end loop;

  select s.value into v_before from public.settings s where s.key = 'launched_at' order by s.id limit 1;
  if v_before is not null then
    raise exception 'Big Bucks has already launched (%); the launch time can''t change. Nothing was changed.', v_before
      using errcode = '42501';
  end if;

  select r.done_at into v_reset from public.prelaunch_resets r order by r.id desc limit 1;
  if v_reset is null or v_now - v_reset > interval '2 hours' then
    raise exception 'Run the pre-launch reset first: there hasn''t been one in the last 2 hours. Nothing was changed.'
      using errcode = '55000';
  end if;

  if exists (select 1 from public.accounts a where not a.is_test) then
    raise exception 'There is already a real (not test) account. Mark the launch before making the girls'' accounts. Nothing was changed.'
      using errcode = '55000';
  end if;

  v_before := null;
  foreach v_t in array private.prelaunch_tables() loop
    execute format('select count(*) from %s', v_t) into v_rows;
    if v_rows > 0 then
      v_before := v_t || ' has ' || v_rows || case when v_rows = 1 then ' row' else ' rows' end;
      exit;
    end if;
  end loop;
  if v_before is null and exists (
    select 1 from public.accounts a
     where a.agreement_signed_at is not null or a.onboarding_done_at is not null
        or a.onboarding_step is not null or a.onboarding_card <> 0) then
    v_before := 'someone has started setting up an account';
  end if;
  if v_before is null and exists (select 1 from public.parent_actions pa where pa.done_at > v_reset) then
    v_before := 'a parent action was logged';
  end if;
  if v_before is not null then
    raise exception 'Something happened since the reset (%). Take a new backup, run the pre-launch reset again, then this. Nothing was changed.',
      v_before using errcode = '55000';
  end if;

  select count(*) into v_rows from public.profiles p where p.role = 'parent';
  if v_rows <> 1 then
    raise exception 'The parent log needs exactly one parent login to name, and there are %. Nothing was changed.', v_rows
      using errcode = '55000';
  end if;
  select p.user_id into v_parent from public.profiles p where p.role = 'parent';

  insert into public.settings (key, value, effective_date, note, changed_by)
  values ('launched_at', v_said, public.app_today(), 'Launch day (mark_launched, Alberta time).', v_parent)
  returning id into v_id;
  -- Written directly: the usual logging helper names whoever is signed in, and nobody is here.
  insert into public.parent_actions (done_by, action, target_id, summary, details)
  values (v_parent, 'set_setting', v_id, 'Launch time set to ' || v_said || '.',
          jsonb_build_object('key', 'launched_at', 'value', v_said, 'by', 'mark_launched'));

  return 'Big Bucks has launched: ' || v_said || ', Alberta time. The pre-launch reset can never run again.';
end;
$$;
comment on function public.mark_launched() is
  'Database owner only (SQL Editor), once: right after the pre-launch reset on launch day. Sets launched_at and logs it.';
revoke all on function public.mark_launched() from public, anon, authenticated, service_role, backup_reader;

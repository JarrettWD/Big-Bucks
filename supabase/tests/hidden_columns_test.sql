-- R5 (review fixes, docs/plans/review-fixes-plan.md): kids can't read Dad's notes or "who changed it" (S3).
--
-- Row-level security hides rows, not columns, so today a signed-in kid calling the database directly can
-- read every note column on the rows she may see (Settings notes Dad's screen promises "the girls don't
-- see", rate and cancellation notes) and the "who" columns. The app never reads these tables directly.
-- Decided (Moose, 2026-12-08): hide all note columns, plus changed_by and cancelled_by (and created_by,
-- the same kind), from signed-in callers. Two stay visible: market_holidays.name (exchange holidays'
-- names share it; Record a market closure says "The girls can see this.") and
-- agreement_signatures.signed_by. She still reads her own notes (Dad's reasons, Fix-a-mistake notes,
-- his replies) through the database functions that show them, such as my_activity: those run with
-- the owner's rights, so nothing she sees in the app changes.
begin;
select plan(19);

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
create function tests.as_parent() returns void language sql as $$
  select tests.as_user('00000000-0000-0000-0000-00000000000f', 'aal2');
$$;
create function tests.new_kid(p_username text) returns uuid language plpgsql as $$
declare
  v_user uuid := gen_random_uuid();
  v_acct uuid;
begin
  insert into auth.users (id, email) values (v_user, p_username || '@test.invalid');
  insert into public.accounts (name, is_test) values ('Test ' || p_username, false) returning id into v_acct;
  insert into public.profiles (user_id, role, account_id, username, display_name)
    values (v_user, 'investor', v_acct, p_username, p_username);
  insert into public.agreement_signatures (account_id, version, signer, signed_by, copy)
    values (v_acct, (select max(av.version) from public.agreement_versions av), 'kid', v_user, '{}'::jsonb),
           (v_acct, (select max(av.version) from public.agreement_versions av), 'parent', v_user, null);
  return v_acct;
end;
$$;
-- A statement's error, or null if it works; run as the signed-in role (as the app's calls are).
create function tests.err(p_sql text) returns text language plpgsql as $$
begin
  set local role authenticated;
  execute p_sql;
  reset role;
  return null;
exception when others then
  reset role;
  return sqlerrm;
end;
$$;
grant execute on function tests.err(text) to authenticated;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-00000000000f', 'parent@test.invalid');
insert into public.profiles (user_id, role, username, display_name)
  values ('00000000-0000-0000-0000-00000000000f', 'parent', 'test_parent', 'Parent');

select tests.clock('2027-02-01 09:00');
select tests.new_kid('kid_h');

-- Dad declines her deposit with a reason (she reads it in her history).
select tests.as_kid('kid_h');
select public.request_deposit(2500);
select tests.as_parent();
select public.decline_request((select max(id) from public.requests), 'Let''s wait until after your birthday.');

-- 1. Every hidden column: a kid's direct read is refused --------------------------------------------------

select tests.as_kid('kid_h');
select is(tests.err('select note from public.settings'), 'permission denied for table settings',
  'settings.note (the Settings box says "the girls don''t see it")');
select is(tests.err('select changed_by from public.settings'), 'permission denied for table settings', 'settings.changed_by');
select is(tests.err('select note from public.rates'), 'permission denied for table rates', 'rates.note');
select is(tests.err('select created_by from public.rates'), 'permission denied for table rates', 'rates.created_by');
select is(tests.err('select note from public.cancellations'), 'permission denied for table cancellations', 'cancellations.note');
select is(tests.err('select cancelled_by from public.cancellations'), 'permission denied for table cancellations',
  'cancellations.cancelled_by');
select is(tests.err('select parent_note from public.requests'), 'permission denied for table requests', 'requests.parent_note');
select is(tests.err('select parent_reply from public.questions'), 'permission denied for table questions',
  'questions.parent_reply');
select is(tests.err('select note from public.transactions'), 'permission denied for table transactions', 'transactions.note');

-- 2. Everything else still reads as before -----------------------------------------------------------------

select is(tests.err('select id, key, value, effective_date, created_at from public.settings'), null,
  'the rest of settings still reads');
select is(tests.err($$select id, vehicle, gic_term, rate, effective_date, end_date, is_special, created_at
                        from public.rates$$), null, 'the rest of rates still reads');
select is(tests.err($$select id, account_id, type, amount_cents, status, held_cents, reflection, created_at
                        from public.requests$$), null, '...and of her requests (her own reflection included)');
select is(tests.err('select id, account_id, amount_cents, units, posting_key, effective_at from public.transactions'), null,
  '...and of her ledger lines');
select is(tests.err('select market, holiday_date, name from public.market_holidays'), null,
  'market_holidays.name stays visible (exchange holidays share it; Dad''s screen says so)');
select is(tests.err('select signed_by from public.agreement_signatures'), null, 'agreement_signatures.signed_by stays visible');

-- 3. What she sees in the app doesn't change -----------------------------------------------------------------

select ok(public.my_activity(tests.acct('kid_h'), 20)::text like '%Let''s wait until after your birthday.%',
  'her history still shows Dad''s reason (my_activity runs with the owner''s rights)');

-- 4. The grants are exactly these ----------------------------------------------------------------------------

select is(
  array(select t.table_name || '.' || t.column_name from information_schema.columns t
         where t.table_schema = 'public'
           and t.table_name in ('settings', 'rates', 'cancellations', 'requests', 'questions', 'transactions')
           and not has_column_privilege('authenticated', 'public.' || t.table_name, t.column_name, 'SELECT')
         order by 1),
  array['cancellations.cancelled_by', 'cancellations.note', 'questions.parent_reply', 'rates.created_by', 'rates.note',
        'requests.parent_note', 'settings.changed_by', 'settings.note', 'transactions.note'],
  'signed-in callers can read every column of those tables except exactly these');
select is(
  array(select t.table_name || '.' || t.column_name from information_schema.columns t
         where t.table_schema = 'public'
           and t.table_name in ('settings', 'rates', 'cancellations', 'requests', 'questions', 'transactions')
           and not (has_column_privilege('service_role', 'public.' || t.table_name, t.column_name, 'SELECT')
                    and has_column_privilege('backup_reader', 'public.' || t.table_name, t.column_name, 'SELECT'))
         order by 1),
  '{}'::text[], 'the server and the backup still read every column');
select is(
  array(select t.table_name || '.' || t.column_name from information_schema.columns t
         where t.table_schema = 'public'
           and t.table_name in ('settings', 'rates', 'cancellations', 'requests', 'questions', 'transactions')
           and has_column_privilege('anon', 'public.' || t.table_name, t.column_name, 'SELECT')
         order by 1),
  '{}'::text[], 'anonymous callers read none of them');

select * from finish();
rollback;

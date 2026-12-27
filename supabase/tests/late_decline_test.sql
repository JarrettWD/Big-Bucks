-- Block 2, M3: the database refuses a late Decline (Dad, 2026-11-27; block-2-plan M3). From the
-- request's expires_at, Decline is refused like Approve, with the same words; the request stays
-- waiting, its hold stays on, and the evening run expires it and releases the hold. Known answers,
-- written first; dated 2028, past the demo.
begin;
select plan(13);

create schema tests;
grant usage on schema tests to authenticated, service_role;
create function tests.clock(p_at text) returns void language sql as $$
  insert into public.settings (key, value, effective_date) values ('clock_override', p_at, date '2026-01-01');
$$;
create function tests.as_user(p_user uuid, p_aal text default 'aal1') returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', p_user, 'role', 'authenticated', 'aal', p_aal)::text, true);
$$;
create function tests.err(p_sql text) returns text language plpgsql as $$
begin
  execute p_sql;
  raise exception 'ran' using errcode = 'BB999';
exception
  when sqlstate 'BB999' then return null;
  when others then return sqlerrm;
end;
$$;
grant execute on all functions in schema tests to authenticated;

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-00000000000f', 'parent@test.invalid'),
  ('00000000-0000-0000-0000-0000000000a1', 'kid@test.invalid');
insert into public.accounts (id, name, is_test) values ('00000000-0000-0000-0000-0000000000b1', 'Test Late', true);
insert into public.profiles (user_id, role, account_id, username, display_name) values
  ('00000000-0000-0000-0000-00000000000f', 'parent', null, 'test_parent', 'Parent'),
  ('00000000-0000-0000-0000-0000000000a1', 'investor', '00000000-0000-0000-0000-0000000000b1', 'test_late', 'Late');
insert into public.agreement_signatures (account_id, version, signer, signed_by, copy)
values ('00000000-0000-0000-0000-0000000000b1', (select max(version) from public.agreement_versions), 'kid',
        '00000000-0000-0000-0000-0000000000a1', '{}'::jsonb),
       ('00000000-0000-0000-0000-0000000000b1', (select max(version) from public.agreement_versions), 'parent',
        '00000000-0000-0000-0000-00000000000f', null);
select tests.clock('2028-01-20 08:00');
insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at, note)
values ('00000000-0000-0000-0000-0000000000b1', 'savings', 'deposit', 10000, public.edmonton_at('2028-01-20 08:00'), 'test');

-- Two withdrawals, asked a minute apart, each holding $10.00 (7 days to answer).
create temp table w (label text, id bigint);
grant select on w to authenticated;
select tests.as_user('00000000-0000-0000-0000-0000000000a1');
select tests.clock('2028-01-25 09:00');
insert into w select 'early', public.request_withdrawal(1000);
select tests.clock('2028-01-25 09:01');
insert into w select 'late', public.request_withdrawal(1000);
select is((select held_cents from public.account_balances where account_id = '00000000-0000-0000-0000-0000000000b1'),
  2000::bigint, 'both withdrawals hold their $10.00');

-- 1. A minute after its expiry, Decline is refused, like Approve ------------------------------------
select tests.clock('2028-02-01 09:00');
select tests.as_user('00000000-0000-0000-0000-00000000000f', 'aal2');
set local role authenticated;
select is(tests.err($$select public.decline_request((select id from w where label = 'early'), 'Not this week')$$),
  'This request ran out of time on Feb 1 at 9:00 am (after 7 days), so it has expired. She can make a new one.',
  'at its expiry, Decline is refused, with the same words as Approve');
select is(tests.err($$select public.approve_request((select id from w where label = 'early'))$$),
  'This request ran out of time on Feb 1 at 9:00 am (after 7 days), so it has expired. She can make a new one.',
  'Approve says the same (unchanged)');
select is(public.parent_decision_preview('decline', (select id from w where label = 'early'), 'Not this week') ->> 'problem',
  'This request ran out of time on Feb 1 at 9:00 am (after 7 days), so it has expired. She can make a new one.',
  'the Approvals preview shows the same refusal');
reset role;
select is((select status::text from public.requests where id = (select id from w where label = 'early')), 'pending',
  'the request still says waiting');
select is((select held_cents from public.account_balances where account_id = '00000000-0000-0000-0000-0000000000b1'),
  2000::bigint, 'and its hold is still on');
select is((select count(*)::int from public.parent_actions where action = 'decline_request'
             and account_id = '00000000-0000-0000-0000-0000000000b1'), 0, 'nothing logged');

-- 2. A minute before its expiry, Decline works ---------------------------------------------------------
select tests.clock('2028-02-01 09:00:30');
select tests.as_user('00000000-0000-0000-0000-00000000000f', 'aal2');
set local role authenticated;
select lives_ok($$select public.decline_request((select id from w where label = 'late'), 'Not this week')$$,
  'thirty seconds before its expiry, Decline works');
reset role;
select is((select status::text || ' ' || parent_note from public.requests where id = (select id from w where label = 'late')),
  'declined Not this week', 'declined, with Dad''s reason');
select is((select held_cents from public.account_balances where account_id = '00000000-0000-0000-0000-0000000000b1'),
  1000::bigint, 'its hold comes off at the Decline');

-- 3. The evening run expires the late one and releases its hold -----------------------------------------
select tests.clock('2028-02-01 16:30');
select public.expire_requests('2028-02-01');
select is((select status::text from public.requests where id = (select id from w where label = 'early')), 'expired',
  'the run expires it ("ran out of time", not "declined")');
select is((select held_cents from public.account_balances where account_id = '00000000-0000-0000-0000-0000000000b1'),
  0::bigint, 'and its hold comes off there');

-- 4. Only the expiry check was added: with it taken out, the committed function is back ------------------
select is(md5(replace(
  (select prosrc from pg_proc where proname = 'decline_request_unlogged'),
  $new$  if public.app_now() >= v_req.expires_at then
    raise exception 'This request ran out of time on % (after % days), so it has expired. She can make a new one.',
      public.fmt_moment(v_req.expires_at), public.request_days(v_req);
  end if;
$new$, '')),
  'cb21305de809debe9d85f1fd8980a7f3', 'decline_request_unlogged: only the expiry check was added');

select * from finish();
rollback;

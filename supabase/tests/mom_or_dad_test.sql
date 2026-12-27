-- Block 2, M4 and N1 (block-2-plan; Dad, 2026-11-27):
--   M4: the two "sign your agreement" refusals say "Mom or Dad" (reading and signing together is
--       something either parent does with her; only Dad's own sign-in countersigns).
--   N1: the agreement's title says "(version N)" only when she has signed an earlier version (a
--       re-sign), never on her first agreement, whatever its number.
-- Known answers, written first. Each function also keeps a fingerprint: with the new lines swapped
-- back, it is exactly the committed function.
begin;
select plan(12);

create schema tests;
grant usage on schema tests to authenticated, service_role;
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
  ('00000000-0000-0000-0000-0000000000a1', 'new@test.invalid'),
  ('00000000-0000-0000-0000-0000000000a2', 'resign@test.invalid');
insert into public.accounts (id, name, is_test) values
  ('00000000-0000-0000-0000-0000000000b1', 'Test New', true),
  ('00000000-0000-0000-0000-0000000000b2', 'Test Resign', true);
insert into public.profiles (user_id, role, account_id, username, display_name) values
  ('00000000-0000-0000-0000-00000000000f', 'parent', null, 'test_parent', 'Parent'),
  ('00000000-0000-0000-0000-0000000000a1', 'investor', '00000000-0000-0000-0000-0000000000b1', 'test_new', 'New'),
  ('00000000-0000-0000-0000-0000000000a2', 'investor', '00000000-0000-0000-0000-0000000000b2', 'test_resign', 'Resign');
-- The second girl signed version 1 (with Dad's countersignature), before version 2 came in.
insert into public.agreement_signatures (account_id, version, signer, signed_by, copy) values
  ('00000000-0000-0000-0000-0000000000b2', 1, 'kid', '00000000-0000-0000-0000-0000000000a2', '{}'::jsonb),
  ('00000000-0000-0000-0000-0000000000b2', 1, 'parent', '00000000-0000-0000-0000-00000000000f', null);

-- M4. Before she has signed anything ------------------------------------------------------------------
select is(tests.err($$select public.require_agreement('00000000-0000-0000-0000-0000000000b1', 'deposit')$$),
  'Before you can put money in, sign your Big Bucks agreement with Mom or Dad.',
  'a deposit: "with Mom or Dad"');
select is(tests.err($$select public.require_agreement('00000000-0000-0000-0000-0000000000b1', 'other')$$),
  'Sign your Big Bucks agreement with Mom or Dad first.', 'anything else: "with Mom or Dad first"');
select tests.as_user('00000000-0000-0000-0000-0000000000a1');
set local role authenticated;
select is(tests.err('select public.request_deposit(1000)'),
  'Before you can put money in, sign your Big Bucks agreement with Mom or Dad.', 'as she sees it, asking for a deposit');
select is(tests.err('select public.buy_gic(1000, 3)'),
  'Sign your Big Bucks agreement with Mom or Dad first.', 'as she sees it, buying a GIC');
reset role;
select is(tests.err($$select public.require_agreement('00000000-0000-0000-0000-0000000000b2', 'deposit')$$),
  'Dad changed the house rules. Read your new agreement and sign it with Mom or Dad. New deposits wait until you have both signed.',
  'the house-rules refusal says "sign it with Mom or Dad" too (Dad, 2026-12-02); "Dad changed the house rules" stays');
select is(md5(replace(replace(replace(
  (select prosrc from pg_proc where proname = 'require_agreement'),
  'Read your new agreement and sign it with Mom or Dad.', 'Read your new agreement and sign it with Dad.'),
  'sign your Big Bucks agreement with Mom or Dad.', 'sign your Big Bucks agreement with Dad.'),
  'Sign your Big Bucks agreement with Mom or Dad first.', 'Sign your Big Bucks agreement with Dad first.')),
  'af1b7ce2451713b57974e11c726fe600', 'require_agreement: only the three refusals changed');
select is((select count(*)::int from pg_proc where pronamespace = 'public'::regnamespace
            and prosrc like '%agreement with Dad%'), 0, 'no function says "agreement with Dad" any more');

-- N1. The title (read as Dad, who sees each girl's agreement) -----------------------------------------
select tests.as_user('00000000-0000-0000-0000-00000000000f', 'aal2');
select is(public.agreement_render(2, '00000000-0000-0000-0000-0000000000b1') ->> 'title', 'Your Big Bucks agreement',
  'her first agreement is version 2, and its title has no version');
select is(public.agreement_render(2, '00000000-0000-0000-0000-0000000000b2') ->> 'title',
  'Your Big Bucks agreement (version 2)', 'a girl who signed version 1 sees "(version 2)" when she re-signs');
select is(public.agreement_render(1, '00000000-0000-0000-0000-0000000000b2') ->> 'title', 'Your Big Bucks agreement',
  'her own first agreement, looked at again, has no version');
select is(public.agreement_render(2, '00000000-0000-0000-0000-0000000000b1') - 'title',
          public.agreement_render(2, '00000000-0000-0000-0000-0000000000b2') - 'title' - 'name'
            || jsonb_build_object('name', 'Test New'),
  'everything else in the agreement is the same for both');
select is(md5(replace(
  (select prosrc from pg_proc where proname = 'agreement_render'),
  $new$    'title', case when exists (select 1 from public.agreement_signatures s
                                where s.account_id = p_account_id and s.signer = 'kid' and s.version < v.version)
                  then 'Your Big Bucks agreement (version ' || v.version || ')'
                  else 'Your Big Bucks agreement' end,$new$,
  $old$    'title', case when v.version = 1 then 'Your Big Bucks agreement'
                  else 'Your Big Bucks agreement (version ' || v.version || ')' end,$old$)),
  'f94678c2093c08b9045b4355305e25b9', 'agreement_render: only the title changed');

select * from finish();
rollback;

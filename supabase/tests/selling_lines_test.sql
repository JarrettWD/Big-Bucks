-- Block 2, S4: reasons to tap on "Why did you sell?", and the selling learning lines. Known answers
-- from request #32 (Nov 3: sold $10.00 of units that cost $10.11) and a sale whose price fell
-- ($10.00 asked, all units sold for $9.40). Everything here is read-only apart from her reflection.
begin;
select plan(20);

create schema tests;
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
-- A settled sale as settle_trades leaves it: the request, its fund line (units out at their cost)
-- and its savings line (the money in), each with settle_trades' note.
create function tests.sale(p_acct uuid, p_asked bigint, p_sold bigint, p_cost bigint, p_units numeric,
                           p_close numeric, p_note text) returns bigint language plpgsql as $$
declare
  v_req bigint;
  v_at timestamptz := public.close_time('tsx', date '2028-04-10');
begin
  insert into public.requests (account_id, type, from_vehicle, to_vehicle, fund_id, amount_cents, sell_all, status,
                               created_at, decided_at, settled_at)
  values (p_acct, 'move', 'stock', 'savings', 'tsx', p_asked, false, 'settled', v_at - interval '6 hours', v_at, v_at)
  returning id into v_req;
  insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, units, unit_price, request_id,
                                   posting_key, effective_at, note)
  values (p_acct, 'stock', 'tsx', 'transfer_out', -p_cost, -p_units, p_close, v_req, 'trade:' || v_req || ':fund', v_at, p_note);
  insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, request_id, posting_key, effective_at, note)
  values (p_acct, 'savings', 'tsx', 'transfer_in', p_sold, v_req, 'trade:' || v_req || ':savings', v_at, p_note);
  return v_req;
end;
$$;

grant usage on schema tests to authenticated;
grant execute on all functions in schema tests to authenticated;

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-00000000000f', 'parent@test.invalid'),
  ('00000000-0000-0000-0000-0000000000a1', 'kid-a@test.invalid'),
  ('00000000-0000-0000-0000-0000000000a2', 'kid-b@test.invalid');
insert into public.accounts (id, name, is_test) values
  ('00000000-0000-0000-0000-0000000000b1', 'Test Seller', true),
  ('00000000-0000-0000-0000-0000000000b2', 'Test Other', true);
insert into public.profiles (user_id, role, account_id, username, display_name) values
  ('00000000-0000-0000-0000-00000000000f', 'parent', null, 'test_parent', 'Parent'),
  ('00000000-0000-0000-0000-0000000000a1', 'investor', '00000000-0000-0000-0000-0000000000b1', 'test_seller', 'Seller'),
  ('00000000-0000-0000-0000-0000000000a2', 'investor', '00000000-0000-0000-0000-0000000000b2', 'test_other', 'Other');
insert into public.settings (key, value, effective_date) values ('feature:reflection', 'test', date '2026-01-01');
select tests.clock('2028-04-11 09:00');
insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at, note)
values ('00000000-0000-0000-0000-0000000000b1', 'savings', 'deposit', 10000, public.edmonton_at('2028-04-01 10:00'), 'test');
insert into public.fund_prices (fund_id, price_date, close) values ('tsx', '2028-04-10', 56.70);

create temp table rq as select
  tests.sale('00000000-0000-0000-0000-0000000000b1', 1000, 1000, 1011, 0.17636684, 56.70,
             '0.17636684 units × $56.70 = $9.9999, rounded up to $10.00') as loss,
  tests.sale('00000000-0000-0000-0000-0000000000b1', 1000, 940, 980, 0.16578483, 56.70,
             '0.16578483 units × $56.70 = $9.4000. The price fell, so $10.00 needed more units than you had: you sold all of them.') as fell;
grant select on rq to authenticated;

-- 1. The selling learning lines -------------------------------------------------------------------
select tests.as_user('00000000-0000-0000-0000-0000000000a1');
set local role authenticated;
select is(public.kid_sale_units('00000000-0000-0000-0000-0000000000b1', 'tsx', 1000),
  '{"units": 0.17636684, "close": 56.7, "close_date": "2028-04-10"}'::jsonb,
  '$10.00 at $56.70 is 0.17636684 units, rounded down as settle_trades rounds a sale by amount');
select is(public.kid_sale_units('00000000-0000-0000-0000-0000000000b1', 'tsx', 0), null, 'no amount, no line');
select is(public.kid_sale_units('00000000-0000-0000-0000-0000000000b1', 'dow', 1000), null, 'no stored close, no line');
select is(public.kid_sale_results('00000000-0000-0000-0000-0000000000b1') -> 0,
  jsonb_build_object('request_id', (select loss from rq), 'sold_cents', 1000, 'cost_cents', 1011,
                     'asked_cents', 1000, 'price_fell', false, 'fixed', false),
  '#32: she sold for $10.00, and those units cost her $10.11');
select is(public.kid_sale_results('00000000-0000-0000-0000-0000000000b1') -> 1 -> 'price_fell', 'true'::jsonb,
  'the price fell before the close, so the dollar sale sold all her units (from the ledger note)');
select is(public.kid_sale_results('00000000-0000-0000-0000-0000000000b1') -> 1 -> 'sold_cents', '940'::jsonb,
  '... and $9.40 went into her savings');
select is(tests.err($$select public.kid_sale_results('00000000-0000-0000-0000-0000000000b2')$$),
  'You can only see your own account.', 'she can''t read another girl''s sales');
select is(tests.err($$select public.kid_sale_units('00000000-0000-0000-0000-0000000000b2', 'tsx', 1000)$$),
  'You can only see your own account.', '... or ask about another girl''s account');

-- 2. Reasons to tap --------------------------------------------------------------------------------
select is(tests.err(format('select public.kid_save_reflection(%s, null, %L)', (select loss from rq), 'bored')),
  'Tap one of the reasons, or type why.', 'only the five reasons');
select is(tests.err(format('select public.kid_save_reflection(%s, %L, null)', (select loss from rq), '  ')),
  'Tap a reason or type why, or tap Skip.', 'a reason or words, at least one');
select lives_ok(format('select public.kid_save_reflection(%s, null, %L)', (select loss from rq), 'keep_gain'),
  'a reason on its own is enough');
select lives_ok(format('select public.kid_save_reflection(%s, %L, %L)', (select fell from rq), 'For my bike.', 'need_money'),
  'a reason with her words');
select is(tests.err(format('select public.kid_save_reflection(%s, null, %L)', (select loss from rq), 'worried')),
  'You already said why you sold.', 'once per sale');
select is((public.kid_reflections('00000000-0000-0000-0000-0000000000b1') -> 1) - 'created_at',
  jsonb_build_object('request_id', (select loss from rq), 'text', null, 'reason', 'keep_gain'),
  'her reflections give the reason, and no words when she typed none');
select is((public.kid_reflections('00000000-0000-0000-0000-0000000000b1') -> 0) - 'created_at',
  jsonb_build_object('request_id', (select fell from rq), 'text', 'For my bike.', 'reason', 'need_money'),
  '... or both');

-- The app live during the database change still calls the two-argument version.
reset role;
select tests.clock('2028-04-11 10:00');
create temp table rq2 as select tests.sale('00000000-0000-0000-0000-0000000000b1', 500, 500, 480, 0.0881, 56.70, 'x') as id;
grant select on rq2 to authenticated;
set local role authenticated;
select is(tests.err(format('select public.kid_save_reflection(%s, %L)', (select id from rq2), '  ')),
  'Type why, or tap Skip.', 'the old call keeps its old refusal');
select lives_ok(format('select public.kid_save_reflection(%s, %L)', (select id from rq2), 'Old app.'),
  'and still saves her words, with no reason');

-- 3. Dad sees them through "View as" -------------------------------------------------------------------
reset role;
select tests.as_user('00000000-0000-0000-0000-00000000000f', 'aal2');
set local role authenticated;
select is(jsonb_array_length(public.parent_view('00000000-0000-0000-0000-0000000000b1', 'kid_sale_results')), 3,
  'View as reads her sales');
select is(public.parent_view('00000000-0000-0000-0000-0000000000b1', 'kid_reflections') -> 2 ->> 'reason', 'keep_gain',
  'and her reasons');
reset role;
select is((select count(*)::int from public.sell_reflections where reason is null and reflection is null), 0,
  'every reflection has a reason or words');

select * from finish();
rollback;

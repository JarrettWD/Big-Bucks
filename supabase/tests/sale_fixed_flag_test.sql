-- R2 follow-up (Moose, Dec 11): a sale's "price fixed" flag (kid_sale_results' 'fixed') is set only by
-- a fix of that sale's own close, never by another request whose number starts the same way (a fix to
-- request 120 must not mark request 12), nor by a dividend fix, whose key ends in her account's id.
begin;
select plan(7);

create schema tests;
create function tests.clock(p_at text) returns void language sql as $$
  insert into public.settings (key, value, effective_date) values ('clock_override', p_at, date '2026-01-01');
$$;
-- A settled sale with a chosen request number, as settle_trades leaves it.
create function tests.sale(p_id bigint, p_acct uuid) returns void language plpgsql as $$
declare v_at timestamptz := public.close_time('tsx', date '2028-04-10');
begin
  insert into public.requests (id, account_id, type, from_vehicle, to_vehicle, fund_id, amount_cents, sell_all, status,
                               created_at, decided_at, settled_at)
  overriding system value
  values (p_id, p_acct, 'move', 'stock', 'savings', 'tsx', 1000, false, 'settled', v_at - interval '6 hours', v_at, v_at);
  insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, units, unit_price, request_id,
                                   posting_key, effective_at, note)
  values (p_acct, 'stock', 'tsx', 'transfer_out', -1000, -1, 10.00, p_id, 'trade:' || p_id || ':fund', v_at, 'test');
  insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, request_id, posting_key, effective_at, note)
  values (p_acct, 'savings', 'tsx', 'transfer_in', 1000, p_id, 'trade:' || p_id || ':savings', v_at, 'test');
end;
$$;
-- A fix line with the given key (what correct_fund_price posts; only the key matters here).
create function tests.fix_line(p_acct uuid, p_key text) returns void language sql as $$
  insert into public.transactions (account_id, vehicle, type, amount_cents, posting_key, effective_at, note, counts_as)
  values (p_acct, 'savings', 'correction', 1, p_key, public.app_now(), 'test fix', 'earned');
$$;
create function tests.fixed(p_req bigint) returns boolean language sql as $$
  select (r ->> 'fixed')::boolean
    from jsonb_array_elements(public.kid_sale_results('12000000-0000-0000-0000-0000000000b1')) r
   where (r ->> 'request_id')::bigint = p_req;
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-00000000000f', 'parent@test.invalid');
insert into public.profiles (user_id, role, username, display_name)
  values ('00000000-0000-0000-0000-00000000000f', 'parent', 'test_parent', 'Parent');
-- Her account's id starts with "12", like request 12.
insert into public.accounts (id, name, is_test) values ('12000000-0000-0000-0000-0000000000b1', 'Test Seller', true);
select tests.clock('2028-04-20 12:00');
select set_config('request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-00000000000f', 'role', 'authenticated', 'aal', 'aal2')::text, true);

select tests.sale(12, '12000000-0000-0000-0000-0000000000b1');
select tests.sale(120, '12000000-0000-0000-0000-0000000000b1');
select ok(not tests.fixed(12) and not tests.fixed(120), 'no fixes yet: neither sale is marked');

-- A fix of request 120's close (first fix and a later one), and a dividend fix, whose key ends in her
-- account's id ("…:dividend:12000000-…").
select tests.fix_line('12000000-0000-0000-0000-0000000000b1', 'fix:close:tsx:2028-04-10:120');
select tests.fix_line('12000000-0000-0000-0000-0000000000b1', 'fix:close:tsx:2028-04-10:120:r2:money');
select ok(tests.fixed(120), 'request 120 is marked: its close was fixed');
select ok(not tests.fixed(12), 'request 12 is not marked by request 120''s fix');
select tests.fix_line('12000000-0000-0000-0000-0000000000b1',
                      'fix:close:tsx:2028-03-31:dividend:12000000-0000-0000-0000-0000000000b1');
select ok(not tests.fixed(12), '...nor by a dividend fix, whose key ends in her account''s id');

-- Request 12's own fix, as a later revision's money line, marks it.
select tests.fix_line('12000000-0000-0000-0000-0000000000b1', 'fix:close:tsx:2028-04-10:12:r3:money');
select ok(tests.fixed(12), 'request 12 is marked once its own close is fixed');
select ok(tests.fixed(120), '...and request 120 still is');
-- Each sale is still listed once.
select is((select count(*)::int from jsonb_array_elements(public.kid_sale_results('12000000-0000-0000-0000-0000000000b1'))), 2,
  'both sales are listed once');

select * from finish();
rollback;

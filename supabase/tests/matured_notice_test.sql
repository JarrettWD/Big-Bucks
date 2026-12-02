-- Block 2, M2: the maturity notice says "matured" (Dad, 2026-10-20; block-2-plan M2). Known
-- answers for a GIC like the test kid's #2 ($20.00 for 3 months at 3.00%), dated 2028, past the
-- demo. Only the word changes: the interest, the posting, the deadline and the notice's key stay.
begin;
select plan(11);

create schema tests;
create function tests.clock(p_at text) returns void language sql as $$
  insert into public.settings (key, value, effective_date) values ('clock_override', p_at, date '2026-01-01');
$$;

insert into public.accounts (id, name, is_test) values ('00000000-0000-0000-0000-0000000000c1', 'Test Matured', true);
select tests.clock('2027-10-10 09:00');
insert into public.transactions (account_id, vehicle, type, amount_cents, effective_at, note)
values ('00000000-0000-0000-0000-0000000000c1', 'savings', 'deposit', 2000, public.edmonton_at('2027-10-10 08:00'), 'test');
insert into public.gic_holdings (account_id, principal_cents, rate, term_months, start_date, maturity_date)
values ('00000000-0000-0000-0000-0000000000c1', 2000, 3.000, 3, '2027-10-10', '2028-01-10');
insert into public.transactions (account_id, vehicle, gic_id, type, amount_cents, posting_key, effective_at, note)
select '00000000-0000-0000-0000-0000000000c1', 'savings', g.id, 'transfer_out', -2000, 'gic_buy:' || g.id || ':savings',
       public.edmonton_at('2027-10-10 09:00'), 'test'
  from public.gic_holdings g where g.account_id = '00000000-0000-0000-0000-0000000000c1';
insert into public.transactions (account_id, vehicle, gic_id, type, amount_cents, posting_key, effective_at, note)
select '00000000-0000-0000-0000-0000000000c1', 'gic', g.id, 'transfer_in', 2000, 'gic_buy:' || g.id || ':gic',
       public.edmonton_at('2027-10-10 09:00'), 'test'
  from public.gic_holdings g where g.account_id = '00000000-0000-0000-0000-0000000000c1';

-- The evening run on its maturity day.
select tests.clock('2028-01-10 21:30');
select ok((public.mature_gics('2028-01-10') ->> 'matured')::int >= 1, 'the run matures GICs');

select is((select n.body from public.notifications n
            where n.account_id = '00000000-0000-0000-0000-0000000000c1' and n.type = 'gic_maturity'),
  'Your 3-month GIC matured and earned $0.15, so you now have $20.15. Choose what happens next by Jan 16: renew it, pick a new term, or move it to savings. Until you choose, it earns the savings rate.',
  'the notice says "matured", word for word');
select is((select n.title from public.notifications n
            where n.account_id = '00000000-0000-0000-0000-0000000000c1' and n.type = 'gic_maturity'),
  'Your GIC is ready!', 'the title is unchanged');
select is((select n.dedupe_key from public.notifications n
            where n.account_id = '00000000-0000-0000-0000-0000000000c1' and n.type = 'gic_maturity'),
  (select 'gic_matured:' || g.id from public.gic_holdings g where g.account_id = '00000000-0000-0000-0000-0000000000c1'),
  'the notice''s key is unchanged, so it still can''t be sent twice');
select is((select count(*)::int from public.notifications n
            where n.account_id = '00000000-0000-0000-0000-0000000000c1' and n.body ~* '\mfinish'), 0,
  'no maturity notice says "finished" any more');

-- Everything else is exactly as before.
select is((select t.amount_cents from public.transactions t
            where t.account_id = '00000000-0000-0000-0000-0000000000c1' and t.type = 'interest'), 15::bigint,
  '$20.00 × 3.00% × 3/12 = $0.15 of interest, posted once');
select is((select t.posting_key from public.transactions t
            where t.account_id = '00000000-0000-0000-0000-0000000000c1' and t.type = 'interest'),
  (select 'gic_interest:' || g.id from public.gic_holdings g where g.account_id = '00000000-0000-0000-0000-0000000000c1'),
  'with its usual posting key');
select is((select g.status::text || ' ' || g.choice_ends from public.gic_holdings g
            where g.account_id = '00000000-0000-0000-0000-0000000000c1'),
  'matured 2028-01-17', 'matured, with 7 days to choose (last day Jan 16)');
select is(public.mature_gics('2028-01-10') ->> 'matured', '0', 'a second run matures nothing and sends nothing');
select is((select count(*)::int from public.notifications n
            where n.account_id = '00000000-0000-0000-0000-0000000000c1' and n.type = 'gic_maturity'), 1,
  'one notice, once');

select is(md5(replace((select prosrc from pg_proc where proname = 'mature_gics'),
  ' GIC matured and earned ', ' GIC finished and earned ')),
  '9cb7cc43f8512241fbd248791749bd64', 'mature_gics: only the one word changed');

select * from finish();
rollback;

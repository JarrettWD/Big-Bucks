-- Block 2, S2: the four "Why save? Why invest?" cards (approved by Dad 2026-11-14), stored as
-- glossary entries so Dad can reword them in Settings → ? explanations.
begin;
select plan(8);

select is((select kid_text from public.glossary where term = 'Why save?'),
  'Saving means keeping some of your money for later instead of spending it all now. It helps you reach something bigger, like a wish on your Wish List. It also gives you a cushion for surprises, like a broken bike or a gift you forgot.',
  'card 1, word for word');
select is((select kid_text from public.glossary where term = 'Why does interest help?'),
  'When your money is in savings or a GIC, the bank pays you a little extra for keeping it there. (In Big Bucks, that''s Mom and Dad.) That''s interest: your money earning money. The longer you leave it, the more it earns, and later your interest earns interest too.',
  'card 2, word for word');
select is((select kid_text from public.glossary where term = 'Why do rising prices matter?'),
  'Most things cost a little more each year. That''s called inflation. Money that just sits still buys a bit less every year. Money that grows at least as fast as prices keeps up.',
  'card 3, word for word');
select is((select kid_text from public.glossary where term = 'Why do funds go up and down?'),
  'A stock fund owns tiny pieces of many real companies. Its price changes every day, and it can drop, sometimes a lot. Over many years, funds like these have usually grown more than savings, but nobody knows what will happen next. That''s why fund money is money you can leave alone for a long time.'
  || E'\n\n' || 'You choose your mix. There''s no single right answer, just trade-offs.',
  'card 4, word for word, with its last line as its own paragraph');
select is((select count(*)::int from public.glossary
            where term in ('Why save?', 'Why does interest help?', 'Why do rising prices matter?',
                           'Why do funds go up and down?') and length(kid_text) <= 400), 4,
  'each fits Settings'' 400-letter limit, so Dad can reword it');

-- A kid reads them like any ? explanation.
insert into auth.users (id, email) values ('00000000-0000-0000-0000-0000000000a1', 'kid@test.invalid');
insert into public.accounts (id, name, is_test) values ('00000000-0000-0000-0000-0000000000b1', 'Test cards', true);
insert into public.profiles (user_id, role, username, display_name, account_id)
  values ('00000000-0000-0000-0000-0000000000a1', 'investor', 'test_cards', 'Test cards',
          '00000000-0000-0000-0000-0000000000b1');
set local role authenticated;
select set_config('request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-0000000000a1', 'role', 'authenticated')::text, true);
select is((select count(*)::int from public.glossary where term like 'Why %?'), 4, 'a kid can read all four');
select throws_ok($$update public.glossary set kid_text = 'x' where term = 'Why save?'$$, '42501', null,
  'a kid can''t change them');
reset role;
select is((select count(*)::int from information_schema.role_table_grants
            where table_schema = 'public' and table_name = 'glossary' and grantee = 'anon'), 0,
  'anon still has nothing on the glossary');

select * from finish();
rollback;

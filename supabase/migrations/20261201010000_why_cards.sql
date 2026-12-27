-- Block 2, S2: "Why save? Why invest?" explainer cards (approved by Dad 2026-11-14; wording in
-- PROGRESS, "4. Why save? Why invest? cards"; block-2-plan S2, 2026-11-30).
--
-- From the ? beside Total worth, "Why save? Why invest? →" opens these four cards, one at a time
-- (Next, Done). They are glossary entries, so Dad can reword them in Settings → ? explanations
-- (at most 400 letters each, logged, like every explanation). The fourth card's last line is its
-- own paragraph, after a blank line.
--
-- Data only: no table, view or function changes, so no grants change (glossary's grants and RLS
-- are as before). No money function touched.

insert into public.glossary (term, kid_text) values
  ('Why save?',
   'Saving means keeping some of your money for later instead of spending it all now. It helps you '
   || 'reach something bigger, like a wish on your Wish List. It also gives you a cushion for surprises, '
   || 'like a broken bike or a gift you forgot.'),
  ('Why does interest help?',
   'When your money is in savings or a GIC, the bank pays you a little extra for keeping it there. '
   || '(In Big Bucks, that''s Mom and Dad.) That''s interest: your money earning money. The longer you '
   || 'leave it, the more it earns, and later your interest earns interest too.'),
  ('Why do rising prices matter?',
   'Most things cost a little more each year. That''s called inflation. Money that just sits still buys '
   || 'a bit less every year. Money that grows at least as fast as prices keeps up.'),
  ('Why do funds go up and down?',
   'A stock fund owns tiny pieces of many real companies. Its price changes every day, and it can drop, '
   || 'sometimes a lot. Over many years, funds like these have usually grown more than savings, but '
   || 'nobody knows what will happen next. That''s why fund money is money you can leave alone for a '
   || 'long time.' || E'\n\n' || 'You choose your mix. There''s no single right answer, just trade-offs.')
on conflict (term) do nothing;

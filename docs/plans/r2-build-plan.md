# R2 build plan: fixing a close a second time (for Dad's and Moose's review)

Written 2026-12-09 on `block-2`. **Approved Dec 11 (Dad and Moose); built Dec 11, Half A and Half B** (results in PROGRESS; how the time machine scenario was built, under B6). This expands R2 in `review-fixes-plan.md` into steps, tests and risks. Nothing here touches production before the Jan 2 session.

## What's wrong today (checked in the code)

Fix a close (`correct_fund_price`, `20261114000000_fix_dividends.sql`) works out each fix against **the original trade only**:

- **A second fix to a different value fails with a raw database error.** Every posting key is `fix:close:<fund>:<day>:<request>` (plus `:money` / `:dividends`), the same for every fix of that close. The second fix hits the unique rule, and Dad sees "duplicate key value violates unique constraint". Nothing changes, and the close he wanted to correct stays wrong.
- **If the keys didn't collide, she'd be paid twice.** `close_fix_adjustments` compares the new close with what the trade first gave her, not with what the earlier fix already added.
- **Her notice would be lost too.** `notify` uses the same key as its dedupe key and does nothing on a clash, so a second notice with that key is dropped silently.
- **A second fix that gives "no change" for everyone succeeds today,** and she keeps the first fix's extra. That part is by design.

Production has 23 fixed closes (Nov 21), three of them with trades (#17, #35, #37), and none fixed twice. Whatever R2 builds has to keep those fixes valid.

## The two halves (Moose: ship the first half first if time is short)

**Half A, about ½ session:** type the close twice, and every refusal in plain words. After Half A, a second fix to a different value is refused with "This close was already fixed once…", not a database error. Safe to ship on its own.

**Half B, about 1½ sessions:** revisions and deltas, so a second fix really works. Then the time machine's Fix-a-close + Sell-all scenario, about ½ session.

Each half is its own item: tests first (each must fail on today's code, and I'll show the failing run), then the fix, then all suites, commit and push. Half B also needs the time machine (20 of 20) and `reconcile:equivalence`.

---

## Half A

### A1. Type the close twice

- `correct_fund_price(p_fund_id, p_date, p_close, p_close_again, p_note)`. The old four-argument function is **dropped**, so nothing can skip the check. Grants are restated (`authenticated`, `service_role`; never `anon`).
- The check runs first, before anything is read or locked:
  - "Type the close again, so a slip can't change it." when the second value is missing;
  - "The two closes don't match, so nothing was saved. Type it again carefully." when they differ.
- Both are compared as exact numbers (`numeric`). The screen sends the typed text, never a JavaScript number, the way `cleanClose` already does.
- **The screen:** Fix a close gets a second box, "Type the close again", under the first. Yes stays disabled until both are filled in. Shown at 360 px, tablet and desktop; the boxes stack on a phone.
- **On a phone with large text:** the two boxes stack, and the label wraps instead of being cut off.

### A2. Plain words for anything unexpected

- The posting part of `correct_fund_price` runs inside a `begin … exception` block:
  - **Our own refusals** (`P0001`, the plain sentences already written) pass through unchanged.
  - **Anything else** (a unique-key clash, a check rule, a bug) becomes "This fix couldn't be saved. Nothing changed. Ask Buck. (The TSX fund, Dec 1.)"
  - The original error text goes in the exception's DETAIL, so I can read it in the Supabase logs. Dad only sees the plain sentence.
- **Nothing changed:** the exception rolls the whole transaction back: no ledger line, no notice, no stored close, no parent log row.

### A3. Until Half B ships: refuse a second fix to a different value

- If this close was already fixed to a different value (a `fund_price_corrections` row with `new_close <> old_close`) and this fix would post anything, it's refused before posting with: "This close was already fixed once. Fixing it again needs a change that's coming soon; nothing was saved. Ask Buck."
- A second fix where nothing changes for anyone still works, as today.
- Half B removes this refusal.

### Half A's tests (in `close_refix_test.sql`, plus the screen)

1. **Type twice, mismatch:** $9.00 and $9.10 are refused with the plain sentence. The stored close, `fund_price_corrections`, the ledger, notices and `parent_actions` are all unchanged. (Fails today: the function takes no second value.)
2. **Type twice, missing:** a blank second value is refused the same way.
3. **The old function is gone:** `to_regprocedure('public.correct_fund_price(text,date,numeric,text)')` is null.
4. **The same value twice** goes through and fixes the close as today (the three production cases' known answers from `close_fix_test` still pass with the new argument).
5. **A second fix to a different value** is refused in plain words, never with "duplicate key". (Fails today: raw error.)
6. **Plain words for the unexpected:** a test-only trigger on `transactions` raises a check failure during a fix. Dad gets "This fix couldn't be saved. Nothing changed. Ask Buck." plus the fund and day, and nothing is stored.
7. **Our own refusals are untouched:** a blank "where it comes from" still says "Say where the right close comes from…", not the catch-all.
8. **Screen (Vitest):** Yes is disabled until both boxes are filled; a mismatch shows the database's sentence.
9. **End-to-end (`e2e/fix.spec.ts`):** type the close twice and fix it; a mismatch is refused; checked at small phone, tablet and desktop sizes.

`close_fix_test.sql` and `fix_close_screen` tests move to the new argument, with only that change.

---

## Half B

### B1. Revisions

- Each fix that changes a close's value is a **revision**: 1, 2, 3… for that fund and day. A fix that only confirms the same value isn't a revision.
- The revision number is 1 plus the number of earlier `fund_price_corrections` rows for that fund and day with `new_close <> old_close`. Taken under the existing advisory lock, so two fixes at once can't share a number.
- **Revision 1 keeps today's keys**, so every fix already made, including production's 23, stays valid with no rewrite.
- **Revisions 2 and up add `:r2`, `:r3`…** to every key: the units line, `:money`, `:dividends`, the dividend line, and her notice's dedupe key. Each revision's notice is therefore new and isn't dropped.
- Every new line still has `corrects_id` pointing at the original trade line. That's what `dividend_unit_days` and reconcile use to count added units from the trade's time, and they already match every `fix:close:%` key, so `:r2` needs no change there. `reconcile:equivalence` proves it.

### B2. A record of what each revision gave: `close_fix_lines`

A new parent-only, append-only table. One row per revision, per kid, per trade or dividend:
(As built: `select` is granted to `authenticated`, and a parent-only RLS policy hides every row from a kid, as for the other parent tables. Fable review 3, F7.)

| column | meaning |
|---|---|
| `fund_id`, `price_date`, `revision` | which fix |
| `account_id`, `request_id` or `dividend_id` | what it corrected |
| `kind` | `buy`, `sale`, `sale_all` or `dividend` |
| `units` | units added or put back (`numeric(20,8)`, ≥ 0) |
| `cents` | missing money (`bigint`, ≥ 0) |
| `interest_cents` | that money's interest (`bigint`, ≥ 0) |
| `dividend_cents`, `dividend_interest_cents` | dividends on the added units, and their interest |
| `transaction_ids` | the ledger lines it posted |

- **Why a table and not just the ledger:** her savings line holds the money **plus** its interest as one amount, but the next revision needs them apart. It owes interest only on the newly missing money, from the trade day. If it subtracted interest she was already paid, it would also be charging back interest her savings have been earning since. The parent log has the split, but a log isn't a money record.
- **Grants:** `revoke all` from everyone, then `select` to `service_role` only (kids and the app read it through functions). UPDATE and DELETE are refused by the same append-only trigger as the ledger. Rows go in `explicit_grants_test.sql`, the append-only list, `rls_test` (a kid sees nothing), and the backup reset list (`stage5_backups_test`: 20 → 21 tables). The backup already takes every table (`stage5_backups_test` checks that).
- **Filled in for fixes already made**, from each fix's parent-log row (`parent_actions.details.adjustments`), as revision 1.
- **The backfill checks itself against the ledger.** For every backfilled row, the units, money and dividend lines it names must exist with exactly those amounts (money line = `cents + interest_cents`, and so on). Every `fix:close:%` ledger line must be accounted for. On any mismatch the migration raises an exception, and nothing is applied.

### B3. Deltas: post only what's still missing

`close_fix_adjustments` keeps working out what she **should** have at the new close, exactly as today. It then subtracts what earlier revisions gave (summed from `close_fix_lines`) and posts only a positive difference. Piece by piece:

- **Units (buy, or sale by amount):** the units she should have, minus the original trade's units, minus every earlier revision's units. Units are exact to 8 decimals, so two fixes give exactly what one fix straight to the final close would.
- **Missing money (sale of everything, or by amount):** the proceeds at the new close (rounded up, as today), minus what the sale paid, minus earlier revisions' `cents`. Its interest is worked out on **that difference only**, from the trade day to now, and rounded up on its own.
- **A quarter's dividend at a fixed quarter-end close:** the dividend at the new close, minus what was paid, minus earlier revisions' `cents`. Interest as above.
- **Dividends on added units:** the dividends she should have on **all** the added units so far (earlier revisions' plus this one's), minus the dividends earlier revisions already added. Then their interest, on the difference only.
  - **A change from the outline in `review-fixes-plan.md`,** which said "the difference in units". Working out the difference's dividends on their own would round up each quarter separately for each revision. It could also land a cent away from what a single fix gives, in either direction. Working from the total and subtracting is exact.

**The promise the tests check:** after any number of fixes, she has at least what a single fix straight to the most generous close would have given. It's exactly that, except that each interest piece is rounded up on its own, so she may get up to 1¢ more per revision. Never less.

### B4. A fix only adds

- A piece whose difference is zero or less posts nothing. It's never negative, and nothing is taken back.
- When a revision would add nothing for anyone, the screen and the result say: "An earlier fix already gave her more than this one would. A fix can only add, so nothing changes. If the earlier fix was a mistake, ask Buck."
- **Decision for Dad (D1):** does that fix still **store** the new close, and log it?
  - My suggestion is yes, as a "no change" fix does today: the price record should be right for graphs and later checks, and she loses nothing.
  - The other choice is to refuse it entirely, leaving the over-generous close stored.

### B5. The preview and her notice

- The preview names the revision ("This is the second fix of this close.") and each kid's difference: "Adds 1.01010101 more units, worth about $9.09", or "No change: an earlier fix already gave her more."
- **The preview and the fix share `close_fix_adjustments`,** so they can't disagree. A test compares them.
- **Her notice** uses the close the earlier fix stored as "not": "The Dow fund's Mar 3 close was really $9.00, not $9.90, so your buy should have got a little more. We added the missing bit — worth about $9.09. A fix like this can only add, never take away."
- **The parent log row** gains `revision`.

### Half B's tests (`close_refix_test.sql`; known answers worked out by hand, 2028–29 dates)

1. **Fable's example (Fable's test 4):** a $100.00 buy at a stored $10.00 gets 10 units. Fix 1 to $9.90: 100 ÷ 9.90 = 10.10101011 rounded up, so 0.10101011 more. Fix 2 to $9.00: 11.11111112 − 10.10101011 = **1.01010101** more, under key `…:r2`. She ends with exactly **11.11111112** units, the same as one fix straight to $9.00. Two notices. (Fails today: duplicate key.)
2. **A sale by amount:** a $10.00 sale at a stored $10.00 used 1 unit. Fix 1 to $11.00: 10 ÷ 11 = 0.90909090 rounded down, so 0.09090910 back. Fix 2 to $12.00: 0.83333333, so **0.07575757** more back. Total 0.16666667, the same as one fix. No money missing in either fix (proceeds rounded up to $10.00).
3. **A sale of everything; the money isn't paid twice:** 1 unit sold at a stored $10.00 for $10.00. Fix 1 to $10.555: 56¢ missing plus its interest. Fix 2 to $10.70: $10.70 − $10.00 − 56¢ = **14¢** more, with interest on the 14¢ only, from the trade day. The interest amounts are worked out by hand in the test from a set savings rate.
4. **A quarter's dividend:** 1 unit held all quarter at 4.0%. At $50.00 it paid 50¢. Fix 1 to $55.00 adds **5¢**; fix 2 to $60.00 adds **5¢** more. Total 60¢.
5. **Dividends on added units across two fixes:** `close_fix_test`'s case h, rebuilt: $600.00 at a stored $60.00 gets 10 units, and Q1's 118¢ dividend was paid on them. Fix 1 to $55.00: 10.90909091 units, so 0.90909091 more, and its dividend adds 129¢ − 118¢ = **11¢**. Fix 2 to $50.00: 12 units, so 1.09090909 more, and the dividend on all 2 added units is 142¢ − 118¢ = 24¢, less the 11¢ already added: **13¢**. Total **2 units and 24¢**, exactly what one fix to $50.00 gives today (`close_fix_test`: 24¢ plus 1¢ interest).
6. **Back toward the old value:** after fix 2 ($9.00), fix 3 to $9.90 posts nothing and says so in plain words; the close is stored or refused per D1. Fix 4 to $8.50: 100 ÷ 8.50 = 11.76470589, so **0.65359477** more, as revision 4 (`…:r4`) if fix 3 was stored, or `:r3` if refused.
7. **Two kids, one close:** in the same revision one kid gains and the other's trade was already in her favour. Only the first gets lines and a notice.
8. **A confirm isn't a revision:** confirming a not-yet-final close with the same value, then fixing it, uses revision 1's keys.
9. **Preview equals the fix:** for tests 1–5, the preview's differences equal what's posted, line by line.
10. **Nothing twice:** all keys are unique; each revision gets exactly one notice; each fix writes exactly one `parent_actions` row (with `revision`) and exactly one `fund_price_corrections` row.
11. **The backfill:** old-style revision-1 lines and log rows (made the way production made them) are backfilled correctly. A planted mismatch (a log row whose numbers don't match its ledger line) makes the backfill raise an exception.
12. **Reconcile stays clean** after every case (`tests.recon = []`), and `reconcile:equivalence` passes.
13. **Permissions:** a kid can't read `close_fix_lines` (`rls_test`); it is append-only; the grants are explicit.
14. **The screen:** the preview shows "second fix" and the differences (Vitest); `e2e/fix.spec.ts` fixes a close twice and checks the second notice in the kid's activity.

`close_fix_test.sql` must pass unchanged (apart from Half A's argument): revision 1 is today's behaviour.

### B6. The time machine: Fix a close + Sell all

- **The prices:** `prices.ts` gets one deliberately wrong published close, say the Dow on a day in Nov 2027 published $5.00 too high. A buy by kid A settles at it.
- **The reference model** (`scripts/timemachine/model/`) gets a `fix_close` action with the fix rules written independently in rational arithmetic, not copied from SQL:
  - units added at no cost, counted from the trade's time for dividends;
  - missing money and its interest from the trade day;
  - dividends on added units for quarters already paid, with their interest;
  - revisions: what's still missing, after what earlier revisions gave.
- **The steps:**
  1. Dad fixes the close (revision 1).
  2. A few weeks later, kid A **sells all** of that fund, including the $0-cost added units (R1's case).
  3. A quarter's dividend passes.
  4. Dad fixes the same close again, to the true value (revision 2). Units are added back after she'd sold everything, plus the dividends they'd have earned.
  5. A second, refused step: a revision back toward the old value posts nothing.
- **Compared to the cent,** as every day already is: balances, units, fund cost, interest, dividends, statements, reconcile clean.
- **As built (Dec 11):** the TSX fund's Oct 18, 2027 close, published $2.00 too high; kid A buys $300 that day. Fix 1 (Oct 25) to true + $1.00; she sells everything Nov 15; Q4's dividend is paid in January; fix 2 (Jan 20) to true + $1.50 adds nothing but stores the close (D1); fix 3 (Jan 21) to the true close adds the rest, plus Q4's dividend on those units with its interest, under `:r3` keys. Two changes from the steps above: the provider's recheck has the true close, so each wrong stored close raises the price-mismatch alert, and Dad acknowledges it when he fixes; so that the year ends on the true close with no alert open, the "adds nothing" fix comes second and the fix to the true value third. The model works out buys only; sales and a quarter's dividend at a fixed close are covered by `close_refix_test.sql`.

### What could go wrong, and what catches it

| Risk | What catches it |
|---|---|
| Paying a piece twice (subtracting nothing) | Tests 1–5: known totals; test 3 counts the money lines |
| Underpaying: subtracting too much, or working from the trade instead of the total | Test 5: two fixes = one fix; the time machine to the cent |
| Charging back interest her savings already earned | Test 3: interest on the 14¢ only, worked out by hand |
| Dividends on added units off by a cent from rounding each revision | Test 5 (total minus given); the time machine |
| A notice silently dropped (same dedupe key) | Test 10: one notice per revision; test 1 |
| Backfill wrong, so production's first re-fix pays wrongly | The backfill's own ledger check (the migration refuses on a mismatch); test 11; Jan 2's dry run on a restored copy of production |
| The catch-all hiding Dad's plain refusals | Half A test 7 |
| The catch-all leaving something half done | Half A test 6: nothing stored, nothing logged |
| Revision numbers wrong when a close was only confirmed | Test 8 |
| Two fixes at once getting the same revision | The existing advisory lock on fund and day; the unique keys as backstop (a clash becomes the plain refusal) |
| Reconcile counting `:r2` lines wrongly | Test 12; `reconcile:equivalence`; the time machine's daily reconcile |
| The preview promising something different from what posts | Test 9 |
| The screen sending a float | Vitest: the close and its repeat reach the RPC as the typed strings |
| The old screen calling the dropped function after the migration | Deploy order (below); the e2e run uses the new screen |
| Sell all of $0-cost units, then re-fix | The time machine scenario; R1's tests still pass |

### Something I found that isn't changing (for Dad to know)

Units added by a fix count for dividends **from the trade day onward, even past a later Sell all**. So a fix made after she sold everything also pays dividends for the weeks between the sale and the fix, on units she'd have sold with the rest. It's always in her favour, a few cents at most, and reconcile and the dividend job agree, so nothing raises a problem. It was built that way in Nov (`dividend_unit_days`). The time machine model will copy the rule exactly; changing it would be a separate decision. **(D4: keep as is? My suggestion: yes.)**

## Decisions for Dad

- **D1:** a re-fix that adds nothing: store the corrected close anyway and log it (suggested), or refuse it?
- **D2:** dividends on added units are worked out from the total, minus what was already added (B3), rather than "on the difference in units" as the outline said. OK?
- **D3:** fill in `close_fix_lines` from the parent log, checked against the ledger, with the migration refusing on any mismatch (suggested). The other choice is to recompute it from the stored closes.
- **D4:** keep the "added units count for dividends from the trade day" rule (above)?
- **D5:** Half A alone for Jan 2 if Half B isn't finished and reviewed by Dec 31?

## Files

- **Migrations:** `…_close_fix_twice.sql` (Half A); `…_close_fix_revisions.sql` (Half B: `close_fix_lines`, its backfill and check, revised `close_fix_adjustments`, `close_fix_dividends`, `correct_fund_price`, `close_fix_preview`). Every function is copied from its latest migration, with each change listed at the top.
- **Tests:** `supabase/tests/close_refix_test.sql` (new); `close_fix_test.sql` (new argument only); `explicit_grants_test.sql`, `rls_test.sql`, `stage5_backups_test.sql`, the append-only list.
- **Screen:** `src/parent/fix/FixClose.tsx`, `fixCloseText.ts` and their tests; `e2e/fix.spec.ts`.
- **Time machine:** `scripts/timemachine/prices.ts`, `scenario.ts`, `model/model.ts`, `run.ts`, and the model's own tests.
- **Docs:** SPEC "Build decisions" (fixing a close more than once), PROGRESS, MESSAGES (the new sentences).

## Jan 2 (production)

- The migrations and the new front end go out in the same quiet window, with Fix a close not used in between. The old screen calls the four-argument function, which no longer exists after the migration.
- **Dry run first,** on a copy of production restored by the restore drill:
  1. The backfill's ledger check passes on production's 23 fixes.
  2. Reconcile is clean afterwards.
- No Edge Function changes for R2.

## Estimate

Half A about ½ session; Half B about 1½; the time machine scenario about ½. **About 2½ sessions.**

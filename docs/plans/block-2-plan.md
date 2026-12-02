# Block 2 plan: the Jan 2 batch (for Dad's review before Dec 9)

Status: **approved by Dad 2026-11-30**, with three additions: (1) M1 includes the health-check warning when last night's slowest call took more than 4 s; (2) the large-data outage test reports its slowest call, and more than 4 s is a failure to investigate, never a flaky retry; (3) M1 and M2 reports go to Dad before they merge. Money items M1–M4 are built Dec 24–31. S1 and S2 are built on `block-2` overnight on Nov 30, after the freeze candidate is green. Written 2026-11-30. Dad's frame and dates are in `docs/plans/stage-12-plan.md`. Production session 2 is **Sat Jan 2**, the last merge is **Thu Dec 31**, and Dad is away Dec 9–23.

Each item below still gets Dad's OK on this plan, its tests first for any money rule, a report with screenshots at phone (360 px), tablet and desktop, and Dad's review of the diff before it merges. Every database change is a **new** migration; no committed one is edited. Every new table, view or function restates its grants, and every new table gets its rows in `explicit_grants_test.sql`.

## How it's built

- **The branch: `block-2`**, in its own worktree `C:\Dev\bb-block-2`. Cut from **block-1's tip**, not from main, because big market days replaces `fund_chart`, which block 1 item 5 replaced too (`20261128040000_fund_chart_fixed_trades.sql`). After block 1 merges into main on Dec 3, main is merged into `block-2`.
- **Nothing reaches production before Jan 2.** Pushing `block-2` to GitHub runs CI (time machine included) and nothing else: the Pages deploy is manual and only from main (`deploy.yml`). No `db push` and no function deploy touch `block-2` until the Jan 2 session.
- **Two kinds of item:**
  - **Money items** (the catch-up, "matured", late Decline, the "Mom or Dad" refusals): the full treatment. Moose reviews the plan, the known-answer test is written first, and the local time machine runs to the cent before the item is called done. They are built **Dec 24 – 31**, when Dad is back to review them.
  - **Non-money items** (the agreement title and the slip list): read-only functions, wording and screens. Big market days and the explainer cards can be built **before Dec 3 or on Dec 6–8**, as Dad asked. The rest wait for Dec 24.
- **Dec 31 release candidate:** everything merged to main, then:
  - `supabase test db`, `npm test`, lint and types;
  - end-to-end twice from fresh demos;
  - **`npm run timemachine` locally**;
  - `npm run rollback:check`;
  - CI green on the exact commit;
  - the expected `db push --dry-run` list, plus "nightly function: one new version" (from item M1).

## Order and estimates

| # | Item | Kind | Estimate | When |
|---|---|---|---|---|
| S1 | Big market days, one note instead of repeats | not money | 1 | Dec 1–3 or Dec 6–8 |
| S2 | "Why save? Why invest?" explainer cards | not money | ½ | Dec 1–3 or Dec 6–8 |
| M1 | The catch-up does one day per database call | **money path** | 1½ | Dec 24–26 |
| M2 | The maturity notice says "matured" | **money** | ½ | Dec 26–28 |
| M3 | The database refuses a late Decline | **money path** | ½ | with M2 |
| M4 | "Sign … with Mom or Dad" refusals | **money path** (guard wording) | ¼ | with M2 |
| N1 | Agreement title shows "(version N)" only on a re-sign | not money | ¼ | with M2 (one review) |
| S3 | Recent alerts summary + the safety net records that it fired | not money | 1 | Dec 28–30 |
| S4 | Reasons to tap on the reflection + the selling learning lines | not money | 1 | Dec 29–31 if time |
| S5 | Monthly interest by rate period + the statement by account | not money | 1½ | after launch |
| S6 | "What's inside" + "How bumpy is the ride?" | not money | 1 | after launch |

**Must-haves:** M1–M4 and N1 (about 3 sessions). If S1 and S2 are done before the freeze, block 2 has room for S3 and probably S4. S5 and S6 arrive after launch as "What's new" surprises, as already planned.

---

## M1. The catch-up does one day per database call

**Why it's needed** (found in block 1 item 4): each catch-up call does up to 5 days (`STEP_DAYS = 5` in `supabase/functions/nightly/index.ts`). The local demo late in the end-to-end suite has 6 accounts and about 5 months of history, and there one day's reconcile takes about 1.7 s. Five days is about 8.5 s, which is over the 8-second limit, so the call is cancelled and the next call tries the same 5 days again. The catch-up never moves on.

**Which limit applies** (checked read-only on production, Nov 30):
- The nightly Edge Function calls the database through Supabase's API with the service-role key.
- The API logs in to Postgres as `authenticator` (on production: `statement_timeout=8s`, `lock_timeout=8s`), then switches to `service_role` for each call.
- `service_role` has no setting of its own, so the switch changes nothing: **every nightly call runs under authenticator's 8 seconds**.
- That is the "statement timeout" the local catch-up hit.
- pg_cron itself runs as `postgres` with no limit, but it only starts the Edge Function; it does no money work.
- A function can't raise its own limit part-way through a call: the timer starts with the statement. Changing Supabase's own roles is not ours to do. So the fix is smaller calls.

**The change (Edge Function only; no SQL function changes):**
- `STEP_DAYS = 5` becomes `1`. `run_daily(through, 1)` and `reconcile_through(through, 1)` already accept 1, and already return `more` when there's more to do.
- The function keeps calling until the work is done or its 125 s (`JOBS_UNTIL_MS`) are used up. The next timer run, half an hour later, carries on.
- Each call's time is added to the run's result (`ms` per call, and the slowest), so the morning health check can see it.
- A new nightly version (v6) is deployed on Jan 2, with its sha256 recorded before and after.

**A question for Dad: headroom for later years.** One day per call is safe for a long time, but not forever:
- **Why:** one day's reconcile checks every account's whole history, so it slows as history grows. On production today it takes 0.29 s (1 account, about 2 months). From the demo's figures, three accounts should take roughly 2 s per day after 1 year and 6 s after 3 years.
- **My proposal (small, not money):** the health check warns when the slowest call in last night's run took more than **4 s**, half the limit. That gives years of notice before anything fails. A faster reconcile, or one account per call, can then be planned calmly.
- **Dad decided (2026-11-30): included in M1.** The large-data outage test reports its slowest call; more than 4 s fails the test and is investigated, never retried as flaky.

**Tests:**
1. **pgTAP, known answers (written first):**
   - a 4-day gap called with `p_max_days = 1` does day 1, then day 2, and so on, in order, with `more` true until the last;
   - every job runs once per day, and every `posting_key` exists once;
   - stopping half-way and starting again carries on from the next day.
2. **Vitest** for the Edge Function's loop (it is Deno code; if Vitest can't reach it, the e2e below covers it): a gap of N days makes N `run_daily` calls and N `reconcile_through` calls, and stops at the time budget with `more` reported.
3. **End-to-end, the large-data outage test:**
   - Load a big local data set: 3 accounts with 2 years of history (daily accruals, monthly interest, GICs, fund trades and dividends), well beyond the demo.
   - Stop the timer for 10 days (crossing a 1st and a dividend day), then run the evenings as the timer would.
   - Expect every day to finish; every `posting_key` once; every job once a day; reconcile ok every day.
   - Record the slowest call and report it to Dad. More than 4 s fails the test: investigate it, never retry it as flaky.
   - The morning health check warns when last night's slowest call took more than 4 s (from the run's result).
4. **The time machine, locally, to the cent.**

**Rollback:** redeploy nightly v5 (its sha256 is recorded on Jan 2 morning). No migration is involved.

### Found by the outage test, Dec 1–2 (stopped here for Dad's decision)

**One day per call is built and works for the money jobs, but one day's reconcile alone passes the 8-second limit after about 10 months of history.** `npm run outage`, 3 made-up kids (about 800 ledger lines and 2,200 daily interest rows over 2 years), one day's reconcile timed as history grew (local; production measured about the same speed on Nov 28):

| History | One day's reconcile |
|---|---|
| 3 months | 0.6 s |
| 6 months | 2.7 s |
| 9 months | 6.5 s |
| 12 months | 11.2 s |
| 18 months | 24.9 s |
| 24 months | 43.2 s (an outage day: 47.7 s) |

- **What failed:** the catch-up's first reconcile call ("canceling statement due to statement timeout"). Everything else in the outage test passed: every money job ran once a day, March's interest posted on Apr 1, the quarter's dividends posted, nothing posted twice.
- **Why:** `reconcile_account_core` re-checks every posting in her whole history every day (every trade against its close, every interest posting, every dividend's unit-days), and its time grows faster than the history does. Splitting into days can't help once a single day is over the limit.
- **What it means on production:** the girls start Jan 9. With them and the test kid, a single night's reconcile would pass 8 seconds in roughly 9–11 months (late 2027), sooner with busier accounts. From then on the nightly check fails every night: the money jobs still run first and post correctly, but the safety check goes blind and the alerts never clear. The 4-second warning (built) would fire a couple of months before.
- **Dad decides (options, all money path, each with Moose's review, known-answer tests and the time machine):**
  1. **The incremental reconcile, before launch** (the after-launch item, moved up): re-check each posting once, when it's new since the last clean day; keep the cheap whole-account identities (balances against the ledger, totals) every day. Time stays flat. Biggest change; probably 2–3 sessions.
  2. **Run the check from pg_cron in the database** instead of through the Edge Function: pg_cron runs as `postgres`, with no 8-second limit. Small change (a scheduled job, plus how its result reaches the health check), but the check still slows every year (48 s a night at 2 years, minutes later).
  3. **Both:** 2 now, as a safety margin for launch; 1 after launch, well before it matters.
- **Recommendation:** 3. Option 2 is small enough for Jan 2 and removes the cliff; option 1 then fixes the growth properly without launch pressure.

## M2. The maturity notice says "matured"

- **What she sees:** "Your 3-month GIC **finished** and earned $0.15, so you now have $20.15. …" becomes "Your 3-month GIC **matured** and earned …", with a **?** on "matured" as on her other screens. Only future notices change; Nov 15's stays as it is. The first one she'll see on production is GIC #2 on Jan 10.
- **Database:** a new migration with `create or replace function public.mature_gics(date)`, a copy of the latest version (`20261018020000_audit_jobs.sql`) with only that one word changed. A diff against the committed version is shown in the report to prove it.
- **Tests:**
  - a known-answer pgTAP test of the whole notice for a matured GIC, written first: the word, the interest, the new total, the choose-by date;
  - every existing maturity test still passes unchanged (interest, deadline, `posting_key`);
  - MESSAGES §1 updated;
  - the time machine to the cent (nothing else changes, so its totals must match exactly).

## M3. The database refuses a late Decline

- **Today:** `decline_request` still works on a request past its 7 days, until the evening run expires it. The request then ends "declined" instead of "ran out of time", and a withdrawal's hold comes off at the Decline instead of at the run. Block 1 already greys Decline out in the app; this makes the database refuse too.
- **Change:** a new migration replacing `decline_request_unlogged` (the version in `20261002100000_parent_actions.sql`, renamed in `20261011000000_parent_audit_approvals.sql`). It adds the same check `approve_request` has, from `expires_at`: "This request ran out of time on {date} (after {N} days), so it has expired. She can make a new one."
- **Tests (written first):**
  - a Decline one minute after `expires_at` is refused, and the request still says waiting with its hold still on;
  - a Decline one minute before is accepted;
  - the evening run then expires it as usual, and the hold comes off there;
  - the time machine.

## M4. "Sign your Big Bucks agreement with Mom or Dad"

- **Change:** `require_agreement` (latest in `20261020000000_audit3.sql`) says "Mom or Dad" in both refusals:
  - "Before you can put money in, sign your Big Bucks agreement with **Mom or Dad**."
  - "Sign your Big Bucks agreement with **Mom or Dad** first."
- The same sentence also appears in two onboarding functions (`20261016000000_onboarding.sql` line 380, `20261017000000_onboarding_resume.sql` line 53). I'll check whether each is still live. Any that is gets the same change, and the app's copies of these lines follow.
- **Tests:** the refusals word for word in pgTAP; MESSAGES §2 updated; the time machine (because `require_agreement` guards every deposit and move).

## N1. The agreement title shows "(version N)" only on a re-sign

- **Today:** `agreement_render` titles any version after 1 "Your Big Bucks agreement (version 2)". At launch the girls' first agreement is version 2, so it would carry that tag.
- **Change:** a new migration replacing `agreement_render` (read-only). The title has "(version N)" only when this account has signed an earlier version. Her first agreement, whatever its number, reads "Your Big Bucks agreement". Dad's view follows the girl it's for.
- **Tests:** pgTAP for both cases:
  - a new girl on version 2 sees no tag;
  - the test kid (who signed version 1) sees "(version 2)".

  The onboarding end-to-end test checks the first-agreement screen.

---

## S1. Big market days, one note instead of repeats

Approved by Dad on 2026-11-16 (PROGRESS, "3. Big market days").

- **What she sees:**
  - Under the "Big market days" heading, one general note: "Markets have big days in both directions — sometimes a few in a row. One big day doesn't tell you what comes next, and over many years markets have usually recovered from drops."
  - Then one line per day, for example "**Nov 5** · ▼ down 6.3%", with the arrow in the down or up colour.
  - The ◆ pop-up and the table show the same move.
- **Worked out live:** a new `fund_chart`, replacing block 1's version, finds each big day from the stored closes. A big day is a change of more than 2% from the previous stored close, shown to one decimal. When a close is fixed later, its big day fixes itself.
- **Removed:** the Settings "Market-move notes" card. The nightly keeps writing its old note rows unchanged, so the nightly isn't touched; the girls just don't see them any more.
- **Tests:**
  - pgTAP known answers: a 6.3% drop is listed as "down 6.3%"; a 1.9% day isn't listed; a big day disappears after its close is fixed;
  - block 1's fixed-trade labels still pass;
  - Vitest for the words; end-to-end at three sizes; MESSAGES §10.

## S2. "Why save? Why invest?" explainer cards

Approved by Dad on 2026-11-14; the four cards' wording is in PROGRESS.

- **What she sees:** from the **?** beside Total worth, a "Why save? Why invest? →" link opens four cards, one at a time, with **Next** and **Done**.
- **Database:** a data-only migration adds the four cards to `glossary`, so Dad can edit them in Settings → **?** explanations.
- **Tests:**
  - pgTAP: the four entries exist, word for word;
  - Vitest: the card flow, Next and Done, and focus moving to each card's title;
  - end-to-end at three sizes, with large text on.

## S3. Recent alerts summary, and the safety net records that it fired

- **Recent alerts:** the Dashboard shows "3 alerts in the last 24 hours, all resolved" (or "1 still open"), and a tap lists them with when each was raised and resolved. This needs a read-only parent function over `alerts`; no table changes.
- **The safety net:** when a girl or Dad sees "Something went wrong on this screen", the app records which screen and when, and nothing personal.
  - **Database:** a new append-only table `screen_errors` (screen, time, kid or parent) with its own grants and RLS, written through one function.
  - The function is SECURITY DEFINER and rate-limited, at most 20 rows an hour per user. The error text is not stored, because it could contain anything.
  - The Dashboard's recent-alerts list includes these.
- **Tests:**
  - pgTAP: grants, RLS, the rate limit, and a kid unable to read the table;
  - Vitest: `ErrorBoundary` records once;
  - end-to-end: a forced error shows on Dad's list.

## S4. Reasons to tap on the reflection, and the selling learning lines

As approved by Dad on 2026-11-03 (PROGRESS).

- **Reasons:** five reasons she can tap above the optional text box.
  - **Database:** a nullable `reason` column on `sell_reflections`, or a small linked table, whichever keeps the table append-only cleanly. The save and read functions are replaced, and Dad and her history show "You sold because: …".
- **The learning lines** are read-only:
  - "That's about 0.17 units at today's price." It is worked out with the same round-down rule as settling; tests compare it with `settle_trades` on the same figures.
  - The sold-for-versus-cost line on her settled sale.
  - The "the price fell before the close" line, from the ledger note.
- **Tests:** pgTAP known answers, using request #32's figures as the example; Vitest; end-to-end.

## S5 and S6 (after launch)

As approved in PROGRESS: the monthly interest broken down by rate period with the statement by account, and "What's inside" with "How bumpy is the ride?". Each gets its own plan when scheduled. Both are read-only, and S5 gets known-answer tests with October 2026's figures.

---

## What Dad does by hand

1. **Before Dec 9:** review this plan, answer the M1 headroom question, and say whether S1 and S2 may be built on `block-2` before the freeze.
2. **Dec 24 – 31:** review each item's report, as in block 1. M1 and M2 also go to Moose.
3. **Thu Dec 31:** the release-candidate review.
4. **Sat Jan 2:** production session 2 (stage-12-plan, section 3), now including the nightly v6 deploy.

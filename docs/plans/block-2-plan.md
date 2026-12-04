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
- ~~**Recommendation:** 3.~~ Superseded by the proposal below (Dad, 2026-12-02: no option picked yet; proposal only).

### Reconcile proposal (Dec 2, for Dad's review: no code on block-2; measurements only)

Everything here was measured on the local database with `npm run outage -- --until=… --history-only --keep` (3 made-up kids). The prototypes ran inside transactions that were rolled back; nothing below is in a migration.

#### 1. Why it grows faster than history, and a targeted fix

Postgres's per-statement statistics (`pg_stat_statements`, tracking statements inside functions) for one day's reconcile:

| At 1 year (12.5 s in all) | Time | Calls |
|---|---|---|
| The daily-interest check (section 6 of `reconcile_account_core`), once per account | **11.3 s** | 3 |
| … inside it, `edmonton_at` (the Alberta day boundary) | 10.4 s | **371,472** |
| `dividend_unit_days`, once per dividend ever paid | 1.1 s | 29 |
| … inside it, the units sum for one day | 1.0 s | 2,655 |
| Everything else together | about 0.2 s | |

**Two per-row hot spots, both the same pattern.** No index is missing and no window function repeats. Each is a correlated per-row expression:

- **The daily-interest check.** For each day since she opened, it re-adds all her ledger lines up to that day: `(select sum(...) from ledger t where t.effective_at < public.edmonton_start(dd.day + 1))`. `edmonton_start` is a SQL function with its own `search_path`, so Postgres can't fold it into the query. It runs once for every (day × line) pair. Days and lines both grow with time, so the work grows with the square of history: 2× the history is 4× the time, exactly as measured (11.2 s → 43.2 s).
- **The dividend check.** `dividend_unit_days` loops over the quarter's ~91 days. Each day sums all her units with the same `edmonton_start(v_day + 1)` evaluated per line. It runs once for every dividend ever paid, and both the dividends and the lines grow with time.

**The targeted fix keeps the full check, every day, every posting:**

- **Daily interest:** work out each ledger line's Alberta date once (`edmonton_local(effective_at)::date`; "before the start of the next day" is the same as "on or before this day"). Total the lines per day, then keep running totals across the days. A waiting GIC line counts from the later of its date and the GIC's maturity date. Every line and every day is touched once: linear. The comparison against each stored daily accrual (balance, waiting GIC money, rate, days in the year, the exact accrued amount) is unchanged, row for row.
- **Dividends:** work out `edmonton_start(v_day + 1)` once per day, before the sum, instead of once per line inside it. A one-line change. **But `dividend_unit_days` is also what the dividend job uses to post real dividends,** so this is a money-function change. It needs the full treatment: known answers proving every dividend comes out identical, plus the time machine. (The other choice is a separate copy used only by reconcile, which avoids touching the posting path but leaves two copies to keep in step. My preference is to change the one function, with the tests.)

**Re-timed with both prototypes** (one day's reconcile, same data):

| History | Today | With the fix |
|---|---|---|
| 1 year (410 ledger lines, 1,092 daily rows) | 13.5 s | **0.52 s** |
| 2 years (809 ledger lines, 2,184 daily rows) | 44.6 s | **0.88 s** |

2× the history is now 1.7× the time: about linear. **Same answers:**
- on the clean data, both say "ok", with identical problem lists;
- with three planted faults (a wrong daily balance, a missing day, a wrong waiting-GIC amount), both report exactly the same problems;
- the dividend check agreed with every dividend already posted (29 at 1 year, 65 at 2 years).

The implementation would add these as permanent known-answer tests, and the time machine's own fault injection would run against the new code.

#### 2. Realistic timeline

- **Activity:**
  - my test data has **11 ledger lines per kid per month** (deposits, withdrawals, GIC buys and maturities, a fund buy every two weeks, sales, interest, dividends);
  - the production test kid had **16 in October and 18 in November**, while being tested on purpose;
  - two real girls are likely to be similar or lighter: about 8–12 a month each.
  - Every account also gets one daily interest row a day, whatever she does.
- **Starting point:** the girls start on Jan 9 with no history; the test kid has about 3 months by then.
- **Projection with today's code:** it scales with the square of each account's months. Calibrated on the measured curve (3 accounts at 11 a month: 2.7 s at 6 months, 6.5 s at 9, 11.2 s at 12; it fits about 0.078 s × months², and scales with each account's lines):

| | Busy girls (~12 a month) | Quieter girls (~8 a month) |
|---|---|---|
| The 4-second warning | ~7 months: **early Aug 2027** | ~8½ months: **late Sep 2027** |
| The 8-second limit | ~9¾ months: **late Oct 2027** | ~12 months: **early Jan 2028** |

- **Speed check:** production's measured speed (Nov 28: 0.16–0.29 s for one account at about 2 months) matches local (about 0.19 s per account at 3 months), so these dates hold for production too.
- **With the targeted fix:** growth is about 0.35–0.5 s a year for three accounts, so the 4-second warning is roughly 8–10 years away.

#### 3. The options compared

| | (a) The check from pg_cron, as `postgres` | (b) A longer timeout for the nightly's role | (c) Incremental reconcile | (d) The targeted fix (§1) |
|---|---|---|---|---|
| **What changes** | A pg_cron job runs `reconcile_through` in the database after the evening run; the Edge Function stops calling it | `alter role service_role set statement_timeout = '60s'` | Re-check each posting once, when new or touched; keep the cheap whole-account totals daily; plus a rolling full re-check (§4) | Two per-row expressions rewritten; same full check |
| **Privilege** | Runs as `postgres` (owner, bypasses RLS). reconcile is SECURITY DEFINER already, so nothing new is reachable, but a job as the owner has no limit at all | **service_role is shared:** nightly, health and kid-login all use it. Any of them (or a leaked service key) could then run 60-second statements. Too broad. A dedicated role would need its own signed JWT: a new secret. | No change | No change |
| **Does it work here?** | Yes | **Yes, tested locally:** PostgREST applies the role's own setting when it switches to it (8 s cancel → finished in 11.4 s with 60 s on service_role; undone). Production runs PostgREST v14.18, same as recorded locally; it would still need a one-off check on production before relying on it | Yes | Yes |
| **Locks during the evening run** | reconcile takes no row locks (reads, then one job row and any alerts). A 48-second, then multi-minute, read is harmless to writers but holds a snapshot that long | Same as today, but each call can run up to 60 s inside the Edge Function's 125-second budget | Short reads | Same as today, and short |
| **Alerts and health** | reconcile still writes its job row and alerts, so the health check's "behind" and alert reporting keep working. The 4-second timing (M1) would move into SQL. Failures would show in `cron.job_run_details`, which nothing watches today | Unchanged: the nightly's result, M1's timing alert, the health check | Unchanged, plus a new "last full re-check" age to watch | Unchanged, and M1's 4-second alert stays as the early warning |
| **Fixes growth?** | **No.** Removes the cliff; 48 s at 2 years, minutes later, still growing with the square | **No.** Moves the cliff from ~10 months to ~2 years (60 s), and every call gets slower | **Yes**, but with new risks: what counts as "touched", and a second code path that must agree with the full check | **Yes**, and the check stays exactly as thorough |
| **Size** | Small, plus moving the alert/timing wiring | Tiny, but broad | Large (2–3 sessions) and subtle | Small: two blocks, each proven identical by tests and the time machine (~1 session) |

**My recommendation: (d)**, the targeted fix, in the Jan 2 batch as a money item: Moose's review, known answers, the time machine, and the outage test (which should then pass, with the slowest call well under 1 s). It keeps the full daily check, removes the growth, and changes the least. M1's one-day calls and the 4-second alert stay as the safety net. **(c) is not needed** unless a future check brings the growth back; the warning would say so years ahead. **(a) and (b)** each widen what can run for a long time, for a problem (d) removes.

#### 4. If incremental (c) is ever built: what keeps old postings from changing

- **Append-only, enforced in the database:** `transactions`, `interest_accruals`, `rates`, `settings`, `fund_prices`, `fund_splits`, `fund_price_corrections`, `parent_actions`, `cancellations`, the agreement tables, `badges` and `sell_reflections` each have a `…_no_update_delete` trigger (BEFORE UPDATE OR DELETE) and a `…_no_truncate` trigger, both calling `reject_append_only_change()`.
- **Grants:** app roles get SELECT only (`explicit_grants_test.sql` checks every table's exact grants; nobody but the owner can write directly). Every change goes through SECURITY DEFINER functions.
- **The tests that prove it:**
  - `append_only_test.sql`: as the owner, the triggers refuse UPDATE, DELETE and TRUNCATE on every append-only table. Each table's own guard is checked with every other guard switched off, so one can't hide behind a neighbour. As service_role and a signed-in user, the grants stop them before the trigger.
  - `clock_test.sql` covers settings.
- **The one sanctioned exception: "Fix a close".** `correct_fund_price` changes a stored close by setting `bigbucks.price_fix` for one statement, and writes a `fund_price_corrections` row, and adds correction lines. Its correction lines reference the original (`corrects_id`); old lines are never edited.
- **Other inputs that change after a posting:**
  - `gic_holdings.status` and `requests.status` (ordinary tables, changed only by their functions);
  - a split recorded late;
  - a reversing or correcting line added to an old one.

**So incremental needs "dirty" markers, not just "new lines":** re-check a posting when it's new, when a correction or reversal points to it, when its fund's close on its day is fixed (a new `fund_price_corrections` row), when a split is recorded for its fund after it, or when its GIC or request changes status.

**And a rolling full re-check under the limit:** each night, after the incremental pass, run the full check over one slice of history (for example one account-month per call, oldest first, repeating). The whole history is then re-checked every few weeks, with each call well under 4 seconds. Its age ("full re-check last completed …") goes into the health check. That keeps the guarantee of today's check: every old row is re-proved regularly, not just once.

#### 5. Confirmations

- **The Dec 5 list is unchanged:** main has exactly the six migrations (`20261128000000` to `20261129000000`). Block-2's nine migrations exist only on `block-2` (checked with `git ls-tree` / `git diff origin/main origin/block-2`), and nothing has been merged into main.
- **`npm run outage` is not in CI:** ci.yml runs lint, Vitest, build, `test:db` and the time machine. The outage test is run by hand, and its failing run is recorded in `docs/OUTAGE-REPORT.md`, not in a CI job.

**Dad's decision (2026-12-02): (d), for Jan 2, as a money item; (c) dropped.** His conditions:
1. Change only the check paths if possible. If the dividend speed-up can't avoid the posting path, known-answer tests prove the new calculation equals the old to the cent for every dividend already posted (production's, from a local copy, and the 2-year outage history), plus edge cases: mid-quarter buys and sells, splits, a fixed close, weekend and holiday days, Apr 1.
2. An equivalence test: old and new reconcile side by side on many seeded histories, plus one planted mistake of every kind the check detects; both must report identical problems.
3. The old functions stay recoverable; `rollback:check` passes.
4. Gates: `npm run outage` passes at 2 years (one day's reconcile well under 4 s), the time machine 20 of 20, the full suites, CI green.
5. Check whether any money-posting function has the same per-line pattern, and report its timings at 1 and 2 years.

**Built on block-2 (Dec 2–3), tests first** (`20261204000000_reconcile_linear.sql`):

1. **Only the check paths changed.** The dividend check uses its own copy, `dividend_unit_days_check`, with the day's boundary worked out once per day. `dividend_unit_days`, which posts dividends, is byte for byte as committed (a fingerprint in `reconcile_linear_test.sql`). The daily-interest check uses running totals. Everything else in `reconcile_account_core` is word for word.
2. **Equivalence, `npm run reconcile:equivalence`: PASS, 57 of 57** (`docs/RECONCILE-EQUIVALENCE.md`):
   - **8 seeded histories** of about 8 months, 3 kids each, 4 of them with a "Fix a close": old and new checks identical, both clean, on 25 days × 3 accounts each.
   - **The check's unit-days copy** equals the posting calculation for every quarter, account and fund, at the end and at each dividend's own posting time.
   - **One planted mistake of every kind the check reports** (accrual ×5, posting ×4, negative, fund_cost, held ×2, app_figures, gic, missed ×2, duplicate, expiry, and worth along the way), on 2 histories: identical problems, and the right kind each time.
   - **The two-year history:** identical and clean.
   - **Edge cases** (`reconcile_linear_test.sql`): mid-quarter buys and a sale, a split inside a quarter, a close fix before and after it was posted, quarters ending on weekends and around Christmas, Apr 1 at midnight, and extra units from a day.
3. **The old check stays recoverable:** `reconcile_account_core_previous` (owner only) is the committed body byte for byte. `supabase/rollback/reconcile_previous.sql` swaps the names back, and `reconcile_rollback_test.sql` proves it works.
4. **Gates:**
   - **`npm run outage` PASS at 2 years:** the slowest database call was **958 ms**; one day's reconcile went 40 ms → 985 ms over two years (it was 47.7 s).
   - The database suite, 2,601 of 2,601.
   - The time machine, the end-to-end suite, `rollback:check` and CI: in the report.
5. **Money-posting functions with the same per-line pattern:** only the dividend posting (`pay_quarterly_dividends` → `dividend_unit_days`, also used by "Fix a close" for dividends). It runs once a quarter, for that quarter, so it grows about in line with history, not with its square:
   - **dividends:** **331 ms at 1 year, 760 ms at 2 years** (9 dividends);
   - **daily interest:** 3.7 → 5.0 ms, already worked out once per day;
   - **monthly interest:** under 4 ms;
   - **settlement:** under 2 ms.

   It's left unchanged, as Dad preferred; at about 0.4 s a year it stays far under the limit.

**Moose's review (relayed by Dad, 2026-12-03): M1 (d) APPROVED for Jan 2**, with three tie-offs, done on block-2:
1. **The equivalence check runs in CI**, so the dividend check's copy can't drift from the posting function unnoticed: a new job, `reconcile-equivalence`, on every push, after the database tests. The full run (8 seeds) takes about 32 minutes, too long for every push, so CI runs `--seeds=2` (about 12 minutes locally, 43 of 43): every planted mistake (they're on seeds 1 and 2, all eleven kinds), a "Fix a close" (seed 1), and the copy against the posting calculation for every quarter, account and fund of both. The full 8 seeds and `--two-years` stay a local run (57 of 57 on Dec 3; the 8 seeds passed again, with no failures, on the evening of Dec 3). The script now connects to the database only, with the time machine's guards, because CI starts only the database.
2. **The renamed old check has no grants** for anon, authenticated or service_role (`{postgres=X/postgres}`, owner only). `reconcile_linear_test.sql` checked it already; `explicit_grants_test.sql` now also checks that the reconcile check, the kept old check and both unit-days functions are owner only, and it fails if a grant is planted.
3. **The outage test's one changed expectation:** the last outage day's interest is expected to wait, as every night: `daily_interest` (`20261002110000_daily_jobs.sql`) returns "waiting: the day isn't over yet" for today, because the spec accrues the **end-of-day** balance (SPEC, Build decisions, "Interest", line 455: "every day accrues the end-of-day savings balance"). Every earlier day must have it, exactly once. No time machine or known-answer expected amount changed anywhere in block 2: the only test lines changed are wording ("finished" to "matured", "Mom or Dad", the title), counts (tables, glossary terms) and a fingerprint (the late Decline); the time machine's reference model is untouched, and its runner changed only from 5 days a call to 1.

## M2. The maturity notice says "matured"

- **What she sees:** "Your 3-month GIC **finished** and earned $0.15, so you now have $20.15. …" becomes "Your 3-month GIC **matured** and earned …", with a **?** on "matured" as on her other screens. Only future notices change; Nov 15's stays as it is. The first one she'll see on production is GIC #2 on Jan 10.
- **Database:** a new migration with `create or replace function public.mature_gics(date)`, a copy of the latest version (`20261018020000_audit_jobs.sql`) with only that one word changed. A diff against the committed version is shown in the report to prove it.
- **Tests:**
  - a known-answer pgTAP test of the whole notice for a matured GIC, written first: the word, the interest, the new total, the choose-by date;
  - every existing maturity test still passes unchanged (interest, deadline, `posting_key`);
  - MESSAGES §1 updated;
  - the time machine to the cent (nothing else changes, so its totals must match exactly).

**Moose's review: M2 APPROVED (2026-12-02).**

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

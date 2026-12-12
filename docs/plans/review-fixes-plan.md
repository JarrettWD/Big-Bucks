# Review fixes plan: the must-fix list for Jan 2 (for Dad's review)

Status: **order approved (Dec 8, Moose's answers through Dad, below).** **R1 (with the Dashboard's Cancel button), R3, R4 and R5 are built (Dec 8), and R6 (Dec 9); results under each.** Moose approved R3–R5 (Dec 9). R2's detailed plan, `docs/plans/r2-build-plan.md`, approved Dec 11; **R2 Half A and Half B built (Dec 11)**: results in PROGRESS. Written 2026-12-08 on `block-2`.

## Decisions (Dec 8, Moose's answers)

- **R1, the ledger rule:** a $0 line is allowed **only** for a sale's fund-side cost line where units still move. $0 stays refused everywhere else, with tests for both. Compare this with simply leaving the line out, and recommend one before building.
- **R1, same-fund waiting:** approved.
- **R1, dividend waits while a trade is stuck:** approved, but it must post later with the correct units (late, never lost), with a test for that.
- **R1, "Cancel this trade":** approved. Parent only, releases any hold, and she gets a notice.
- **R2:** if time is short, ship the refusal and type-twice first; the correction path can follow after launch.
- **R4:** 15 minutes, then 1 hour at most, never 24 hours. The escalation resets after a successful sign-in. Plus the parent Unlock.
- **R5:** hide **all** note columns, plus `changed_by` and `cancelled_by`, from kids. (Kids read their own notes, such as Dad's reasons and Fix-a-mistake notes, only through SECURITY DEFINER functions such as `my_activity`, so what she sees in the app doesn't change. The end-to-end run proves it.)
- **Order R1 → R3 → R2 → R4 → R5 → R6:** approved.
- **Answered later the same day (Moose, Dec 8):**
  - **R1:** the $0 line, as recommended, with the waiting dividend retrying the stuck trade. Over a quarter-end, all funds' later trades wait; that's accepted for launch, and Fable 3.3 stays on the after-launch list.
  - **R5:**
    - `market_holidays.name` stays visible, and Record a market closure gets the hint "The girls can see this."
    - `agreement_signatures.signed_by` stays visible.
  - **R3:** the dashboard alert that evening plus the next morning's email is enough. No new path out of the database.
  - **T1:** relabel reconcile's "posted twice" section, and add a test that the unique rule exists.
  - **Fable's test 7:** write it now, marked "to do".
  - **R4:** a right PIN also resets the day's count of wrong PINs.
  - **Schedule:** built during the trip, at an easy pace.
  - **Release gate for R1** (a money change): the known-answer tests, all 81 R1 checks, every other database test, `npm test` and the time machine 20 of 20 before it's pushed. A report before R3 starts.

Source: two read-only reviews of `block-2` at `11e187c`, in Dad's "Big Bucks review" folder: `fable-review.md` (Haiku) and `fable-review-2.md` (Fable, the authoritative one). Moose merged them into six must-fix items. I checked every finding below against the code myself; file and line references are to `block-2`.

Names: the reviews' "M1", "S1" and so on collide with block 2's own M1–M4 and S1–S6, so this plan numbers its items **R1–R6** and gives the review's name in brackets.

**How each item is built** (same as block 2): tests first, and each new test must **fail on today's code** before the fix is written (I'll show the failing run). New migrations only, never an edit to a committed one. Every new table or function restates its grants, and new tables get rows in `explicit_grants_test.sql`. Each item ends with `supabase test db`, `npm test`, and for screens a check at 360 px, tablet and desktop. Money items also pass `npm run timemachine` locally (and `reconcile:equivalence` where reconcile is touched) before they're called done. Each item gets Dad's diff review before it merges.

**Production, until R1 ships:** no Sell on the test kid in production (Dad's rule). Nothing in this plan touches production before the Jan 2 session.

---

## Summary

| # | Item | Money change? | Estimate (sessions) |
|---|---|---|---|
| R1 | A sale of units that cost $0 stops every trade (Fable 3.1, plus M3) | **Yes** | 1½ |
| R2 | Fixing a close a second time (M1) | **Yes** | 2 |
| R3 | An alert the same evening when a nightly job fails (Fable 3.2) | Nightly job path; no amount changes, but the time machine runs | ½ |
| R4 | A parent "Unlock" for a locked kid login, and shorter locks (S1) | No (security) | 1 |
| R5 | Kids can read Dad's notes and "who changed it" (S3) | No (permissions) | ½, after Dad decides |
| R6 | Tests: T1, T2, and Fable's eight | No code change; T2 adds known-answer money tests | 1 |
| | **Total** | | **about 6½** |

Suggested order: **R1 → R3 → R2 → R4 → R5 → R6.** R1 and R3 together mean the worst failure can't happen, and if anything else fails, Dad hears that evening. Fable's tests land inside the items they prove (see R6).

**If time runs short before the Dec 31 merge:** R2 can ship in two halves. The first half is the plain-words refusal plus typing the close twice (about ½ session). The second half, the revision path, would move to after launch. Until it ships, a second fix to a different value is refused in plain words rather than with a database error.

---

## R1. A sale of units that cost $0 stops every trade (Fable 3.1; M3 upgraded) — money

**Confirmed in the code.**
- `tx_sign` (`20261002010000_core_tables.sql:249`): a `transfer_out` must have `amount_cents < 0`.
- `settle_trades` (latest: `20261019010000_audit2_prices.sql`): a sale's fund-side line carries the cost leaving the fund, `v_cost_out`. When the units being sold cost 0 cents in total, `v_cost_out` is 0. The line is refused, and the error undoes the whole night's settlement for both kids. The request stays pending, so it fails again every night.
- Units at $0 cost come from Fix a close (`20261114000000_fix_dividends.sql:411-414`: extra units are posted at 0 cents). They also come from a sale by amount that leaves a crumb whose share of the cost rounds away (Fable's scenario B).
- Today no one can cancel a pending trade: kids can't (version 2 idea, SPEC line 427), and approve/decline refuse trades.

**Tests first** (all fail today):
1. Fix a close adds units to a holding she had sold out; she taps Sell all; settlement posts the sale (fund line 0 cents, −units; savings line = units × close rounded up). Known answer worked out by hand in the test.
2. A sale by amount that leaves a crumb whose cost is 0, then a sale of the crumb. Known answers for both.
3. One night, two requests: a bad one and a good one (the bad one is a buy whose savings were planted short, the "short buy" from M3). The good one settles; the bad one stays pending, is recorded as stuck, and raises one alert.
4. The same night run again: no second alert, no second record, and the good trade isn't posted twice.
5. Dad cancels the stuck request: her hold is released, she's told why (his reason), and it's in the parent log. Cancelling a request that isn't stuck is refused.
6. Average cost after the zero-cost sale: her remaining cost and units still add up (reconcile passes).

**The fix:**
1. **The ledger rule** (new migration): a fund-side `transfer_out` with units may carry 0 cents. The rule becomes `amount_cents <= 0 and units < 0` when units are present, and stays `amount_cents < 0` when they aren't (money lines). Every existing row already passes the new rule. It's a rule change on the ledger, which is why I'm asking rather than assuming. **The other way** would be to give Fix-a-close units a 1-cent cost. That would invent a cost she never paid, so I don't recommend it.
2. **Each request settles in its own protected block** (a savepoint per request). If one fails:
   - it's recorded in a new parent-only, append-only table, `trade_failures`, with the request, the day, and the database's error text;
   - one `trade_failed` alert goes up per request, naming the kid, the fund and the reason in plain words (quiet for the test kid, like other alerts);
   - the request stays pending;
   - every other request still settles.
3. **Two guards so a stuck request can't cause a wrong amount later:**
   - **A later request by the same kid in the same fund waits behind the stuck one.** Her trades in one fund settle in order, because her average cost depends on the order. Other funds and the other kid carry on. (Decision for Dad, question 1.)
   - **That fund's quarterly dividend waits while a stuck request in it is open.** Otherwise she'd be paid a dividend on units she had already sold at an earlier close. This uses the existing "waiting" path: the dividend posts late with late interest once the request is settled or cancelled. A stuck request on a quarter's last day is rare, and the alert gives Dad days to act.
4. **Dad can cancel a stuck request:** `cancel_stuck_trade(request, reason)`. It's parent-only with MFA, logged in `parent_actions`, and refused unless the request is pending *and* recorded in `trade_failures`. It marks the request declined with his reason, which releases the hold, and tells her: "Your sale couldn't go through, so Dad cancelled it: <reason>. Nothing was taken." On the Dashboard, the alert gets a **Cancel this trade** button (Dad types the reason).
5. **The time machine and the reference model** get a Fix a close followed by a Sell all, so zero-cost sales are compared to the cent every run.

### R1 built (Dec 8): database side

- **Migrations:**
  - `20261209000000_trade_failed_kind.sql`: the new alert kind, in its own file.
  - `20261209000100_stuck_trades.sql`:
    - the ledger rule;
    - `trade_failures` (parent only, append-only);
    - `settle_trades` with one protected block per request;
    - the dividend's wait and retry;
    - `cancel_stuck_trade`, plus its entry in the parent log's allowed actions;
    - the pre-launch reset clears `trade_failures`.
- **Results:**
  - The R1 checks: 83 of 83. That's the 81 written first, all of which ran today: 35 failed, the rest passed. Plus 2 reconcile checks added with the fix, one per $0-cost file.
  - Every database test: 66 files, 2,686 checks, all passing.
  - `npm test`: 501 of 501.
  - The time machine: 20 of 20 (161 s).
- **Guard tests updated for the new table and action:** `explicit_grants_test`, `schema_test`, `append_only_test`, `rls_test` (one new check: a kid can't see stuck-trade records, even her own), `parent_approvals_test` and `stage5_backups_test` (the reset now clears 20 tables).
- **A small tightening:** a request waiting for a missing close now also holds back her later requests in the same fund, so her trades in a fund always settle in order.
- **Not done yet, still part of R1:**
  - ~~The Dashboard's **Cancel this trade** button.~~ **Built Dec 8** (`20261209000200_dashboard_stuck_trade.sql` passes each stuck-trade alert's request number to the Dashboard). The stuck trade's alert shows the kid, the fund and the reason. **Cancel this trade** opens a confirm: Dad types a reason (she sees it), then confirms. The authenticator is the parent sign-in's own step (the database refuses without it); there's no second code prompt, the same as every other parent action. End-to-end test `e2e/stuckTrade.spec.ts`: her notice has the reason, the hold is released, the alert is cleared, and there's one parent log row. It fits at small phone, tablet and desktop. A cancelled trade's alert clears the same way a settled one does: both set `resolved_at` (`stuck_trade_test`, Apr 4 settled and Apr 5 cancelled).
  - The time machine's Fix-a-close + Sell-all scenario: **moved to R2, step 7** (Dad, Dec 8).

### R1 decision for Dad: a $0 line, or leave the line out? (Dec 8)

**Recommendation: the $0 line, allowed only in exactly one shape.** That shape is a `transfer_out` on the fund side (`stock`), with units leaving (`units < 0`), belonging to a trade (`request_id` set) under that trade's own fund key (`posting_key = 'trade:<request>:fund'`). Every other $0 line stays refused, with tests for each.

Why not leave the line out:
- **That line is where the units leave.** A sale's fund-side line carries both the units going out and their cost. Leave it out and the units never leave her holding. She'd still "own" them after being paid for them, could sell them again, and would be paid twice.
- **To leave it out safely, the units would need another kind of line.** Every reader would have to learn it: her balance, units, average cost, statements, gains, dividend unit-days, reconcile, the backup and the time machine's model.
- **The $0 line needs no reader to change.** Every reader already sums amounts and units. I checked every place that tests for an amount below or not equal to zero, and none looks at a sale's fund line.
- **Her money is the same either way.** Proceeds come from the savings-side line (units × close, rounded up), not from the cost line.

The rule can't be written "units still move" alone. The trade key is what stops a $0 line from being used anywhere else, for example as a quiet way to remove units outside a trade.

**Found while writing the tests: a waiting dividend must retry the stuck trade.**
- The nightly chain does each day's fund work in order and stays on the first day that isn't done.
- If the dividend day waits for a stuck trade, the chain stays on that day, so no later settle run ever happens to give the stuck trade another try. It would wait forever.
- So while a dividend waits, it first retries settling that day's due trades (a stuck one included, still in order). Once the trade settles or Dad cancels it, the dividend posts that same run, late, with late interest.
- **The cost:** in the rare case of a trade stuck over a quarter-end, all funds' later trades wait until it's resolved, not just that fund's. The chain's "fund work is blocked" flag is shared by the three funds (Fable 3.3, on the after-launch list). Everywhere else, one stuck trade blocks only her later trades in the same fund.

**Files:** two new migrations (the alert kind must be added in its own file before it can be used), `supabase/tests/zero_cost_sale_test.sql`, `supabase/tests/zero_cost_crumb_test.sql`, `supabase/tests/stuck_trade_test.sql`, `src/parent/dashboard` (the button), `scripts/timemachine/`, `explicit_grants_test.sql`.

---

## R2. Fixing a close a second time (M1) — money

**Confirmed in the code** (`20261114000000_fix_dividends.sql`):
- **Each fix is worked out against the original trade only.** `close_fix_adjustments` never looks at what an earlier fix already posted (line 209, and the same for sales and dividends).
- **The key never changes from one fix to the next** (`fix:close:<fund>:<date>:<request>`, lines 404-406). So a second fix to a different value hits the unique rule, and Dad sees a raw "duplicate key" error. The wrong close stays stored.
- **A second fix that comes out "no change" succeeds,** and she keeps the first fix's extra. That part is by design ("can only add, never take away").

**Tests first** (all fail today):
1. Fable's example: stored $10.00, true $9.00, a $100.00 buy. Dad fixes it to $9.90, then to $9.00. The second fix posts only the missing difference, so she ends with exactly 11.11111112 units. Known answer.
2. The same for a sale by amount (units and money; the money must not be paid twice), for a Sell all, and for a quarter's dividend.
3. A second fix that would *take away* (back toward the old close) posts nothing and says so in plain words.
4. The close typed twice: a mismatch is refused in plain words, and nothing is stored.
5. Any unexpected database refusal inside a fix comes back to Dad in plain words, never as raw "duplicate key" text.

**The fix:**
1. **Revisions:** each fix of a close that changes its value is revision 1, 2, 3… Revision 1 keeps today's keys, so fixes already made stay valid. Later revisions add `:r2`, `:r3` to every key.
2. **Deltas:**
   - A new parent-only, append-only table, `close_fix_lines`, records exactly what each revision gave each kid: units, missing money, its interest, and the dividends and their interest.
   - The migration fills it in for fixes already made, from the numbers stored in the parent log (`parent_actions.details.adjustments`).
   - A new fix works out what she should have at the new close (as today), subtracts everything earlier revisions gave, and posts only a positive difference. Each piece is rounded up on its own.
   - Interest on newly added money counts from the trade day, the same as today. Dividends on newly added units go through `close_fix_dividends`, with the difference in units.
3. **The kid-favouring rules are unchanged:** a fix only adds, never takes back. A re-fix toward the old value posts nothing and says: "An earlier fix already gave her more than this one would. A fix can only add, so nothing changes. If the earlier fix was a mistake, ask Buck."
4. **Type it twice:** `correct_fund_price` gains a "close again" argument, the way `correct_savings` does for amounts. Fix a close gets a second box, "Type the close again". The old function is dropped, so nothing can skip the check.
5. **Plain words:** the fix catches the unique-key error and any other unexpected one, and refuses with "This fix couldn't be saved. Nothing changed. Ask Buck." plus the fund and day.
6. **The preview** shows each kid's difference ("adds 1.01010101 more units") and says which revision this is.
7. **The time machine** learns Fix a close (moved here from R1, Dad, Dec 8). Its reference model gets the fix rules: units added at no cost, missing money and its interest, and the dividends the added units would have earned. Then the simulated year gets a fix of a close that a buy settled at, followed by a **Sell all of those $0-cost units** (R1's case), and then a second fix of the same close. Reconcile already counts every `fix:close:%` units line from its trade's time, so revision keys need no change there; I'll prove that with `reconcile:equivalence`.

**Not changed:** fixing the wrong day's close down still lets her keep the extra (Fable's "costs Dad" case). That's by design, and typing the close twice makes the slip less likely. If Dad wants a way to take it back, that's a separate decision.

**Files:** new migrations, `supabase/tests/close_refix_test.sql`, `src/parent/fix` (second box, preview wording), `e2e/fix.spec.ts`, `scripts/timemachine/`, `explicit_grants_test.sql`.

---

## R3. An alert the same evening when a nightly job fails (Fable 3.2)

**Confirmed in the code:** `run_daily` (`20261018020000_audit_jobs.sql`, around line 707) catches a failed job and writes `'failed'` and the error into `job_runs`, and nothing more. The `job_failed` alert kind exists, but nothing ever raises one. Today Dad learns of a failure only from the next morning's health check, and without the reason.

**Tests first** (fail today):
1. Force a job to fail (a planted failure in a test-only function). One `job_failed` alert goes up, naming the job, the day and the error in plain words.
2. The next half-hourly call fails the same way: still one alert, not one per call.
3. When the job later succeeds for that day, the alert settles itself.
4. A failure inside a preview raises nothing (previews roll back anyway; the test pins it).

**The fix:**
- When `run_daily` records `'failed'`, it raises one open `job_failed` alert per job and day, with the reason: "Last night's settle job failed for Dec 14: <reason in plain words>. Trades for that day wait until it's fixed."
- The reconcile run gets the same treatment.
- Each alert settles itself on the next `'ok'` for that job and day.

**What "that evening" means:** the alert is on Dad's dashboard minutes after the failure. Email still comes from the morning health check, as now, though with the reason now in it. A same-evening *email* would need a new path out, so I've left it out (question 4).

**Money:** no amount changes. `run_daily` is the nightly jobs, though, so the time machine runs (CLAUDE.md).

### R3 built (Dec 8)

- **Migration** `20261209000300_job_failed_alerts.sql`:
  - When `run_daily` records a failed job, it raises one open `job_failed` alert per job and day. The alert is in plain words, with the reason and what waits. For example: "The nightly trade settling job failed for Dec 14: <reason>. Trades for that day, and fund work after it, wait until it's fixed. It tries again on every nightly run; ask Buck if it keeps failing."
  - The alert settles itself on the next `ok` for that job and day.
  - Previews raise nothing.
  - **The reconcile run:** a crash is now caught. It raises the same alert, writes no row (so the next call checks that day again) and returns `failed` instead of an error. Both versions of `reconcile_through` get this.
- **The morning email:** no change was needed. The health check already lists every open alert's words, so the reason reaches the email.
- **Tests first:** `job_failed_alert_test.sql`, 19 checks. On the code before the fix, 11 failed; now all 19 pass.
- **Results:** database 2,705 of 2,705, `npm test` 501 of 501, time machine 20 of 20 (162 s), end-to-end 136 of 136.

---

## R4. A parent "Unlock", and shorter locks (S1) — not money

**Confirmed in the code** (`20261020000000_audit3.sql`):
- **Lock lengths** (`login_lock_length`): 15 minutes, then 1 hour, then 24 hours for any further lock within 7 days.
- **Who gets locked:** 5 wrong PINs in a row lock one device; 20 in a day lock her username everywhere.
- **The only unlock** is a PIN reset (`clear_kid_lockouts` is called only from the PIN-setting functions).

**Tests first** (fail today):
1. 60 wrong PINs, then Dad's Unlock: she can sign in with her **same** PIN, the lock alert is settled, and the parent log has one row.
2. Unlock by a kid, or by a parent without MFA, is refused.
3. The new lock lengths (below), with known times, including that a lock from 3 days ago no longer escalates.

**The fix:**
1. **Unlock:** `unlock_kid_login(account)`. It's parent-only with MFA and logged, and it lifts every lock on her username without touching her PIN or sessions (it reuses `clear_kid_lockouts`). Settings → Logins gets **Unlock {name}** next to "Reset {name}'s PIN", shown while she's locked. It needs a plain confirm, no code to type.
2. **Proposed lock lengths, suited to siblings** (Dad decides; SPEC line 517 changes to match):

   | | Today | Proposed |
   |---|---|---|
   | One device (5 wrong in a row) | 15 min → 1 h → 24 h, within 7 days | 15 min, then 1 h for another within 24 hours; never longer |
   | Her username, all devices (20 wrong in a day) | 15 min → 1 h → 24 h, within 7 days | 15 min, then 1 h for another within 24 hours; never longer |
   | Escalation looks back | 7 days | 24 hours |
   | Dad's alert | one open lockout alert | same, plus the alert says "second lock today" when it repeats |

   **Why this suits siblings:** a sister typing wrong PINs on the shared tablet locks only that tablet for that username, for 15 minutes. The kid locked out can still sign in on her own phone. Even a determined guesser is held to about 20 guesses an hour, at most about 480 a day, against a million possible 6-digit PINs (on average years of guessing). Every lock tells Dad that day, and he can Unlock at once.
3. **Kept as is:** a right PIN typed during a lock is still refused, every failure looks the same and takes 1.5 s, and wrong reset codes count as wrong PINs.

### R4 built (Dec 8)

- **Migration** `20261209000400_login_unlock.sql`:
  - **Lock lengths:** 15 minutes, then 1 hour for another of the same kind within 24 hours; never longer.
  - **Starting over:** the escalation starts over after a successful sign-in, and a right PIN also starts over the day's count of 20. Both count by the order of attempts, not their times: two attempts can share a moment, and with a still test clock they always do.
  - **The alert** adds "It's the second lock today." when the lock is an hour.
  - **`unlock_kid_login`:** parent with MFA, logged, refused in plain words if she isn't locked. It reuses `clear_kid_lockouts`, so her PIN and sessions are untouched and her lockout alert settles.
  - **`parent_logins`** now reports `locked`.
- **Screen:** Settings → Logins shows "Locked out after too many wrong PINs." and **Unlock {name}** while she's locked, with a plain confirm. No code to type: the authenticator code entered at parent sign-in covers it, like every parent action.
- **No `kid-login` redeploy is needed:** the Edge Function is unchanged.
- **Tests first:**
  - `login_unlock_test.sql`, 26 checks. On the code before the fix, 16 failed: exactly the new rules. The 10 checks of rules that stay the same passed.
  - End-to-end `settings.spec.ts`: Dad unlocks a girl who locked herself out. She uses 5 wrong PINs in the app, Dad unlocks her, then her same PIN signs her in on the same device. A throwaway test kid "Unlock Test" was added to `e2e-setup.ts`.
- **Old checks updated to the new rules:** `audit_second_test` (a third lock is an hour; a right PIN starts the day's count over) and `audit_third_test` (no 24-hour locks; it looks back 24 hours, not a week). The SPEC lockout paragraph was updated to match.
- **Results:** database 2,731 of 2,731, `npm test` 501 of 501, end-to-end 137 of 137. It fits at small phone, tablet and desktop. No time machine: R4 moves no money.

---

## R5. Kids can read Dad's notes and "who changed it" (S3) — not money

**Confirmed in the code.** Any signed-in kid can read these by calling the database directly. The app never shows them and never reads these tables directly (it goes through database functions). I checked every table a kid can read (the RLS policies in the local database) for free text and "who" columns.

**Part 1, no decision needed: close the "who" columns.** Kids lose read access to these columns (column-level grants; Dad's screens read them through parent functions, which are unaffected):
- `settings.changed_by`
- `cancellations.cancelled_by`
- `rates.created_by` (same kind)

**Part 2, Dad decides which notes stay visible.** Every note field a kid can read today:

| Field | Who writes it, and what Dad's screen calls it | Rows a kid can read | Example (seed or label, no real data) | Already reaches her another way? | My suggestion |
|---|---|---|---|---|---|
| `settings.note` | Dad, Settings. For most settings the box says **"Note for your records (optional; the girls don't see it)"**; for the deposit cap and dividend yields it says "Note to the girls" | every setting except the two local-only ones | "Starting cap: $1,000 in net deposits per kid."; "Starting rate: the Bank of Canada's 2% target." | yes: kid-facing notes are copied into her notice | **hide from kids.** This is a real mismatch: the screen promises "the girls don't see it" |
| `rates.note` | Dad, Settings → rates: "Note to the girls (optional), like 'The Bank of Canada cut rates'" | every rate | "Starting rate."; "The Bank of Canada cut rates" | yes: copied into her rate notice | hide (nothing lost) |
| `cancellations.note` | Dad, cancelling a planned change: "Note to the girls (optional)" | every cancellation | "Changed my mind: the old rate stays." (made-up) | yes: copied into her notice | hide (nothing lost) |
| `market_holidays.name` (Dad's closure or early close) | Dad, Record a closure: "Why" | every holiday row | "National day of mourning" (made-up) | yes: her trade notice says the trade moved | keep (exchange holidays share this column) |
| `requests.parent_note` | Dad, Approvals: "Reason (Robin sees this)" / "Note to Robin" | her own requests only | "Let's wait until after your birthday." (made-up) | this *is* how she sees it | keep |
| `questions.parent_reply` | Dad, answering "Something looks wrong?" | her own only | "You're right, I fixed it." (made-up) | this *is* how she sees it | keep |
| `transactions.note` (Fix a mistake) | Dad: "Note she will read (required)" | her own only | "The $5.00 deposit was really $50.00." (made-up) | this *is* how she sees it | keep |
| `agreement_signatures.signed_by` | the system, when Dad countersigns her agreement | her own only | an id, not text | no | hide with the "who" columns? (question 3) |

`fund_price_corrections.note` (Fix a close's "where the right close comes from") is already parent-only.

**The fix, once Dad decides:** one migration with column-level grants, tests in `rls_test.sql` that a kid's direct read of each hidden column is refused while the parent's screens still work, and SPEC's "Build decisions" records which notes are kid-visible and why.

### R5 built (Dec 8)

- **Migration** `20261209000500_hidden_columns.sql`: on six tables, signed-in callers' table-level SELECT becomes a column list without these nine columns:
  - `settings.note`, `settings.changed_by`
  - `rates.note`, `rates.created_by`
  - `cancellations.note`, `cancellations.cancelled_by`
  - `requests.parent_note`
  - `questions.parent_reply`
  - `transactions.note`

  `market_holidays.name` and `agreement_signatures.signed_by` stay visible (Moose). `service_role` and `backup_reader` keep every column. Parents use the same signed-in role, but Dad's screens read through parent functions, so nothing changes for him.
- **Record a market closure** now says "The girls can see this." under "Why".
- **Tests first:**
  - `hidden_columns_test.sql`, 19 checks, its own file rather than `rls_test.sql`. On the code before the fix, 10 failed: the 9 columns, plus the exact-grants check.
  - A Vitest check for the hint, which failed first.
- **Also updated:** `explicit_grants_test` (the six table-level rows for `authenticated` are now column lists, checked in the new file) and SPEC's Build decisions.
- **Results:** database 2,750 of 2,750, `npm test` 502 of 502, end-to-end 137 of 137. The end-to-end run proves nothing the girls or Dad see in the app changed. No time machine: R5 moves no money.

---

## R6. Tests: T1, T2, and Fable's eight — no code change

**T1, tests that can't fail:**
- `close_fix_test.sql:298-299` ("no posting key twice") is replaced by two checks that can fail: the unique rule on `transactions.posting_key` exists, and inserting a duplicate key is refused.
- **Reconcile's section 7** (`20261204000000_reconcile_linear.sql:623-631`) is in the reconcile code, not a test. I'd leave it in place, relabelled "a second look: can't fire while the unique rule stands", because removing it changes reconcile for no gain and would need the equivalence check re-run. The new constraint test is what earns the comfort. (Question 5.)

**T2, direct known-answer tests** (CLAUDE.md rule 9), in a new `rounding_helpers_test.sql`:
- `round_down_units` and `round_up_units` at the 8th decimal (exact, just over, just under);
- `ceil_div` with negatives and exact divisions;
- `gic_interest_cents` for each term, including a leap year;
- `late_interest_exact` across a rate change;
- `close_fix_adjustments` called directly (buy, sale by amount, sell all, dividend, no change).

**`kid-login`:** move its pure parts (reading the address, the PIN checks, the answer for each case) into `_shared/kid_login.ts`, like `lib.ts`, and give them Vitest tests for the 409 / 400 / 503 and lock branches. The Edge Function itself changes only by importing them. Any change to a deployed function means a redeploy on Jan 2, so this joins the nightly v6 deploy, with the sha256 recorded.

**Fable's eight tests, and where each lands:**

| Fable's test | Lands in |
|---|---|
| 1. Sell all after a Fix a close | R1 test 1 |
| 2. A $0-cost crumb | R1 test 2 |
| 3. One bad request, one good | R1 test 3 |
| 4. Fix the same close twice | R2 test 1 |
| 5. A forced job failure raises an alert | R3 test 1 |
| 6. 60 wrong PINs, then Unlock | R4 test 1 |
| 7. Reconcile reports a missed dividend | **question 6:** its fix (Fable 3.4) is on the after-launch list |
| 8. Replace the tests that can't fail | T1 above |

### R6 built (Dec 9)

Tests only, plus kid-login's logic moved into a shared file, as planned. No money logic changed.

- **T1:**
  - `close_fix_test`'s "no posting key twice" (which couldn't fail) is replaced by two checks that can: the unique rule on `transactions.posting_key` exists, and a second line with a used key is refused (`23505`).
  - Reconcile's section 7 is relabelled "a second look: it can't fire while the unique rule on posting_key stands" (`20261209000600_reconcile_label.sql`). The function is copied word for word; the stored function before and after differs in that comment line only (checked with `pg_get_functiondef`), and its permissions are unchanged.
  - The label check in `reconcile_gaps_test.sql` failed before the migration.
- **T2:**
  - `rounding_helpers_test.sql`: 53 known answers, all worked out by hand, for:
    - the unit rounding helpers at the 8th decimal;
    - `ceil_div`;
    - GIC interest for all six terms, and breaking a GIC across Feb 29;
    - late interest across a rate change and a leap year;
    - `close_fix_adjustments` called directly (a buy, a sale by amount, a sale of everything, a dividend, no change).

    Every known answer passed the first time: no money bug found.
  - **One latent finding, marked "to do", not fixed:** `ceil_div` rounds the wrong way when the divisor is negative (7 ÷ −2 gives −2, not −3). No caller passes a negative divisor (every one divides by 4 × days × den), so no amount is affected. Two to-do checks record it; a guard is Dad's call.
- **kid-login:**
  - Its logic moved to `supabase/functions/_shared/kid_login.ts`. `kid-login/index.ts` now only connects it to the database and Supabase Auth.
  - `kid_login.test.ts` has 20 Vitest tests covering every answer: 200, 401, 400 (twice), 405, 409, 423 (twice), 500 (five ways) and 503 (twice), plus the address helper.
  - Breaking two rules on purpose made 4 tests fail.
  - The stale header comment about 24-hour locks is gone.
  - **This changes a deployed function, so `kid-login` joins the Jan 2 redeploy, with its sha256 recorded.**
- **Fable's eight:** 1–3 in R1, 5 in R3, 6 in R4 (`login_unlock_test`: 60 tries, then Unlock), 8 is T1. Test 4 waits for R2 (its test 1). **Test 7** is in `reconcile_gaps_test.sql`, marked "to do" (Fable 3.4, after launch). It runs and fails as expected without failing the suite.
- **Results:** database 2,806 of 2,806 (two to-do checks fail as expected), Vitest 522 of 522, end-to-end 137 of 137.
- **R2's detailed build plan:** `docs/plans/r2-build-plan.md` (no code).

---

## Fable's review 3 (Dec 12): Moose's triage, built on `block-2`

Each new test failed before its fix (gaps 3–5 are new coverage, so they passed from the start).
- **F1:** `acknowledge_alert` refuses a stuck trade's open alert while its request is pending: "This trade is still waiting. Cancel the trade or let it settle first." The end-to-end test `e2e/stuckTrade.spec.ts` clicks Acknowledge, sees the words, and the alert and Cancel stay (failed without the fix).
- **F2:** the $0 rule (`tx_sign`) needs the trade's own key: `posting_key is not distinct from 'trade:<id>:fund'` (a null key passed before).
- **F3:** `settle_trades` lets a deadlock (40P01), a serialization failure (40001) or a lock timeout (55P03) fail the run; nothing goes in `trade_failures` and no alert is raised; the next run settles it at its own close.
- **F4:** `record_stuck_trade` updates its open alert's message and details when the reason changes; `cancel_stuck_trade` logs the latest reason.
- **F5 (money):** confirmed by a known-answer test (two fixes of two closes in a quarter gave 462¢, one correct history gives 475¢, in either order) and fixed with `close_fix_dividend_gap` and the new table `close_fix_dividend_parts` (migration `20261212000100`). The time machine's model does the same; 20 of 20.
- **F6:** the split refusal has its own code (`BB001`), and only that code passes through `correct_fund_price` in its own words.
- **F7:** the unused `v_rev` removed; B2's wording in `r2-build-plan.md`; the `$0` rule tests use the trade's own key.
- **Tests:** `stuck_trade_fixes_test.sql` (F1, F3, F4), `zero_cost_sale_test.sql` (F2), `close_fix_two_closes_test.sql` (F5, gap 3, the backfill), `close_refix_test.sql` (F6, gaps 4 and 5).
- **Migrations for Jan 2:** `20261212000100_close_fix_dividend_parts.sql`, `20261212000200_stuck_trade_fixes.sql`. Dry-run the parts backfill on the production copy along with D3's.

## Rejected: no work (evidence)

**M2, "reconcile checks each day once, before fund work is done." Rejected.**
- The facts are right: `reconcile_through` moves forward one day at a time (`20261113000000_price_confirm.sql:306-345`), and a late trade can post onto a day already checked.
- The harm isn't real. Each day's check re-reads the **whole ledger up to the end of that day**, not just that day's lines. `reconcile_linear` sets `v_end := edmonton_start(p_date + 1)` (`20261204000000_reconcile_linear.sql:87`), and every section sums from the beginning with `effective_at < v_end` (13 places, for example lines 127, 129, 136, 147).
- So a trade that lands late on March 3 is checked by the March 4 run and every run after it. Nothing escapes.
- The real, smaller gap (no "missed dividend" check) is Fable 3.4, on the after-launch list.

**S2, "the caller can fake its address to dodge the device lock." Rejected.**
- It was tested on production with Dad's OK (`docs/PROGRESS.md:1541-1544`, RUNBOOK step 13). A faked `cf-connecting-ip` was refused by Cloudflare at the door (403). Faked `x-real-ip` and `X-Forwarded-For` reached the login, but the device code was the same on all three rows: pass.
- Even if it could be faked, the username-wide limit (20 a day) still applies.
- `kid-login/index.ts:51-56` stays as is.

---

## After launch (to add to `stage-12-plan.md`, section 8, once Dad approves)

- **S4:** made-up usernames fill `login_attempts`. Record unknown usernames under one shared bucket per device.
- **N1:** a failed core job doesn't hold back the rest of that day's core chain. Hold it back, as the job table says (`audit_jobs.sql:644-720`).
- **Fable's three smaller findings:**
  - **3.3:** one fund's missing close holds back every fund. At least fix the alert's wording ("its trades").
  - **3.4:** a missed dividend goes unnoticed. Fail loudly on a missing yield, and add a reconcile "missed dividend" check, plus a trade still pending long after its close.
  - **3.5:** the smaller notes: `can_read_account` with nobody signed in, the deposit cap checked at request time only, the 140-day `missing_closes` window, and `job_runs` growing while a close waits.
- **The local Edge Function container keeps stopping on its own** (Dad, Dec 8). It stopped twice on Dec 8 (exit 255, after WSL or Docker restarts), and then kid sign-in fails with "Something went wrong on our side". Today's fix is `npx supabase stop` then `npx supabase start`. Look at its restart policy, or have the test scripts check it's running first. Local only; production isn't affected.
- **A later review, medium effort,** of the inner logic of the wish list, badges, learning, graphs and backup functions (Fable section 6: only who may call them was checked).

---

## Questions for Dad

1. **R1:** while one of her requests is stuck, should her *later* trades in the *same fund* wait behind it (my suggestion: it keeps her average cost exact), or settle anyway? Other funds and her sister aren't affected either way.
2. **R1:** OK to change the ledger rule so a sale's fund-side line may carry $0 of cost (only when units leave)? It's the only change to `tx_sign` since Stage 1.
3. **R5:** which notes stay kid-visible (table above)? And hide `agreement_signatures.signed_by` too?
4. **R3:** is "on the dashboard that evening, email the next morning with the reason" enough, or do you want a same-evening email? That would need a new way out of the database, so it's a bigger change and would get its own plan.
5. **T1:** leave reconcile's "posted twice" section with a clearer label (my suggestion), or remove it?
6. **Fable's test 7** (missed dividend): write it now as a known gap, marked "to do" so it doesn't fail CI, or wait and write it with the 3.4 fix after launch?
7. **R4:** the proposed lock lengths.
8. **Schedule:** about 6½ sessions on top of block 2's remaining items before the Dec 31 merge. Start R1 as soon as the plan is approved (on the laptop during the trip is fine: it's all local), or keep to Dec 24–31?

### Still open after Dec 8

- **Q3, part:**
  - Does "all note columns" include `market_holidays.name`? For exchange holidays it's the holiday's name ("Christmas Day"); for Dad's own closures it holds his "Why".
  - Hide `agreement_signatures.signed_by` along with the other "who" columns?
- **Q4:** is the dashboard alert that evening, with the email the next morning, enough?
- **Q5:** reconcile's "posted twice" section: relabel it (suggested), or remove it?
- **Q6:** Fable's test 7 (missed dividend): write it now as a marked "to do", or with the 3.4 fix after launch?
- **Q8:** schedule: build during the trip, or keep to Dec 24–31?
- **R4 detail:** "the escalation resets after a successful sign-in": should a right PIN also reset the username-wide count of 20 wrong PINs a day? Today it doesn't (SPEC line 517), so wrong guesses from elsewhere keep counting even after she signs in.

## What Dad does by hand

1. Read this plan, answer the eight questions, and say OK (Moose reviews it too).
2. Until R1 ships: no Sell on the test kid in production.
3. Review each item's report and diff before it merges, as in block 2.
4. Jan 2: the migrations and the `kid-login` redeploy join the production session's list, with a dry run first.

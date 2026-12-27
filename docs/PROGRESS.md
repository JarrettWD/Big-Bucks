# Big Bucks — Progress log

Claude Code updates this file at the end of every stage. Newest stage at the top.

## Status

- Current stage: **stages 4 and 5 both done.** Stage 5 (2026-10-10): backups live, restore drill passed on a production backup (follow-ups in its close-out). **Stage 4 (2026-10-14):** three live price nights, Mon–Wed Oct 12–14, 2026, all as expected. Every phase 1 stage (0–8, then 4 and 5) is done. **Phase 1 is complete (2026-10-14, Dad).** Next: the solo beta (plan below). **Stage 9 (Wish List and goals) is done (2026-10-16): live in production, switched on for test accounts only; restore drill passed on a real backup with photos.** **Stage 10 (Make it yours and badges) is done (2026-10-18): live in production for test accounts only; the phone test, the restore drill (PASS) and the first night's badge check (OK after reconcile) all confirmed.** **Stage 11 (learning features) is built and tested locally (2026-10-17): every suite and the time machine (18 of 18) pass; waiting for Dad's review, then production after Stage 10's step 10.**
  - Step 1, the pre-launch audits, is done: three rounds of fixes, approved by Dad and pushed (commit 60dbd20, CI passed, 2026-10-09).
  - The plan for the rest of stage 4 is approved (Stage 4 entry below).
  - Part A is built and tested locally (2026-10-09).
  - Dad approved Part A (2026-10-09), after a mutation check of the safety guards. Pushed as commit 4b418dc; CI run 38027684395 passed (test and timemachine).
  - Part B (production setup) done 2026-10-10: project `qcjplrvbpqdvmoundipw` is live, with the app at https://jarrettwd.github.io/Big-Bucks/. Steps 1–13 were checked; the test alert reached Dad's email and the Dashboard.
  - The three follow-up fixes are live: the plain-words health check (migration pushed, `health` redeployed), the manifest `id` with no orientation lock (Deploy to GitHub Pages green), and the clipboard option. Commit `a013ea4`, CI run 38080462474 passed.
  - **Still open:**
    - ~~RUNBOOK step 14: three nights of real closes~~ Done 2026-10-14 (Stage 4 close-out).
    - ~~Installing on Dad's S26~~ Done 2026-11-01: Big Bucks now installs on Dad's S26 as a real app, not just a Chrome shortcut (Dad's check). A fresh Samsung tablet had already installed it as a proper app, so no TWA wrapper is needed (Stage 12 entry).
- Build order (changed 2026-10-03, screens first): stages 6 → 7 → 8 against the local database only, then 4 → 5 (live setup), then the solo beta. Deploy, phone install and real accounts move to after stage 4. Phase 1 is complete when stage 5 is done. See "Build order" in `docs/BUILD-PLAN.md`.
- **The girls' devices:** a Samsung Galaxy A17 phone and Samsung Galaxy tablets, all Android with Chrome. Every layout must work on both the phone and the tablets (portrait and landscape), and every stage checks both.
- Phase 1 complete: **yes (2026-10-14)**
- Solo beta started: **from Thu Oct 15, 2026** (plan above)
- Launched: no

## Solo beta plan (from 2026-10-14)

Every unticked ACCEPTANCE box in the phase 1 groups (accounts and logins, requests, savings and GICs, funds, rates, live safeguards), with how and roughly when it's proven. Dad works through it with the test kid on production. Phase 2's boxes come with Stages 9–11; the launch boxes with Stage 12. Tick each box in ACCEPTANCE.md as it's proven, with the date and evidence.

**Already proven (2026-10-14):** the three test-copy boxes (CI run #47: pgTAP 1816 of 1816, time machine 14 of 14, the RLS and append-only checks), the restore drill, Download backup, `check_time_rules()`, the test alert, real closes and history, and the health check green and red.

**Week 1 (from Thu Oct 15), with the test kid:**
- **Logs in with username and PIN:** the test kid on Dad's phone. "Each girl" is ticked at Stage 12, with their real logins.
- **Five wrong PINs lock the login for 15 minutes and alert Dad:** 5 wrong PINs, the lock message, a try after 15 minutes works. A test account's alert is quiet: it's in the Dashboard's "Test accounts" fold. Acknowledge it.
- **Dad's login requires the second factor:** already seen at every sign-in since Oct 10 (authenticator). Tick on Dad's word.
- **Deposit request held, approved, lands in savings.** Make it a few hundred dollars, so October's interest (Nov 1) has a balance to work on.
- **A declined request shows Dad's reason.**
- **A deposit over the cap is blocked with a clear message.**
- **A withdrawal waits 24 hours before Dad can approve it:** request one day, approve the next.
- **Cashing out of a GIC or fund requires moving it to savings first.**
- **"Something looks wrong?" sends Dad a question, and his reply shows in her history.**
- **An unanswered request expires after 7 days and releases the held money:** a request on Oct 15, left alone, expires at the Oct 22 nightly run.
- **Breaking a GIC early:** open a second GIC, break it a few days later: the warning, the principal back, no interest.

**Funds (from Fri Oct 16):**
- **A Friday-evening request settles Monday:** buy in each fund on Fri Oct 16 after the close; each settles at Mon Oct 19's close.
- **Only one trade per fund per day.**
- **Settlement times:** before Nov 1 they read 2:00 pm in Alberta; from Nov 1 (Toronto falls back, Alberta stays at UTC−6) 3:00 pm. A request at 2:30 pm on Mon Nov 2 settles that day.
- **A partial sell works, and proceeds land in savings:** week 2.
- **Each fund's value tracks its ETF to the cent:** after the first buys settle, Dad compares units × close with DIA, QQQ and XIC for a few days.
- **The standard note on a day a fund moves more than 2%:** whenever it happens (usually within a few weeks). If none does during the beta, the time machine covers it.
- **A quarterly dividend:** the first payment day is Mon Jan 4, 2027 (first business day of the quarter). Live if the beta (both phases) is still running then; otherwise the time machine, which already passes.

**Rates (week 2, from about Oct 19):**
- **A savings rate change:** the notice, the 7-day default, applied on its effective date (save it about Oct 19, effective about Oct 26).
  - **Oct 26 check (Dad, on production as the test kid): passed.**
    - Savings shows "Earning 1.0% a year".
    - After the nightly run, the bell has "The new savings rate is now 1.0%: It applies from today.", with no GIC tip.
    - The bell has "The 1-month GIC special at 5.0% starts today: It ends after Nov 1.", and Buy / Sell shows the special.
    - **To tick the box:** after the Oct 28 catch-up, from the Oct 29 backup: Oct 25 at 2.0%, Oct 26 and Oct 27 at 1.0% (see the skipped-night item above; Oct 26's interest is worked out on the skipped Oct 27 run). The special's switch back is due Nov 2 (box "A special switches back…").
    - **Two wording items, approved by Dad Oct 26, on branch `rate-wording`, merged into main at the production session (moved from Sat Nov 7 to Fri Nov 6; steps in "Production session Sat Nov 7" above).** Two migrations, in this order: `20261103000000_rate_help.sql`, then `20261104000000_rate_help_special.sql` (Dad, 2026-10-27: the first was already committed, so the change is a new migration; never edit a committed one, no exceptions):
      - `kid_rate_help` (read-only; known answers in `rate_help_test.sql`): the "Interest rate" **?** beside her rate adds "At 1.0% a year, every $100 earns $1 in a year." (the plain meaning of the percent) and "Your $95.00 would earn about 96¢ in a year." (her own figure, worked out like the real interest: monthly, each month rounded up, `savings_year_cents`). The Inflation **?** the same way: "At 2.0% a year, something that costs $100 now costs $102 next year." and "Your $95.00 in savings would need to grow to $96.90 to buy the same things." Both glossary entries lose their fixed 2% examples.
      - `kid_inflation`'s "in a year" figure uses the same monthly round-up, so the inflation line and the **?** agree to the cent ($183.67 at 2.0%: $187.43, was $187.38; `learning_test` updated by hand).
      - **Dad's review (2026-10-27), approved with one change, in `20261104000000_rate_help_special.sql`:** during a savings special, both year figures (the **?** and the Inflation line) use the regular rate, never the special, and the **?** says the special in words first: "Right now you're earning the special 5.0% until Nov 8, then 2.125%." `kid_rate_help` now returns the regular rate, today's rate and the special's last day. Known answers in `rate_help_test.sql` (31 checks): $95.00 during a 5.0% special over a regular 2.125% earns about $2.10 in a year (not $4.92), and the Inflation line agrees ($97.10).
      - Specials: "Last day: Nov 1." (was "It ends after Nov 1."), "Last day: {date}. Then the rate goes back to {rate}." when saved, "The special at {x} keeps going. Last day: {date}." when it hides a change, and "GICs bought during the special keep {rate} until they mature." when it ends (`send_rate_notices`, `add_rate_unlogged`; fingerprint updated in `parent_approvals_test`). Buy / Sell and the GIC choice say "Special! Last day: Nov 1".
      - At the session: merge after Dad's review, dry run (it must list exactly `20261103000000_rate_help.sql` then `20261104000000_rate_help_special.sql`), `db push`, then the Pages deploy.
- **Existing GICs keep their locked-in rate after a GIC rate change:** with the 1-month GIC open.
- **A special switches back to the regular rate on its end date:** a short special, for example Oct 20–27.
- **A deposit-cap change reaches the kid with a notice.** "Both girls" is ticked at Stage 12.

**On the calendar:**
- **Savings interest posts on the 1st and matches "How was this calculated?":** Sun Nov 1 (October's interest), checked by hand once.
- **A 1-month GIC matures on the right day with the right interest, rounded up:** open it Oct 15; it matures Nov 15.
- **The maturity banner; with no choice for 7 days, the money moves to savings:** Nov 15, then about Nov 22.
- **30 nights in a row with zero reconciliation mismatches:** reconcile has been ok every night since Oct 10, so the 30th is about Sun Nov 8. A deliberate skipped night (below) doesn't break it: the catch-up reconciles both days.
- **The daily backup commits every day, and the copy on Dad's computer updates:** after a few clean mornings with the morning start and quiet 9:30 am syncs, about Mon Oct 19.
- **The project has never paused:** at the end of the beta (the Supabase dashboard shows it active; the daily keep-alive runs).

**Exercised on purpose, safely (each on a weekday Dad picks, never the 1st, a month-end, a GIC maturity day or a payment day; only the test kid's data is affected; Claude writes the steps on the day and Dad flips the switch):**
- **A skipped night, caught up with no duplicate postings, and a price-service "outage":** before 4:00 pm, Dad switches the nightly timer off (Supabase → **Integrations** → **Cron** → `big-bucks-nightly` → off), with a test-kid buy requested that day. That evening nothing runs; the next morning's Health check goes red ("Nightly jobs haven't finished since …", GitHub emails Dad, expected). Before 4:00 pm the next day he switches it back on. The 4:30 pm run catches up both days. Check: one row per job and day, no posting twice (`posting_key`), reconcile ok, and the buy settled at its own day's real close, never an older one. Suggested Tue Oct 27 off, Wed Oct 28 on.
  - **Also from the Oct 29 7:00 am backup (Dad, 2026-10-26): the savings cut's interest.** A day's savings interest is written by the next day's 4:30 pm run (Oct 23's at 2.000% was written Oct 24 at 4:30 pm). So the Oct 27 backup shows Oct 25 at 2.0% (from the Oct 26 run); the skipped Oct 27 run writes nothing; the Oct 28 catch-up writes Oct 26 **and** Oct 27, both at 1.0% (`rate_id` of the cut), each exactly once. Then tick "A savings rate change sends the notice, with the 7-day default, and applies on its effective date".
  - **Rescheduled around Dad's work days (2026-10-26): off Mon evening, back on Wed ~7 pm.** The catch-up starts at the earliest unfinished day and runs one day at a time (`run_daily`), so the 7:00 or 7:30 pm check on Wed catches up Oct 27 then Oct 28, as the 4:30 pm run would have. The 7:00 am backups keep running (their own timer, `big-bucks-morning`).
    - **Mon Oct 26, done:** that evening's work finished at 5:00 pm (reconcile ok, Oct 25's interest at 2.0%, no open alerts; read-only check at 6:32 pm). Dad placed the test buy at 6:52 pm as the test kid: $10.00 from savings to the TSX fund (XIC), request #22, pending with $10.00 on hold, due at Oct 27's close. He switched `big-bucks-nightly` off at 6:52 pm (its last run, 6:30 pm, succeeded). Checked read-only (`db query`): `big-bucks-nightly` inactive, `big-bucks-morning` active.
    - **Expected:** no evening run on Tue; Wed's 7:15 am Health check red ("Nightly jobs haven't finished …") with GitHub's email; no Dashboard alerts while it's off.
    - **Tue Oct 27, checked read-only at 7:10 pm:** no nightly run (the timer log shows only `big-bucks-morning`, 7:00–11:45 am); `big-bucks-nightly` off, `big-bucks-morning` on; request #22 still pending with $10.00 on hold, nothing posted. job_runs that day: backup ok 7:01 am, health ok 7:15 am, and a health check at 4:54 pm. That last one was GitHub's midday backstop (scheduled 1:07 pm, shown as "Scheduled" in Actions), running almost 4 hours late, not a run by hand (Dad, 2026-10-27; RUNBOOK: GitHub often starts the backstop hours late). It was ok because Tuesday's run wasn't due yet.
    - **Wed Oct 28: caught up, checked read-only at 7:46 pm.** Dad switched `big-bucks-nightly` on at 7:14 pm. The 7:30 pm check queued one call, which did everything:
      - Oct 26's interest, then all of Oct 27's jobs and all of Oct 28's, each once and ok (job_runs 312–335); reconcile ok for both days (no problems, no new alerts).
      - Request #22 settled at **Oct 27's** close (2:00 pm): TSX $57.76 (fetched in the catch-up; Oct 28's was $57.94), 0.17313020 units (rounded up), two postings (`trade:22:savings`, `trade:22:fund`).
      - Interest: Oct 25 at 2.000% on $95.00 (rate 1); Oct 26 at 1.000% on $95.00 and Oct 27 at 1.000% on $85.00 (after the buy), both rate 12 (the cut).
      - Nothing posted twice: no repeated posting key, no repeated interest day, and no job ran twice for a day. The only repeated "ok" rows are the badge check, which runs after every nightly call (two calls on some evenings, never in the catch-up) and awards nothing twice.
      - No open alerts, and none raised since Oct 26.
      - **Today's GitHub emails** (7:15 am and 5:07 pm) were both Health check runs: the morning one and GitHub's late midday backstop. A health check can only go red for an open alert or nightly jobs behind. There were no alerts, and the jobs were behind (settle done through Oct 26) until 7:30 pm. So both reds were the skipped night, as expected. The 7:00 am Backup was ok, the only backup today (the morning start's one GitHub call). `health_check()` now says "All well."
      - **The figures, for the record** (read-only, 7:51 pm):
        - Request #22: the TSX fund's Oct 27 close (XIC) was **$57.76**. $10.00 ÷ $57.76 = 0.1731301939… units, rounded up to **0.17313020** units.
        - Savings interest accrued (daily, in fractions of a cent; paid on Nov 1, rounded up):
          - Oct 25: $95.00 at **2.000%** → 9500 × 2% ÷ 365 = **0.52054794520547945205¢**
          - Oct 26: $95.00 at **1.000%** → 9500 × 1% ÷ 365 = **0.26027397260273972603¢**
          - Oct 27: $85.00 at **1.000%** → 8500 × 1% ÷ 365 = **0.23287671232876712329¢**
      - **To tick from the Oct 29 7:00 am backup:** "A savings rate change sends the notice…" (Oct 26 and Oct 27 at 1.0%) and "A deliberately skipped night is caught up the next run, with no duplicate postings".
    - **Wed Oct 28, 7:50 pm: off again for the missing-close test.** Dad switched `big-bucks-nightly` off at 7:50 pm, after the catch-up was checked; `big-bucks-morning` stays on. Checked read-only at 7:51 pm: nightly inactive, morning active; the 7:30 pm run was the nightly's last, and nothing ran or was queued after the catch-up. Oct 28's interest waits for Thursday's run, as every day's does. Next: on Thu Oct 29 between 8:31 and 10:29 pm (9:05 pm ideal).
    - **Thu Oct 29: the missing-close test, passed (checked read-only at 9:41 pm).** Dad switched `big-bucks-nightly` on at 9:13 pm (an 8:36 pm attempt didn't save, so nothing ran before 9:30). The 9:30 pm check, in order:
      1. 9:30:00, `nightly_kick`: after 9:00 pm it first looks for missing closes. Oct 29's three were missing, so it raised three `missing_price` alerts (rows 5 Dow Jones, 6 Nasdaq-100, 7 TSX, all at 9:30:00), then queued one call to the nightly function (outbox 73).
      2. The nightly function fetched the closes: DIA at 9:30:02 (stored 9:30:03, $522.73), QQQ at 9:30:03 (stored 9:30:15, $715.34), XIC at 9:30:15 (stored 9:30:28, $57.87). Each stored close resolved its own alert: 9:30:03, 9:30:15 and 9:30:28.
      3. 9:30:28: Oct 28's interest, then all of Oct 29's jobs once each and ok, reconcile ok (no problems, no new alerts), badges ok. Oct 29's interest waits for Friday, as every day's does.
      - **Why the Dashboard showed nothing from 9:32:** the Dashboard lists open alerts only, and all three were raised and resolved within the same run, in 28 seconds. So the test proves the whole 9:00 pm path: alerts raised for exactly the missing closes, then cleared by the stored closes. A close missing for longer (the price service down) would leave its alert open on the Dashboard and in the next morning's health check, until a later run stores it.
      - Both timers on; no open alerts. The 10:00 pm check had not run yet at 9:41 pm (it finds the evening's work done).
      - The old Oct 15 request Dad noticed gone from Waiting: request #13, a $25.00 deposit, expired on Oct 22 (7 days), as designed.
  - **The price-service outage, proven locally (Dad approved 2026-10-29; branch `price-down-test`, ships with Nov 7).** No migration, no production change.
    - **The switch, this computer only:** the made-up price source can be "down" (every call fails, like a provider outage, each still counted as a failed price call) only when all three hold: `PRICE_SOURCE=fake` and `PRICE_SOURCE_SWITCHES=local-only` in `supabase/config.toml` (local settings, not the database), and the call carries `x-fake-prices: down`. On hosted Supabase the function refuses any of the three before anything runs (`priceSource` in `supabase/functions/_shared/lib.ts`; unit tests: hosted refuses the made-up source, the switches setting and the header, each alone; an unclear address counts as hosted; locally each lock alone refuses "down").
    - **The end-to-end test** (`e2e/nightly.spec.ts`, "a price-service outage"): the evening before, everything done (an earlier TSX close is there to be misused); that morning the demo kid buys $10.00 of the TSX fund; 9:30 pm, the 9:00 pm check's missing-price alerts, then the nightly run with the source down: all six price calls fail (three funds, one retry each), no close stored or guessed, the buy still pending with $10.00 on hold and nothing posted, settle not done, the other jobs (expire, GIC maturity, auto-move, monthly, rate notices) ok, the day before's interest ok, the alerts open. The next evening, source back: both days' closes come in, the buy settles at **its own day's** close (two postings, dated that day, units = $10.00 ÷ close rounded up), its alerts clear, and nothing (posting key, interest day, job-day) is there twice.
    - **Also on this branch, for Dad's review: the nightly tests now run last** (`playwright.config.ts`: … → onboarding → look → learn → nightly; before, look and learn ran after nightly). Found on the first full run (Oct 29): the existing "database kicks the run by itself" test's last day is today + 3, which is now Nov 1, when October's interest is paid, so the demo kid Sky earned "First dollar of interest" before the badges test, which expects her single First GIC badge. That would have failed on `main` too until the month turns. The nightly tests' own note already said they must run after everything. Test order only; no app or database change.
    - **And the root cause, fixed (Dad, 2026-10-29):** the nightly tests' dates no longer follow today. `firstNight()` starts from the 3rd of next month, so every test day falls between about the 3rd and the 23rd (never a 1st, a dividend day or a month's end), and the first run always catches up across exactly one 1st, whatever the date. The clock only moves forward, so the 1st can't be skipped altogether; what matters is that it's always the same, so these tests leave the same state on any day of the month. On Oct 29 the first test night is Nov 3. The new order (nightly last) stays too. Full end-to-end run: 128 of 128.
  - **ACCEPTANCE ticked (2026-10-29):** "A savings rate change sends the notice, with the 7-day default, and applies on its effective date" (backup `37e9784`); "A deliberately skipped night is caught up the next run, with no duplicate postings"; and "A close still missing at 9:00 pm Alberta time alerts Dad, and the alert clears itself when the close arrives" (alerts 5–7). Then, on branch `price-down-test`: "A simulated price-service outage makes trades wait rather than settle on an old price" (the time machine's late closes, the new local end-to-end test, and Oct 28–29 on production).
    - **Wed ~7 pm:** Dad switches it on. Then check read-only: Oct 27 and Oct 28 each ran once and ok; request #22 settled at Oct 27's final close; reconcile ok; Oct 26 (on $95.00) and Oct 27 (on $85.00, after the buy) both at 1.0%. Only then does Dad switch it off again for the missing-close test.
  - **Missing-close test, rescheduled (2026-10-26):** off from Wed evening (after the catch-up check), back on Thu Oct 29 at ~9:05 pm. It must go on between 8:31 and 10:29 pm: only checks from 9:00 pm on look for missing closes (an 8:30 check would fetch the closes with no alert), and the last check is at 10:30 pm. The 9:30 pm check then raises one missing-price alert per fund and queues the run, which stores the closes, and each alert clears by itself. No health-check reds: each night's work finishes before morning.
- **The 9:00 pm missing-close alert, which clears itself when the close arrives:** another evening, the timer off before 4:00 pm and back on at about 9:05 pm. The 9:30 pm kick finds that day's closes missing and raises one `missing_price` alert per fund (on the Dashboard; the next morning's Health check would report any still open), then fetches the closes; each alert settles as its close is stored. Suggested Thu Oct 22.

**Before Stage 12 (nothing lost):**
- ~~**BLOCKER, the price fix**~~ **Done (2026-11-24):** live since Nov 21 (`docs/runs/2026-11-21.md`), 23 closes fixed, the first confirmed closes Nov 23 matched Yahoo, the 10:00 pm box re-tested and ticked Nov 24. Was: (Dad, 2026-11-05): the girls' real accounts don't open until it's done. **Plan approved 2026-11-05: `docs/plans/price-fix-plan.md`.** Closes final only when fetched at or after 9:00 pm Alberta (trades wait for them); the missing-close alert moves to 10:00 pm (ACCEPTANCE box reworded and re-tested); a 10-day `price_mismatch` check; "fix a close" corrects settled trades in her favour (missing units, or missing cents plus their interest), with a notice that leads with money. #17, #35, #37 and the 12 wrong DIA closes are corrected before the check goes live. Build Nov 10–13 in its own worktree and branch, Dad's review Sat Nov 14, production Sat Nov 21 after 11:45 am. The evening no-change window now runs until the nightly is done (RUNBOOK, CLAUDE.md).
- the daily-backup box above, after a few clean mornings;
- the parent screen for **"record a market closure"** (`record_market_closure`, `record_early_close`); until then, RUNBOOK says "stop and ask". (**"Fix a close"** is done: the price fix's screen, used for the 23 fixes on Nov 21; its focus bug is below.)
- **the install check on a girl's phone** (Family Link; Stage 12 entry above);
- **Dad's fresh read-only audit** of changes since the third pre-launch audit, before the girls' real accounts;
- **the maturity notice says "matured"** (Dad, 2026-10-20): "Your {term} GIC finished and earned …" becomes "matured", done as a reviewed money-function change to the nightly maturity job (plan, known-answer test, time machine), not a wording patch;
- **the agreement says "matures"** (Dad, 2026-10-20): change "When a GIC finishes, …" to "matures" in a new agreement version before the girls sign their real agreements at launch, so no re-sign is needed later. Only the test account has signed so far (Oct 20 backup: one account, `is_test`; its signature and Dad's countersignature, version 1);
- **each month's savings interest, broken down by rate period** (approved by Dad 2026-11-01; build after Nov 7, in its own worktree and branch):
  - **One read-only function** (for example `kid_interest_breakdown(account, month)`) over the existing daily interest rows, plus its "View as" case and grants, with known-answer tests (October 2026's figures; a savings-special month). **No change to the nightly monthly job or any money function**, and the note stored with each posting stays as it is.
  - It groups consecutive days by rate: each period's dates, rate, lowest and highest balance, exact interest and that to a tenth of a cent; the month's total; and the amount paid (from the posting), **checked to equal the total rounded up**.
  - **Wording** (on the monthly statement's interest line, and under "How was this calculated?" on the history line when the rate or balance changed in the month):
    - October interest: 11¢
    - Oct 10–25 at 2.0%, on between $70.00 and $140.00 depending on the day: about 8.6¢
    - Oct 26–31 at 1.0%, on between $85.00 and $95.00 depending on the day: about 1.4¢
    - Together 10.05¢, rounded up to 11¢ in your favour.
  - A period with one balance reads "on $95.00". Ranges put the lower number first. Amounts are in tenths of a cent, with a **?** on "about": "Interest is worked out every day in tiny bits of a cent, then added up and rounded up on the 1st." A month with one rate and one balance stays one line.
  - Waiting GIC money is already in the daily rows; "late interest" lines keep their own explanation.
- **Two inflation wording nits** (Dad, 2026-11-08): (a) the savings inflation line says "today's 1% savings rate" where everything else says "1.0%": use the same rate format everywhere; (b) optional, the Inflation **?** ends with "At 1.0%, your savings grow to about $75.95, about 67¢ behind prices." (from the database's figures: $76.62 needed, $75.95 in a year). Read-only wording.
- ~~**Recent activity, a waiting trade's day**~~ Moved into the price fix (Dad, 2026-11-09): it rewrites that line anyway (`docs/plans/price-fix-plan.md`, 2c).
- **the statement by account** (Dad, 2026-11-03; with the interest breakdown above): the simple summary on top, then "See each account" sections for Savings, GICs and Funds (start, money in and out, moves to and from other accounts, end); "Earned" becomes "Interest paid", "GIC interest growing" and "Fund price changes (not locked in until you sell)"; moves show as moves, never money in or out, and the total still balances. **"GIC interest growing" is what has grown so far at the statement date** ("about 5¢ so far, paid when each GIC matures"), not counted in the total; the maturity totals stay in the GIC details only. Read-only (a function, or `statement_figures` extended); the Stage 11 identity test per account and in total, plus a known-answer test with October 2026's figures (start $0.00, money in $200.00, moves $60.00 to GICs and $55.00 to funds, fund price changes −$1.12, end $198.88). No money function.
- **"What's inside" and "How bumpy is the ride?" on each fund's ?** (Dad, 2026-11-03): the top industries and a few kid-known company names, from each provider's own page (iShares XIC, Invesco QQQ, SPDR DIA), stored as wording Dad edits in Settings with an "as of" date; drafts as of Nov 2, 2026 approved as a starting point. The label is worked out from our own stored prices (the spread of weekly changes over the past year, on a yearly scale): **"steadier"** below 12%, **"bumpy"** 12–18%, **"very bumpy"** above 18%, always with the worst week beside it ("In its worst week this year it fell 3.8%."). On Nov 3, 2026: Dow 10.6% (worst week −2.9%), TSX 11.7% (−3.8%), Nasdaq-100 18.9% (−5.5%). Migration: the wording table and a read-only function. No money function.
- **reasons to tap on the reflection** (Dad, 2026-11-03): above the optional text box, "It went up a lot, and I wanted to keep the gain", "I was worried it would go down", "I want the money for something", "I want to try a different fund or a GIC", "Something else…". The reason is stored with the reflection and shown in her history and to Dad ("You sold because: …"). Migration: a reason on `sell_reflections` (or a small table) and the save and read functions. No money function.
- **selling, the learning lines** (Dad, 2026-11-03), all read-only, no money function:
  - under the amount: "That's about 0.17 units at today's price." (a read function using the same round-down rule as settling);
  - on her history line after a sale settles: "You sold for $10.00. Those units cost you $10.11, so you lost 11¢." (from the two ledger lines; request #32 the example);
  - when the price fell and a dollar sale sold everything, her history line says so, from the ledger note: "The price fell before the close, so your $10.00 needed more units than you had. You sold all of them, and $9.40 went into your savings." The "sale is done" notice itself stays as it is (it's written inside `settle_trades`, a money function).
- **Fix a close: "The official close" box loses focus after every keystroke** (Dad, 2026-11-21, phone and PC; found applying the 23 fixes). Cause: the "The right close" card renders only while a preview is loaded (`{p && …}` in `src/parent/fix/FixClose.tsx`); each keystroke changes the preview's key, `p` goes null, the card unmounts and the input with it. Fix: keep the inputs mounted while typing (gate the card on fund and day chosen, not on the preview), show prices to 2 decimals, and add a test that types a full price digit by digit and keeps focus. Check the other parent number inputs for the same pattern (`FixMistake.tsx` two amount boxes, `settings/Changes.tsx`, `ParentMfa.tsx`).
- **A passed deadline shows on Home straight away** (Dad, 2026-11-22; **approved as proposed 2026-11-24**: the greyed card, the database refusal, and the same pattern for every other deadline the evening run acts on). After a matured GIC's choice deadline, Home kept "Choose what happens next by Nov 21" with a working button until the evening run, though the database already refused a choice. From the midnight after the deadline, the card stays visible but is unavailable: "⏰ Time's up for this GIC. Your $30.07 goes into your savings tonight.", with "Choose what's next" greyed out and not tappable. The database refusal is already there (`choose_maturity`, from the start of `choice_ends`; tested in `engine_interest_gic_test`); add a test that a choice at 12:01 am is refused while the GIC is still waiting for the run, and a screen test at the new time. Same pattern for every other deadline the evening run acts on (for example a request past its 7 days, shown as still waiting until it expires at the run): find each, and check the database refuses the action from the deadline, not from the run.
- **a "recent alerts" summary on the parent Dashboard** (Dad, 2026-10-29), for example "3 alerts in the last 24 hours, all resolved", tap for details, so alerts that clear quickly aren't invisible (on Oct 29 three missing-price alerts were raised and resolved within 28 seconds, and the Dashboard, which lists open alerts only, never showed them);
- **the safety net records that it fired** (Dad, 2026-10-19), so Dad would know if a girl hit "Something went wrong on this screen" (which screen, when; no personal data);
- at Stage 12 itself: a fresh backup, `prelaunch_reset`, `launched_at`, the girls' accounts, and every phase 2 feature on for everyone (BUILD-PLAN).
- ~~**Parked:** the install on Dad's S26~~ Closed 2026-11-01: it now installs as a real app (Dad).

## Stage log

<!-- For each stage, add:
### Stage N — <name> (<date>)
- Built:
- Tests: <counts, pass/fail>
- ACCEPTANCE.md boxes now testable:
- Known issues:
- Dad to do by hand:
-->

### Block 2: the release candidate is green and merged into main (Dec 26)

Dad approved block-2 for release. Every check ran on `6efacc8`, then block-2 was merged into main with its history kept. Production and Pages are untouched; both wait for the Jan 2 session.

- **Quick checks:** database 2,990 of 2,990 (Fable's to-do aside), unit 562 of 562; lint, types, build and the workflows check are clean.
- **End-to-end, twice, each from a fresh demo:** 163 of 163 both times, no retries.
- **Time machine:** every check passed, to the cent.
- **Reconcile equivalence, all 8 seeds:** PASS, 55 of 55.
- **`npm run rollback:check` (back to nightly v5):** 13 of 13.
- **The merge:** the only conflict was in this file, and both sides' notes were kept. Apart from docs, main is identical to the block-2 that was tested.
- **Migrations:** 26 new, 94 in total, the same names and order as `docs/plans/jan-2-session.md`.

### Block 2: mark_launched(), one line on launch day (Dec 26)

Approved by Dad and Moose from `docs/plans/launched-at-plan.md`. Ships in the Jan 2 session as migration 26 (`20261226000000_mark_launched.sql`); nothing on main or production.

- **What it does:** `select public.mark_launched();` in the SQL Editor, straight after the pre-launch reset, sets `launched_at` once and logs it in the parent log in Dad's name. After that the reset can never run again. It moves no money.
- **What it refuses, changing nothing:** no reset in the last 2 hours; anything since the reset (a row in any table the reset clears, an account's setup begun, a parent action); a girl's account; not exactly one parent login; a second run; and anyone but the database owner.
- **Permissions:** no grant to any role. `explicit_grants_test` and the restore's permission check both now name the five owner-only functions.
- **Tests:** `mark_launched_test.sql`, 38 checks, written first. Each guard was taken out in turn (11 ways), and the tests caught every one.
- **The dry run on a production copy, repeated with all 26:** restore PASS, 26 of 26 applied, fill-ins 3 and 0, balances and ledger unchanged, reconcile clean, permissions PASS, and the structure identical to a fresh build. Then the launch rehearsed on it: 504 rows cleared, launched once, every refusal as expected. The copy is deleted.
- **On the day:** Big Bucks has to be closed on every device from the backup until the launch is marked, because even a sign-in counts as activity. It's in the launch script.
- **Results:** database 2,990, unit 562 and browser 163 of 163 all pass; lint, types and build are clean. No money logic changed, so no local time machine (CI runs it).

### Block 2: a restore can't leave anything open, and the way back to nightly v5 is tested (Dec 26)

Found by the Jan 2 dry run on a local copy of production. No migration, no money logic, nothing on main or production.

- **The problem:** a new Supabase project gives anonymous visitors and every sign-in access to whatever is created in it. Production switched that off on day one (`20261002040000_rls.sql`), but `pg_dump` records only what's granted, never a default that was taken away. So a copy restored from a backup had every balance right and 1,358 things open that must not be. The drill passed anyway: it never looked at permissions. Production itself was never affected.
- **The fix:** `ops/restore/prelude.sql` switches those defaults off before `schema.sql` loads. `ops/restore/check-permissions.sql` runs last, inside the same transaction, and cancels the whole restore if anything is open. The drill and a real rebuild (RUNBOOK) use the same two files.
- **The drill also compares every permission** with the backup's, line by line. That catches what general rules can't, such as a signed-in kid being able to run an owner-only function.
- **Proof it notices:** before the fix, the drill failed on the Dec 26 production backup. After it: PASS, 652 of 652 permissions, 43 of 43 tables, 10 of 10 balances. A backup of block 2's own database: PASS, 754 of 754 and 47 of 47. `--tamper-permissions`, `--open-defaults` and `--tamper` each make it FAIL. Each kind of rule in the check was broken on purpose, and each was caught.
- **`npm run rollback:check` now tests going back to nightly v5** (`cc39128`) on block 2's database: 13 of 13. With v6 left in place on purpose, it fails.
- **Also found, not fixed:** a backup doesn't hold the list of applied migrations, so after a rebuild a `db push` would try to run them all again. RUNBOOK warns about it; the fix is on the after-launch list.
- **Plans written:** the Jan 2 session (`docs/plans/jan-2-session.md`), a draft of the Jan 9 launch script (`docs/plans/jan-9-launch-script.md`), and how to set `launched_at` (`docs/plans/launched-at-plan.md`, plan only, waiting for Dad's choice). The early-morning backups are on the after-launch list.
- **Results:** database 2,950, unit 562 and browser 163 of 163 all pass; lint, types and build are clean. No money logic changed, so no local time machine (CI runs it).

### Block 2: date labels on the charts never overlap (Dec 19)

A fix, found by the classroom demo (its commit `9797794`) and adapted here. Screens only; nothing on main or production.

- **The problem:** with large text or a wide font, dates under a chart could land on each other. It was worst when a chart shows last year's dates, which carry their year ("Nov 23, 2026" on "Dec 10, 2026"): every chart in early January, right at launch.
- **The fix:** each chart measures its labels in the font, text size and letter spacing really in use, and shows only as many as fit. Ranges over about 3 months show months; shorter ones show days, and drop the year when it's tight. One rule (`fitDays` in `chartStyle.tsx`, the words in `graphText.ts`) for Total worth, How each option grew, Funds and Compare the markets. What if? is a list of amounts with no dates, so it needed nothing.
- **Two things beyond the demo's fix:** her first two days are labelled too (both dates sit at the edges, so they're nudged in), and "You paid" stays inside the chart and off the price labels however wide it gets.
- **Tests:** a one-time sweep (130% text with letter spacing, 150% text, a wide font; all six sizes; every range; this year's and last year's dates) failed 18 of 18 before the fix and passed 18 of 18 after, then was deleted. Kept: one small test at 360px with 150% text and letter spacing, and unit tests of the rule.
- **A test of ours, not the app:** "a passed deadline shows straight away" expected one "Time's up" card, but on Dec 19 two of Sky's GICs matured on the same day. It now looks at its own GIC. The same day it moved to its own file, `e2e/deadline.spec.ts`, where today's real date no longer matters: it reloads the demo as if it were Jan 13, 2027 (`DEMO_TODAY`) and the app clock stays pinned from there. Proof: started with the app clock on Dec 19, 2026 and on Mar 31, 2027, it passed with the same 93 postings, GICs and requests; it also passes with its pinned day moved to each of those dates. It runs last, because it replaces the demo data.

- **Results:** database 2,950, unit 558 and browser 163 of 163 all pass; lint, types and build are clean. Screen-only, so no local time machine (CI runs it).

### Block 2: Total worth's Worth / Earned switch (Dec 18)

The last feature change before launch: from here, block-2 takes fixes only until Jan 9. Screens only; nothing on main or production.

- **Worth | Earned:** Earned draws worth minus put in, the database's own figure (`money_in_vs_earned`), around a $0 line. Money in or out doesn't move it. From her first day (All) it starts at $0; a shorter time starts at what she'd already earned, and a sentence says so, so the graph's last point always equals "Your money earned" above it.
- **Below what she put in:** the gap is grey stripes with its own key line, "Below what you put in", split exactly where the lines cross. The purple tint is only ever money earned.
- "You put in" is the **?** name for the glossary's "Net deposits"; the cheer is back under "Your money earned" when she's ahead.
- **All chart styling is in `src/charts/chartStyle.tsx`**, which needs only React and Recharts. A few strays moved there: total worth's purple, the line patterns, the savings outline, the zero line, the money in / out key and the GIC ladder's bars. A test fails if the Graphs tab gets chart colours, widths or patterns of its own. The funds' colours still come from the database and are passed in.

- **Tests first:** the down-case shading, Earned starting at $0 and not moving on a deposit, the ? name and the one-file rule failed before the change.
- **Results:** database 2,950 of 2,950 (Fable's to-do aside), Vitest 553 of 553, end-to-end 162 of 162, lint and build clean. No money logic, so no local time machine run (CI runs it).

### Block 2: one row of tabs on Graphs (Dec 18)

Screens only: no migration, no database function, no money logic, so no local time machine run (CI runs it).

- **Tabs:** Total worth, Mix, GICs, Funds, in one row at every size. The simpler view has Total worth and Mix.
- **Growth** is now "How each option grew", a second card on Total worth. One set of time buttons above both cards moves both, and the card says which day it counts from.
- **Money in** is part of Total worth, so its own graph is gone.
- **Compare the markets** is at the bottom of Funds, when its switch is on.
- **Old links:** Growth and Money in open Total worth. Markets, which its What's new card still names, opens Funds and goes straight to the card.
- **Stage 12 checklist:** What if? is named in launch step 6, with a one-line check (18, 18, 2). `20261218000000_fund_paid.sql` is on the Jan 2 migration list.
- **Tests first:** the tab row at 360px (normal and large text, the app's font and a wide one) and the old links failed before the change.
- **Results:** database 2,950 of 2,950 (Fable's to-do aside), Vitest 544 of 544, end-to-end 159 of 159, lint and build clean.

### Block 2: Total worth shows worth next to what she put in (Dec 18)

Screens only: no migration and no new database function. `money_in_vs_earned` already gives worth, put in and earned for every day, with its known answers in `graphs_test.sql`, and `daily_balances` gives the breakdown. So no local time machine run (CI runs it).

- **Three figures:** Worth now, You put in, Your money earned (signed; calm purple when it's down, never red).
- **The chart:** her total worth as the purple line, what she's put in as a grey step line, and the gap between them shaded. It replaces the five stacked layers. The money-in and money-out dots stay.
- **Money in is a straight jump on both lines on its own day,** so a deposit is never shaded as earned (unit test with known points). The browser test checks earned = worth − put in on every day shown.
- **The value axis starts near her lowest amount, not at $0,** or the gap would be too thin to see.
- **A tap** shows worth, put in, earned, then Savings, GICs and Funds. Each fund's own daily amounts are in "Show as a table".
- **Found in the pictures:** ten columns split amounts in two ("$817 / .59"), so a table now turns into cards whenever its columns don't fit, large text included; and a tap beside the line still drew the browser's outline around the chart. Both checks failed first. The keyboard's gold outline stays.
- **Results:** database 2,950 of 2,950 (Fable's to-do aside), Vitest 544 of 544, end-to-end 156 of 156, lint and build clean.

### Block 2: graph polish (Dec 18)

Screens only. No migration, no money logic.

- **What if? reaches every kid** once its switch says Everyone, which the Stage 12 plan (step 6) does on launch day before either girl signs in. The demo has it on Test accounts only, so Robin didn't show it. New check: Robin gets the tab and its figures with the switch on Everyone.
- **"You paid $X a unit"** sits at the right end of its dashed line on tablets and computers. A phone hasn't the room, so there it stays beside the line, or above the plot when the price line is in the way.
- **Unit prices** show to the cent in the headline and the pop-up; the table, and the list of her buys and sells, keep every decimal.
- **Results:** database 2,950 of 2,950, end-to-end 155 of 155, CI #172 green.

### Block 2: What if? has its own tab (Dec 18)

Moved out of Graphs to its own tab at the bottom, 🤔 **What if?**, after Graphs. No figure changed: it's the same `kid_what_if` read, in both views. No migration.

- It shows only while its switch is on, and in Dad's "View as" too. What's new still links to its old place on Graphs, which now sends her to the tab.
- **Five tabs fit** (`e2e/layout.spec.ts`): 360 and 412 px, normal and large text, the app's own font and a wide one; every label stays in its tab and no word is broken in two. The icons now line up along the top, and the tabs' side padding is thinner so "Buy / Sell" stays on one line at large text.
- **Results:** database 2,950 of 2,950 (Fable's to-do aside), Vitest 543 of 543, end-to-end 153 of 153, lint and build clean. Time machine 21 of 21 (with Part 1 below; nothing here touches money logic).

### Block 2: the Graphs' new look, and "You paid" per unit (Dec 18)

Dad picked Buck's version of the graph mock-ups. Styling only, plus one small read-only function. Nothing on main or production.

- **All chart styling is in one file, `src/charts/chartStyle.tsx`:** colours, lines, gridlines, fill, tooltip, range buttons, donut, labels and their CSS. It imports only React and Recharts (a test checks), so it can be copied into another project.
- **The look:** 2 px lines over a light tint, three or four faint gridlines with their values written inside the chart, quarterly labels past about nine months, a dark tooltip at the top, 44 px range buttons, a thin donut with the total in the middle and share bars in its legend. A fund shows its latest price big, then its change; a fall is a calm purple ▼, never red.
- **Kept:** big market days, money in and out, her trades, "price fixed", every **?**, every colour. No figure changed.
- **No "latest value" dot on Total worth and Growth:** there a dot means "you put money in", so one on the last day would be wrong. Every other line has it.
- **"You paid $438.22 a unit"** (the dashed line) comes from `kid_fund_paid` (migration `20261218000000_fund_paid.sql`): her average cost for one unit, the same average a sale uses for "Those units cost you…". Read-only. It says "a unit" because "You paid" alone already means her total. No line when she holds none, or when what's left cost under $1.00 (whole-cent rounding would bend the average).
  - **Tests first:** 18 known answers (buys, a sale, a 2-for-1 split, a fixed close's free units, all sold, access). The time machine has a new check, "What she paid per unit matches every sale".
- **Chart checks** (`e2e/charts.spec.ts`): at all six sizes, normal and large text, no word is cut off or on top of another, no mark is cut off, and the price line never crosses "You paid"; each option keeps one colour across ranges and charts.
- **Tapping a chart** no longer draws the browser's black outline around it (seen in the final screenshots; its check failed first). After this last styling fix the 40 screen checks were re-run, not the whole end-to-end suite.
- **Dark mode:** the dark chart colours are chosen and tested but nothing switches them on. Full dark mode stays on the after-launch list.
- **Results:** database 2,950 of 2,950, Vitest 543 of 543, end-to-end 152 of 152, time machine 21 of 21, CI #169 green.
- **Production:** the migration joins block 2's on the January 2 list.

### Block 2: Home's fund rows and the kid tab bar fit with large text (Dec 18)

On `block-2` only; ships with the Jan 2 front end. Screens only: no migration, no money logic, so no local time machine run (CI runs it).

- **Found by** the classroom demo's checks on Linux, whose default font is wide: at 360 and 412 px with 130% text, "▼ Down 0.41% on Dec 17" left its fund row and the last tab went past the screen edge.
- **Why our checks missed it:** they ask the page how wide the screen is, and a phone browser widens a page that is too wide. They also ran only with Windows' narrower font and three tabs.
- **Tests first** (`e2e/layout.spec.ts`, `homeEdgeProblems` in `e2e/layoutCheck.ts`): 360 and 412 px, large text, the app's own font and a wide one, all four tabs (Wish List on), measured against the phone's real width. 3 of 4 failed on the old screens (412 px in the app's own font was already fine); 4 of 4 pass now.
- **The fix:** tab labels capped at 4.2% of the screen's width, like Dad's menu (Dec 5), and a label still too long wraps inside its tab. Fund rows stack by their list's own width in rem, so large text stacks them too, and a long change wraps.
- **Results:** database 2,932 of 2,932 (Fable's to-do aside), Vitest 526 of 526, end-to-end 141 of 141, lint and build clean.

### Production session 1: block 1 is live (Sat Dec 5)

Full record: `docs/runs/2026-12-05.md`.

- **Shipped:** the six block-1 migrations (`20261128000000` to `20261129000000`, pushed at 1:44 pm after a dry run Dad reviewed), Pages deploy #11 from `7166090`, and the Alberta-date backup label (big-bucks-backups `0d15918`, `backup.ts` only). No Edge Function changed (nightly v5, health v6, kid-login v2, download-backup v1). Backups by hand at 1:40 pm and 2:11 pm, health check green.
- **Phone checks (Dad):** done. The test kid signed agreement v2 and Dad countersigned; fixed-trade labels on #17, #35, #37.
- **ACCEPTANCE ticked this week (read-only checks):** five wrong PINs lock and alert Dad (test H, Dec 2); an unanswered request expires after 7 days and releases its hold (withdrawal B, Dec 4).
- **The evening's nightly (read-only, 7:40 pm):** every job ok, reconcile clean, no new alerts, Dec 4 interest accrued, agreement v2 current. The test kid earned "Cool in a drop" (held the Nasdaq-100 through the Nov 5 drop).
- **Passed-deadline screenshots** (local, main's code) saved for Moose in `Documents\Big Bucks screenshots for Moose\passed deadlines\`.
- **Known issue, for after the freeze:** five early Dow closes (Oct 12–16) are 4–6¢ off Yahoo's. No trade, dividend or note used them; only the chart line on those days. Proposed fix: "Fix a close" five times from Dec 24, Dad's review first (run notes). Nasdaq-100 (Oct 6 – Nov 6) and every TSX close match.
- **Next:** Sun Dec 6, 7:00 am, the first backup labelled `Backup 2026-12-06`. Freeze Dec 7–23.

### Stage 12 block 1: done, and the freeze candidate is green (Nov 30, a few days early)

**Block 1 is built, reviewed and merged into main** (merge `10a529e`; Dad's OK, Nov 30). It ships in production session 1, **Sat Dec 5** (`docs/plans/dec-5-session.md`). No money function changed.

**What it delivered (all on branch `block-1`, one commit per item):**
1. **Agreement version 2 and TSX Jan 1** (`e27f316`, `cc1fa94`): "matures", "Mom or Dad" for reading, talking and asking, cash out through savings; the test helpers sign the latest version; TSX's Jan 1, 2027 holiday confirmed.
2. **The inflation switch, made obvious, plus the two Nov 8 nits** (`d771073`, `44d804c`): "🛒 Will my money buy as much next year?" with Show / Hide and her own Total-card figures; the hint wording; launch step 6 switches every feature on before the girls sign in.
3. **A passed deadline shows straight away** (`c0d8406`): the greyed "⏰ Time's up for this GIC" card from the midnight after her last day to choose, and a request past its 7 days greyed out for Dad (Approve and Decline). The database already refused a late choice and a late approval; it doesn't yet refuse a late Decline (Jan 2, M3).
4. **Backups named by the Alberta date** (`e65458e`): `ops/backup-repo/scripts/backup.ts` and its test; copied into big-bucks-backups on Dec 5.
5. **Fixed trades labelled on the Graphs tab** (`5152948`): "price fixed" or "price fixed, you kept the better price", with a **?**.
6. **Record a market closure** (`cddcfcc`): Dashboard → "A market was closed or closed early? Record a market closure", with a preview that runs the real action and rolls it back. RUNBOOK "A close is missing" points to it.

**Freeze candidate, main at `7dabe5c` (Nov 30 evening, after a fresh reset):**
- `supabase test db`: **2,474 of 2,474**, 53 files.
- `npm test` (Vitest): **473 of 473**, 37 files. Lint, Prettier, types and build: clean.
- End-to-end from fresh demos, twice: **133 of 133** (16.4 min) and **133 of 133** (16.0 min). The once-flaky Approvals tablet layout test passed in both.
- `npm run timemachine`: **PASS, 20 of 20** (the simulated year to the cent; `docs/TIMEMACHINE-REPORT.md`).
- `npm run rollback:check`: **13 of 13**. The first try said 12 of 13 ("it is v4 answering") because local Supabase had last been started from the `bb-block-1` worktree, so its functions container served that folder and never saw v4 swapped in. Restarted from `C:\Dev\Big-Bucks`; the container then served main's files and every check passed. Setup only; the function code is identical in both folders. **Lesson:** start local Supabase from the folder whose Edge Functions are being tested.
- **CI #138 green on `7dabe5c`.**
- **Dec 5 dry-run list:** exactly six migrations, `20261128000000_agreement_v2` to `20261129000000_closure_preview` (production has everything up to `20261114000000`, read-only check). No Edge Function changes (nightly v5, health v6, kid-login v2, download-backup v1). GitHub token saved as expiring **Oct 13, 2027**.

**ACCEPTANCE ticked during block 1 (test account, read-only checks):** a withdrawal waits 24 hours (#42, Nov 27–28); a deposit over the cap is blocked (Nov 29, $810.01 against $810.00 of room); cashing out goes through savings (Nov 29); breaking a GIC early (GIC #6, Nov 30: $0.05 given up, savings $85.18 → $95.18).

**Next:** Dad's Dec 4 review and the Dec 5 session. **Block 2** (`docs/plans/block-2-plan.md`, approved Nov 30) has started on branch `block-2` (worktree `C:\Dev\bb-block-2`): S1 big market days and S2 the "Why save? Why invest?" cards, built overnight Nov 30; money items M1–M4 wait for Dec 24. **Review fixes** (`docs/plans/review-fixes-plan.md`, Moose's merged list from two read-only reviews, Dec 8): R1 built on `block-2`, database side only. It covers selling units that cost $0, and one stuck trade no longer stops the rest (Dad can cancel it). Results: R1 83 of 83, database 2,686 of 2,686, Vitest 501 of 501, time machine 20 of 20. The Dashboard's "Cancel this trade" button is built too, with an end-to-end test. The Fix-a-close scenario in the time machine moved to R2. R3 built: a nightly job that fails (or a reconcile run that crashes) raises a Dashboard alert that evening with the reason, one per job and day, and it settles itself once the job succeeds. Time machine 20 of 20, end-to-end 136 of 136. R4 built: locks are 15 minutes, then an hour within 24 hours, never longer, and start over after she signs in. A right PIN starts the day's count over. Dad can Unlock her on Settings → Logins without changing her PIN. End-to-end 137 of 137. R5 built: kids can no longer read Dad's notes or "who changed it" by calling the database directly (column grants); the app is unchanged, and Record a market closure says "The girls can see this." Database 2,750 of 2,750, Vitest 502 of 502, end-to-end 137 of 137. Moose approved R3–R5 (Dec 9). R6 built (Dec 9): T1's "posted twice" check replaced by two that can fail, and reconcile's section 7 relabelled; 53 known answers for the money helpers (no bug found; `ceil_div` with a negative divisor is wrong but unused, marked to-do); kid-login's logic moved to a shared file with 20 Vitest tests (`kid-login` joins the Jan 2 redeploy); Fable's test 7 written as a to-do. Database 2,806 of 2,806, Vitest 522 of 522, end-to-end 137 of 137. R2's detailed plan (`docs/plans/r2-build-plan.md`) approved by Dad and Moose (Dec 11), with decisions D1–D5. Dec 11: `ceil_div` now refuses a divisor of 0 or less (two to-do checks made real). R2 Half A built: Fix a close asks for the close twice and saves nothing on a mismatch; anything unexpected comes back in plain words with nothing saved (the database's words kept for Buck); a second fix of a close to a different value that would post anything is refused in plain words, and the preview says so before Yes. Database 2,830 of 2,830 (Fable's to-do aside), Vitest 525 of 525, end-to-end 137 of 137, time machine 20 of 20. Half A's migration and screen must ship together (Jan 2). R2 Half B built (Dec 11): each fix that changes a close is a revision; a later fix adds only what's still missing, under keys ending `:r2`, `:r3`…, from a new parent-only, append-only table `close_fix_lines`; dividends on added units come out the same as one fix straight to the final close; a fix that adds nothing still stores the close and logs "no change to her units" (D1); fixes made before revisions are filled in from the parent log and checked line by line against the ledger, and any mismatch stops the migration (D3). The screen says "This is the second fix of this close…" and, when nothing changes, why. Time machine: new Fix a close + Sell all scenario (three fixes of the TSX's Oct 18, 2027 close around a sale of everything and Q4's dividend), matched to the cent. Database 2,881 of 2,881 (Fable's to-do aside), close_refix 73 of 73, Vitest 526 of 526, end-to-end 137 of 137 (with a second fix on Fix a close), time machine 20 of 20 with the scenario, reconcile equivalence passed (8 histories). Jan 2: the three Dec 11 migrations and the new front end go out together; dry-run the backfill on a production copy first. Moose approved R2 (Dec 11). Then the sale "price fixed" flag (Moose): it matched fix lines by a pattern, so a fix of request 120 also marked request 12 (and a dividend fix, whose key ends in the account's id, could too); it now compares the key's request part exactly (`20261211000400_sale_fixed_flag.sql`, `sale_fixed_flag_test.sql`: the 12-vs-120 check failed before the fix). Database 2,888 of 2,888, Vitest 526 of 526, end-to-end 137 of 137. Jan 2: four Dec 11 migrations. Production until R1 ships: no Sell on the test kid. **Fable's review 3 (Dec 12, Moose's triage), all tests first:** F5 was real: two fixes of two different closes in one quarter gave a dividend 13¢ short (462¢, should be 475¢, in either order). A dividend is now fixed against one correct history (what she should have had at the closes as they now stand, minus the dividend and everything fixes already added to it), kept per dividend in a new parent-only, append-only table `close_fix_dividend_parts`; old fix lines are filled in, and any that can't be placed on a single dividend stop the migration (like D3). F1: a stuck trade's alert can't be acknowledged while the trade waits ("This trade is still waiting. Cancel the trade or let it settle first."), with an end-to-end test. F2: the $0 sale line needs its trade's own key. F3: a deadlock, serialization failure or lock timeout is tried again next run, not a stuck trade. F4: the alert, and Dad's cancel log, give the latest reason. F6: inside a fix, only refusals written for Dad keep their words. Test gaps 3–5 added; nits F7a–c. Database 2,932 of 2,932 (Fable's to-do aside), Vitest 526 of 526. Jan 2: six migrations from Dec 11–12 (`20261212000100_close_fix_dividend_parts`, `20261212000200_stuck_trade_fixes` added) and the front end; dry-run both backfills on a production copy first.

**Known issues:** none new. Still on the after-launch list: say the deposit limit once; the database suite fails loudly if short; the incremental reconcile (Dad, Nov 30); the local log collector (`vector`) container that keeps restarting (Dad, Dec 11; nothing uses it).

### Nov 28: how long one day's reconcile takes on production (read-only, 11:48 am)

- **Why:** Jan 2 item (d) in `docs/plans/stage-12-plan.md` (one day per database call). Dad asked how close a call is to the 8-second limit today.
- **How:** `explain analyze` of `reconcile_account` for yesterday (Nov 27), for every account, with the same "done through" dates `reconcile()` uses. The function is STABLE, so nothing was written. `reconcile()` itself was not called.
- **Result:**
  - 288 ms on the first run (cold) and 161 ms on the second (warm);
  - 1 account (the test kid): 32 ledger lines and 48 interest accruals since Oct 10.
- **The limit:** `authenticator` and `authenticated` have `statement_timeout=8s`; `anon` has 3 s; `service_role` sets none of its own.
- **How close:** one day is about 4% of the 8 s (cold). Today's 5-day step is roughly 5 × 0.3 s, about 1.5 s. With three accounts (two girls and the test kid) it is about 4.5 s. The time also grows with each account's history, which is why Jan 2 (d) moves to one day per call. These are estimates scaled from one account; Jan 2's end-to-end test measures a large data set directly.

### Nov 27: Stage 12 re-planned around Dad's travel (proposed, not approved)

- **Dad's frame:** no rush, launch a finished product. Away Dec 9–23 (no PC); **production freeze Dec 7–23**, with the test account as a soak test; **launch Sat Jan 9**, after the Jan 4 dividend is proven live.
- **The plan** (`docs/plans/stage-12-plan.md`, rewritten):
  - block 1, non-money only, built Nov 28 – Dec 3 and shipped in **production session Sat Dec 5**;
  - block 2, the "matured" notice (money) plus four slip-list items, built Dec 24–31 and shipped **Sat Jan 2**;
  - the dividend check Tue Jan 5;
  - the launch-day checklist for Jan 9;
  - step-by-step test-account checks, withdrawal B first (started Nov 27 for the 7-day expiry).
- **Found (read-only, Nov 27 7:15 am):**
  - The closure functions (`record_market_closure`, `record_early_close`) already exist, so that screen is front end only.
  - The database already refuses a GIC choice after `choice_ends` and a request approval after `expires_at`, so the passed-deadline card stays non-money unless the sweep finds another deadline.
  - TSX Jan 1 is already treated as closed: `is_trading_day` ignores `confirmed`. Confirming it only changes the Dashboard's holiday warning, but it is a production change (a data migration), so it goes in on Dec 5. TSX's Feb 15 is the next unconfirmed date.
  - The test kid has $95.18 in savings, units in all three funds and GICs #2 and #6.
  - No holiday or GIC maturity falls inside the freeze.
- **Open tonight:** the read-only check of the Nov 27 1:00 pm early close (after 9:30 pm).

### Nov 24: ACCEPTANCE review of the open phase 1 boxes (read-only)

20 phase 1 boxes were open (not 19, as first said). Each was checked against this file and production's data, read-only.

- **Ticked (7), each with its evidence in ACCEPTANCE:** Dad's login requires the second factor (every parent function calls `require_parent()`; parent log rows through 94); a deposit request (#9, Oct 15, `request:9` +$100.00); savings interest on the 1st (Nov 1, 11¢); each fund tracks its ETF to the cent (75 fund-days after the fixes, and Nov 23); the 2% note (21 notes Oct 16 – Nov 23); existing GICs keep their rate (#4 through the 1-month special); the daily backup and the computer's copy (46 of 46 days; `last-sync.txt` Nov 24 9:52 pm).
- **Not ticked: tests Dad can run now** (steps in `docs/plans/stage-12-plan.md`, section 1): five wrong PINs (production has no failed login yet); the declined reason on her screen (#11's reason "Decline test" is stored; nobody has recorded seeing it); a deposit over the cap; cashing out only through savings; a withdrawal's 24-hour wait (no withdrawal yet); an expiry that releases held money (#13 expired Oct 22 but was a deposit, which holds nothing; needs a withdrawal left 7 days); breaking a GIC (none broken yet); "Something looks wrong?" (no question yet).
- **Not ticked: waits on the girls:** each girl logs in; both girls onboard and sign; a cap change reaches both girls.
- **Not ticked: waits on a date:** a quarterly dividend (live Jan 4, 2027, or from the time machine if launch comes first, as the box allows); the project has never paused (checked at launch prep).
- **Noticed:** the Dow's Nov 20 "Big drop today" note was written from the old wrong close (−2.02% then; the official move is −1.98%). Every official move over 2% has its note. Stage 12 item 3 (big market days worked out live from the stored closes) fixes this kind of note by itself. Learning wording only, no money.
- **Coming up:** US Thanksgiving Thu Nov 26 (closed) and the 1:00 pm early close Fri Nov 27 are in `market_holidays`, the first early close on nightly v5 (worth a read-only look that evening). TSX's Jan 1 holiday is stored but not yet confirmed.
- **Approved (Dad):** the passed-deadline Home card, as proposed (Stage 12 list).
- **Proposed, not changed:** backups named by the Alberta date (`docs/plans/stage-12-plan.md`, section 4; `sync-backup.ps1` and the restore steps don't depend on the label). And the Stage 12 plan itself (same file), waiting for Dad's travel dates.

### Nov 22 checks (read-only, Nov 22 at 6:45 pm)

- **GIC auto-move: passed.** The test kid's 1-month GIC #4 ($30.00 at 2.5%, opened Oct 15) matured Nov 15 with $0.07 ($30.00 × 2.5% × 1/12 = $0.0625, rounded up; `gic_interest:4`), "Choose what happens next by Nov 21" (`choice_ends` Nov 22, the first day she can't choose). Dad didn't choose. The Nov 22 4:30 pm run on nightly v5 (`auto_move`: moved 1):
  - two ledger rows, both dated Nov 22 (midnight starting it): `gic_release:4` −$30.07 out of the GIC and `gic_release:4:savings` +$30.07 into savings, note "Moved to savings automatically: no choice was made by Nov 21.";
  - one notice, "Your GIC money is in savings: You didn't choose by Nov 21, so your $30.07 moved to savings, where it's safe and still earning interest.";
  - interest: the waiting $30.07 earned the savings rate from Nov 15, the maturity day (daily rows Nov 15–21: $65.11 savings + $30.07 waiting = $95.18 at 1.0%, 0.2608¢ a day; Nov 14 and before $65.11, 0.1784¢). From Nov 22 it's ordinary savings ($95.18, written by the Nov 23 run);
  - reconcile Nov 22 ok (no problems, no new alerts), every job once, no open alerts.
- **ACCEPTANCE ticked:** "A 1-month GIC matures on the right day with the right interest, rounded up" and "The maturity banner appears; with no choice for 7 days, the money moves to savings".
- **Dad's question: a tap on "Choose what's next" on Nov 22, before the run?** **Refused, with no clash.** `choose_maturity` refuses from the midnight that starts `choice_ends` ("The 7 days to choose are over, so this money is moving to savings."), and the choice screen shows that message. Known-answer test: `engine_interest_gic_test.sql`, 12:01 am the day after the deadline. Even a choice right before midnight can't clash with the auto-move: both lock the GIC row (`for update`), the auto-move skips a GIC with a choice already made, and both moves use the same unique posting keys (`gic_release:<id>`), so the money can't move twice. Only the Home card is behind (Stage 12 item below).
- **Note:** the Nov 15 maturity notice still says "Your 1-month GIC finished and earned $0.07" (the open "matured" item under "Before Stage 12").

### Production session Sat Nov 21: done (price fix live)

Full record: `docs/runs/2026-11-21.md`. Main fast-forwarded to `057ff2c` (local suite, time machine 20 of 20, rollback check 13 of 13, end-to-end 131 of 131 twice, CI #108). Backups `a6fa7df` (before) and `1b774d5` (after the fixes). Dry run then `db push`: exactly the 6 price-fix migrations; nightly v5 (health v6 kept); Pages #10 moved up to the afternoon (deploy #9 had no Fix a close screen). Dad applied all 23 close fixes (20 DIA closes with no trades; #17 +0.00000371, #35 +0.00003646, #37 +0.00000110 units), each checked read-only; all 75 fund-days Oct 19 – Nov 20 now match Yahoo. Price check on at 12:41 pm. Nightly v5's first evening clean (4:30 pm run ok, reconcile ok, no mismatches, no alerts). Next: Mon Nov 23 ~9:45 pm (the first confirmed closes) and Tue Nov 24 (the 10:00 pm missing-close re-test), both below.

### Price fix: built, ready for Dad's review (branch `price-fix`, 2026-11-13)

Built per `docs/plans/price-fix-plan.md` with every approved addition; design notes in `docs/plans/price-fix-build-notes.md`. Its own worktree (`C:\Dev\Big-Bucks-price-fix`) and branch, off main b99aac8. **Not merged, nothing on production.**

- **Built:**
  - **Confirmed closes:** a day's close is ready only from 9:00 pm Alberta time (`confirm_time`, `close_ready_at`). `missing_closes` doesn't ask for it earlier, `store_close` refuses it ("The Dow Jones close for Nov 9 is confirmed at 9:00 pm Alberta time, so that price isn't final yet."), and `final_close` never counts an earlier fetch. Cut-over: the setting `closes_confirmed_from`, the day the migration runs; earlier closes keep their rule.
  - **The evening timer:** missing-close alerts from 10:00 pm. Between the 4:30 pm run and 9:00 pm: "waiting: today's closes are confirmed at 9:00 pm", unless an earlier close is missing or a nightly job failed.
  - **Bounded catch-up:** `run_daily(through, 5)` and `reconcile_through(through, 5)` with a "more" flag; the nightly function loops them within 125 s. Today's reconcile waits for tonight's work.
  - **Safety net:** `price_observations` (append-only, explicit grants), `record_price_observations`, `check_price_mismatches` (`price_mismatch` alert). Off until Dad turns it on in Settings ("The price check").
  - **Fix a close, in her favour:** `close_fix_adjustments` (shared by the preview and the action), `close_fix_preview`, `correct_fund_price` extended. Missing units for a buy (at $0), units back for a sale by amount, missing money plus its interest for a sale of everything or a dividend, "no change" otherwise; posting keys `fix:close:<fund>:<day>:<request>`; her notice leads with money; one log row. The links guard allows a fund-side correction on the same fund line; reconcile checks a trade or dividend against the close it used (`day_closes`).
  - **Screens:** her waiting line names its close (`waiting_words`, the same on Home and Buy / Sell); the confirm sentence in Buy / Sell's 💡; "Today's TSX close comes in later" and "Last market day" = the day all her funds have (`kid_close_days`); "Fix a close" history lines (units, working under "How was this calculated?"); Dad's **Fix a close** screen (`/parent/fix-close`, linked from price alerts and under the Dashboard's alerts); **The price check** card in Settings.
  - **Nightly function:** bounded loops, the provider log, the mismatch check, and a local-only "snapshot" source behind the same locks as "down".
  - **Time machine and demo:** two runs a day (4:30 pm, 9:30 pm), closes confirmed at 9:00 pm, every pre-close snapshot offered and refused, bounded calls. The reference model knows both runs.
- **Migrations (6):** `20261113000000_price_confirm`, `20261113010000_close_fix`, `20261113020000_price_fix_words`, `20261113030000_fix_close_screen`, `20261113040000_price_fix_followups`, `20261114000000_fix_dividends` (Dad's review).
- **Tests:**
  - pgTAP: 49 files, 2,378 checks, all pass. New: `price_confirm_test` (41), `close_fix_test` (52: #35, #17, #37 exactly, both sale cases, a dividend, no change, preview, log, nothing twice, reconcile, the Settings switch), `price_words_test` (12). Five older tests are pinned to the old rule with a 2100 cut-over (they test settlement and dividends under the timing they were written for). `stage4_nightly_test` moves to the new times; two `audit_fixes_test` refusals became fixes; two fingerprint guards updated for the price check's key in `set_setting_unlogged` (only those lines changed).
  - Vitest: 33 files, all pass.
  - Time machine: **20 of 20**, to the cent with the reference model; 740 pre-close snapshots refused; 721 bounded `run_daily` calls.
  - End-to-end: **two full runs from fresh demos, 131 of 131 each** (Nov 13, 10:07 and 10:22 pm; earlier runs that night found two screen problems and three slips in the new tests, all fixed). New: the 38-day catch-up, the 5:00 pm wait, the snapshot evening (above for TSX, below for the Nasdaq-100), "Fix a close" through the screen.
  - CI: green on b79503d (database tests, unit tests, time machine).
- **ACCEPTANCE:** "A close still missing at 9:00 pm…" reworded to 10:00 pm and unticked, to re-test on production the evening of the session.
- **Dad's review (2026-11-14): approved with changes, all done on the branch:**
  1. A sale by amount at a close that was too low gets its units back, not money (as built).
  2. **Dividends on added units:** a fixed trade's missing units now earn what they would have since the trade day, rounded up, with the interest on it (migration `20261114000000_fix_dividends`): a dividend already paid gets the difference as its own correction (`fix:close:<fund>:<day>:<request>:dividends`), and later dividends count those units from the trade day. Known answers in `close_fix_test` (a Dec 1 TSX buy, Q4's dividend 24¢ short, plus 1¢ interest; Q1 counting 12 units every day). A fund that split after the close is refused ("Ask Buck").
  3. The Monday check and the weekday re-test, below.
  4. The production steps, below (Pages after "Nightly done?" is true, a backup after the corrections, the phone check).
  5. **The rollback, tested:** `npm run rollback:check` puts nightly v4's exact code (main b99aac8) in front of the price-fix database for one evening and checks it: 13 of 13 (4:30 pm waits, nothing stored early; 9:30 pm today's closes stored and final, her buy settled at the confirmed close, reconcile clean, nothing twice), then puts v5 back. With v4, today's reconcile runs at 4:30 pm, so tonight's trades are checked the next evening, as before the price fix.
  6. **Local ports** moved to 44320–44329 (API 44321, database 44322, Studio 44323), below Windows' dynamic range.
  - **Tests after the review changes (Nov 13–14, about midnight):** pgTAP 49 files, 2,386 checks; Vitest 438; time machine 20 of 20; rollback check 13 of 13; end-to-end two full runs from fresh demos, 131 of 131 each.
- **Known issues / for Dad:** the correction guard is widened for exactly one case (a units-only fund correction on the same kid's fund line); a split after a wrong close is refused rather than worked out (none so far); a rollback to v4 keeps every money rule but loses the bounded catch-up and the price check.

#### Production session: Sat Nov 21, after 11:45 am (finished before 4:00 pm)

Saturday has no closes, so the evening is short: "Nightly done?" should read true soon after the 4:30 pm run (about 4:35–5:00 pm).

1. **Before:** the morning backup and health check green (both after 7:15 am). Buck prepares, read-only, the list of every close stored since Oct 19 next to each day's official close (Yahoo Finance daily history, DIA, QQQ, XIC.TO), including the closes v4 stored at 4:30 pm from Nov 10 to Nov 20. Dad checks the official figures himself.
2. **Backup by hand** (big-bucks-backups → Actions → Backup → Run workflow). Record the deployed functions for rollback: nightly v4 (main b99aac8), health v6.
3. **Merge** `price-fix` into main locally; run the full local suite (`supabase test db`, `npm test`, `npm run timemachine`), `npm run rollback:check`, and the end-to-end suite twice. Push main; CI green.
4. **Dry run:** `supabase db push --dry-run`: it must list exactly the 6 price-fix migrations (`20261113000000` … `20261113040000`, `20261114000000`). Then `supabase db push`.
5. **Deploy the nightly function** (v5) just after a :00 or :30 timer run. Smoke check, read-only: the next timer run answers "too early: the run starts at 4:30 pm Alberta time" in `cron.job_run_details`.
6. **Fix the known wrong closes** with "Fix a close" (Dashboard → under the alerts → **A stored close looks wrong? Fix a close**), each with the official close and its source:
   - first the DIA closes no trade used: Oct 20, 21, 22, 23, 26, 30, Nov 2, 3, 4, 5, 6, plus any of Nov 10–20 that step 1 found off;
   - then the three with trades: **#17** DIA Oct 19 → $518.92, **#35** QQQ Nov 5 → $647.05, **#37** DIA Nov 9 → $523.33 (each preview must show the test kid's buy with its added units), plus any trade on a Nov 10–20 close step 1 found off.
7. **Backup by hand** again (after the corrections).
8. **Phone check** (Dad's phone, as the test kid): the three "A price was fixed" notices (#17, #35, #37) read as in MESSAGES; her history shows each correction. **Expected:** the Graphs tab's trade labels for #17, #35 and #37 still show the old prices (for example "You bought $10.00 at $519.02"), with no "price fixed" tag. That's fixed in Stage 12 (item 2 on its list); it isn't a reason to stop.
9. **Settings → The price check → On.**
10. **After "Nightly done?" is true** that evening (SQL Editor: `select public.nightly_status(public.app_today()) ->> 'done';`, expected about 4:35–5:00 pm): the **Pages deploy** (Actions → Deploy to GitHub Pages → Run workflow). Phone check of the new build: her waiting line, the Buy / Sell 💡 sentence.
11. **If anything is off:** stop. Rollback: redeploy nightly v4 (its code is on main at b99aac8; tested by `npm run rollback:check`); Pages: re-run deploy #9 (ca92b6e). The migrations stay (they're safe with v4); if the 9:00 pm rule itself had to go, a one-line migration moves the cut-over to 2100.

#### Mon Nov 23, about 9:45 pm: the first confirmed closes (read-only, Buck)

1. `select fund_id, close, fetched_at from public.fund_prices where price_date = '2026-11-23';`: three closes, each fetched at or after 9:00 pm Alberta time (03:00 UTC Nov 24).
2. `select public.nightly_status('2026-11-23');`: done; the 4:30 pm call ran the jobs that need no price, the 9:00 pm call the closes (`price_calls`: 3 daily calls after 9:00 pm, none for Nov 23 before).
3. `cron.job_run_details` for 5:00–8:30 pm: the timer answered "waiting: today's closes are confirmed at 9:00 pm" (no calls in between).
4. Any trade waiting for Nov 23 settled at its confirmed close; reconcile for Nov 23 ok; no `price_mismatch` alert.
5. Next morning, Dad compares the three stored closes with Yahoo Finance's Nov 23 closes: all three should match to the cent (the snapshot problem gone). Health check green.

**Result (read-only, Mon Nov 23 at 9:49 pm): passed.**
- **Closes, all stored by the 9:00 pm call, none earlier:** DIA **$495.80** (9:00:05 pm), QQQ **$651.03** (9:00:18 pm), XIC **$54.50** (9:00:30 pm). `price_calls`: three daily calls, all at 9:00 pm, each ok ("100 rows"); none before.
- **Two calls to nightly v5, both 200:** 4:30 pm: no prices, jobs ok through Nov 23, reconcile held for tonight, not done. 9:00 pm: the three closes stored (none refused), 15 price observations each, `mismatches: 0`, reconcile Nov 23 ok, done.
- **The wait, 5:00–8:30 pm:** every timer run succeeded and queued no call (no outbox row, no price call, no alert). As on Nov 21, `cron.job_run_details` records only "1 row", not the kick's answer, so step 3's "waiting" text can't be read there; the empty outbox is the evidence.
- **Jobs:** each once and ok for Nov 23 (settle, monthly, gic_maturity, dividends, splits, rate_notices, expire, auto_move, reconcile); interest ok for Nov 22 ($95.18 all in savings now, the GIC money included, at 1.0%); notes waited at 4:30 pm and ran ok at 9:00 pm; badges ok after each call; Nov 23's interest waits for tomorrow, as every night.
- **Reconcile:** no problems, no new alerts. **Alerts:** none open, none raised tonight, no `price_mismatch` ever (45 observations stored so far).
- **Trades:** none waiting, no ledger rows tonight.
- "Nightly done?" for Nov 23: **true**.
- **Dad's check next morning (Nov 24):** all three against Yahoo's Close column, DIA $495.80, QQQ $651.03, XIC $54.50: **all match.** The snapshot problem is gone.

#### Tue Nov 24: re-test the reworded ACCEPTANCE box ("A close still missing at 10:00 pm…")

The same way the 9:00 pm box was proven on Oct 29, an hour later. It needs Dad's OK for one timer change inside the evening window (the test itself).

1. **Before 4:00 pm:** Supabase → **Integrations** → **Cron** → `big-bucks-nightly` → **off**. (No test-kid trade is needed; one may be waiting, it just settles at 10:00 pm.)
   - **Done Mon Nov 23 at 9:53 pm** (after Nov 23 was done), confirmed by Dad after a refresh; checked read-only at 9:54 pm: `big-bucks-nightly` inactive, `big-bucks-morning` active.
2. **About 9:50 pm:** the same switch **on**. Check it saved (the Oct 29 attempt didn't save the first time).
3. **10:00 pm**, the first kick: it raises one `missing_price` alert per fund for Nov 24 (on the Dashboard), then calls the nightly function, which fetches the closes; as each is stored its alert clears itself.
4. **About 10:15 pm, Buck checks read-only:** the three alerts, created at 10:00 pm and resolved a few seconds later; the closes fetched after 10:00 pm; nightly done; no alert open. Then the ACCEPTANCE box is ticked with the times.
5. **Next morning:** the health check green (no open alert).

**Result (read-only, Tue Nov 24 at 10:13 pm): passed; ACCEPTANCE ticked.** Dad switched `big-bucks-nightly` on at 9:48 pm (confirmed after a refresh); `big-bucks-morning` stayed on throughout.
- **The 10:00 pm run** (the timer's only nightly run today) raised `missing_price` alerts 8 (Dow Jones), 9 (Nasdaq-100) and 10 (TSX) for Nov 24 at **10:00:00**, then queued one call (outbox 168), which stored the closes; each alert cleared itself as its close was stored: **10:00:07, 10:00:19, 10:00:32**.
- **Closes, all fetched after 10:00 pm:** DIA $499.74, QQQ $638.10, XIC $54.34. `price_calls`: three daily calls at 10:00 pm, each ok; none earlier today.
- **The call replied 200:** jobs ok through Nov 24 in one call, `mismatches: 0` (15 observations a fund; 90 so far), reconcile Nov 24 with no problems, done.
- **Jobs, each once and ok** for Nov 24 (settle, monthly, gic_maturity, dividends, splits, notes, rate_notices, expire, auto_move, reconcile, badges); interest ok for Nov 23 ($95.18 at 1.0%). Nov 24's interest waits for tomorrow, as every night.
- **No open alerts, no `price_mismatch` ever. "Nightly done?" true. Both timers on**, and they stay on from now (Dad).
- **Noticed, harmless:** GitHub's backstop Backup ran 8 hours late, at 8:45 pm Alberta (02:45 UTC), and committed an extra backup (`3a9e63a`) labelled "Backup 2026-11-25", the UTC date. Its "fresh" check skips only when the newest backup is under 12 hours old, and the 7:00 am start always backs up, so tomorrow's morning backup is unaffected. Only the label is off.
- **Dad to do by hand:** the production session and the two evening checks below.

### Nov 1 checks (Dad, on production as the test kid; recorded 2026-11-01)

- **October's interest was paid: 11¢**, and Dad's rough check matches. From the daily rows (read-only): the account opened Oct 10, so 22 days. Oct 10–25 at 2.0%, on five balances from $70.00 to $140.00: 8.630138¢. Oct 26–31 at 1.0%, on $95.00, then $85.00 after the Oct 27 buy: 1.424658¢. Together 10.054795¢, rounded up to 11¢ (posting `interest:2026-10:…`, its note "October: 22 days of interest added up to $0.1005, rounded up to $0.11").
- **The app installs on Dad's S26 as a real app** now, not just a Chrome shortcut. The parked item is closed (Stage 12 entry).
- **Buy / Sell's 💡 line shows the 3:00 pm close**, right now that Alberta stays at UTC−6 from Nov 1 (Alberta's Official Time Act; the market closes at 4:00 pm Toronto time).
- **Approved for the Stage 12 list (Dad, 2026-11-01):** a breakdown of each month's savings interest by rate period, from the daily rows (see the list under "Before Stage 12").

### Beta results Nov 2–4 (Dad, on production as the test kid; checked read-only Nov 3 and 4)

- **Nov 2, the new 3:00 pm cutoff: passed.** Request #26, $10.00 into the TSX fund (XIC), placed at 2:22 pm (between the old 2:00 pm and the new 3:00 pm cutoff), settled the same day at the 3:00 pm close: XIC $57.23, 0.17473354 units ($10.00 ÷ $57.23 = 0.174733531…, rounded up), matching the real close.
- **Nov 3, a partial sell and the reflection prompt: passed.** Request #32 sold $10.00 of the TSX fund, placed at 9:24 am. "Why did you sell?" showed with "Mom and Dad can see this. You can skip this."; Dad typed a reason and saved ("Saved. You can find it in your history.").
  - The reflection is stored with the sale (`sell_reflections`, request #32), and her history and "View as" both read it through `kid_reflections`.
  - The sale settled at the Nov 3 3:00 pm close: 0.17621145 units × $56.75 = $10.00 into savings. The fund's ledger line is −$10.11, what she had paid for those units (average cost), so the sale shows an 11¢ loss. That's by design: a fund's amounts add up to the cost of the units she holds.
- **Nov 2, the 1-month GIC special ended on schedule: passed.** Its last day was Nov 1; the rate is 2.5% from Nov 2. "The 1-month GIC special has ended: 1-month GICs are back to 2.5%. GICs bought during the special keep 5.0%." arrived Nov 2 at 4:30 pm, and Buy / Sell shows the 1-month GIC at 2.5% with no Special tag.
- **ACCEPTANCE ticked (2026-11-03):** settlement times (2:00 pm in October, 3:00 pm from Nov 1, and a 2:22 pm request settling the same day); a partial sell; a special switching back; and what-if, compare the markets and the reflection prompt.
- **Still open nearby:** "A buy in each fund settles at the next market close (a Friday-evening request settles Monday)": the TSX fund done (Nov 2); the Nasdaq-100 and Dow Jones funds and a Friday-evening request below.
- **Nov 3, one trade per fund per day: passed** (Dad, about 9:00 pm). After that morning's TSX fund sale (#32), a second TSX fund trade was refused with "already traded today". No request was created (read-only check, Nov 4). ACCEPTANCE ticked.
- **Nov 4, a Nasdaq-100 fund (QQQ) buy after the cutoff:** request #35, $10.00, placed at 5:45 pm, pending with $10.00 on hold, due at **Nov 5's 3:00 pm close** (read-only, Nov 4 at 6:09 pm). Check after Nov 5's nightly run: settled at Nov 5's close, not Nov 4's ($691.95).
  - **Settled Nov 5 (Dad's check, read-only Nov 5):** at Nov 5's close as stored, $648.58, 0.01541830 units ($10.00 ÷ $648.58, rounded up): the right day, and the units match by hand. **But the stored close is wrong**: the official Nov 5 close is $647.05 (see "Price issue" below).
- **Price issue, found Nov 5 (investigated read-only Nov 5; nothing changed yet, waiting for Dad):**
  - **What:** QQQ's stored Nov 5 close is $648.58; the official close is $647.05. Over Oct 21 – Nov 5 (12 trading days, against Yahoo Finance's daily history): XIC matches every day to the cent (including Oct 19, Oct 27, Nov 2 and Nov 3, which settled test trades); QQQ matches every day except Nov 5; DIA differs on 9 of 12 days by 1 to 6¢, and by 62¢ on Nov 5 ($514.89 stored, $514.27 official).
  - **Cause:** at our 4:30 pm fetch (6:30 pm New York) the provider's bar for that day still held a price from a few minutes before the close: QQQ traded between $651.53 (3:50 pm New York) and $647.80 (3:55 pm), and DIA between $515.52 and $514.46, matching the stored $648.58 and $514.89. After-hours prices at 6:30 pm ($642.86 and $512.08) don't match, so it isn't after-hours trading. The "early price isn't final until confirmed" rule didn't apply: it covers closes fetched before the close time, and this one was fetched 90 minutes after. The nightly also never re-checks a stored close when the provider later corrects it; the price-call log records only "100 rows", not the values.
  - **Trades affected, both against her:** #35 (QQQ, Nov 5): 0.01541830 units instead of 0.01545476 (about 2.4¢). #17 (DIA, Oct 19, $519.02 stored, $518.92 official): 0.01926709 instead of 0.01927080 (about 0.2¢). The other five settled trades used the official close. `correct_fund_price` refuses a close a trade settled at.
  - **Proposal and Nov 7 assessment:** in Buck's report to Dad, 2026-11-05.
- **Next:** a Dow Jones fund (DIA) buy on Friday Nov 6 evening, due at Monday Nov 9's close (checked that evening with the new nightly function's first real prices, Nov 7 plan step 8). With the TSX (Nov 2) and QQQ buys, that completes "A buy in each fund settles at the next market close (a Friday-evening request settles Monday)".
- **`home-learning-text` (3abad9b) approved as built** for Nov 7 (Dad, 2026-11-04).

### Home learning text (branch `home-learning-text`; approved by Dad 2026-11-03, ships Nov 7)

Front end only: **no migration**, so Nov 7's dry run is unchanged. No money function.
- **The whole thought on the Total card:** "Prices usually go up a little each year (about 2.0% right now), so the same money buys a bit less later. That's normal. It's one reason people use GICs and funds too." Before, only its last two sentences showed there. The other Stage 11 lines (savings, each GIC, What if?, Compare the markets, the statement note) were each already complete.
- **One fund card instead of one per fund:** "Funds don't have a set rate. They go up and down. Over the past year:", a line per fund she owns to one decimal, then a closing line that says only what's true. Each fund is compared with prices at the same one-decimal figure she sees: "All 3 grew more than prices did (about 2.0%)." only when they all did; otherwise which grew more, about as much, less, or went down.
- **Each fund's day change says its day:** "▲ Up 0.62% on Nov 3".
- **Two existing end-to-end tests fixed:** they assumed the demo kid Sky has exactly one badge, which stopped being true on Nov 1 (October's interest gives her "First dollar of interest"). The Settings switch test and the Badges screen test now compare with the badges the database says she has. This would have failed on `main` too from Nov 1.
- **Tests:** Vitest 417 (the closing line in every case: all ahead, one less, one down, one level at one decimal, two, one, no full year), lint and types, Playwright **127 of 127**.

### Nov 9 checks (read-only, Nov 9 at 7:29 pm)

- **Nightly v4's first real price fetch: passed.** No call refused or failed: DIA called 4:30:03 pm and stored 4:30:04 pm; QQQ called 4:30:04 pm and stored 4:30:16 pm; XIC called 4:30:16 pm (not published yet), then called again and stored at the 5:00 pm run (5:00:04 pm). Both calls replied 200. Every job ok (the notes job waited for XIC, then wrote two market-move notes at 5:00 pm), reconcile ok with no problems and no new alerts, no open alerts, "Nightly done?" true. No rollback needed.
- **Dow Jones fund buy #37** (placed Fri Nov 6 at 3:02 pm, just after Friday's close): settled at **Monday Nov 9's close**, not Friday's ($512.23): $523.36, 0.01910731 units. The official DIA close was **$523.33**, so it joins the price-fix correction list: at $523.33 it's 0.01910841 units, **+0.00000110 owed, worth less than 1¢**. DIA's Nov 6 close is also 1¢ off (no trade); QQQ and XIC matched on Nov 6 and Nov 9. Added to `docs/plans/price-fix-plan.md` (now #17, #35, #37 and 12 DIA closes).
- **ACCEPTANCE ticked:** "A buy in each fund settles at the next market close (a Friday-evening request settles Monday)": TSX #26 (Nov 2, same day), Nasdaq-100 #35 (placed after Nov 4's cutoff, Nov 5's close) and Dow Jones #37 (after Friday's close, Monday's close). The day was right each time; the QQQ and DIA closes themselves are the price fix's to correct.
- **Added to the price-fix plan (2c):** the waiting line names its close ("Waiting for today's 3:00 pm close (Nov 9) · asked Nov 6", then "Waiting for today's close to be confirmed (Nov 9)"), moved from the Stage 12 list; and all funds switch to a new day together, with a kid-words reason on any fund still behind after the 9:00 pm confirm (on Nov 9 Home said "Last market day, Nov 9" while the TSX card said "on Nov 6" until XIC's 5:00 pm close).

### Nov 8 checks (Dad's phone, the new build; recorded Nov 8 evening)

- **Phone check on the new build: all OK.**
  - The Interest rate **?**: "At 1.0% a year, every $100 earns $1"; "Your $75.11 would earn about 84¢". 84¢ is right: each month's 6.3¢ (7511 × 1% ÷ 12) is rounded up to 7¢ in her favour, as the real monthly postings are, so 12 × 7¢.
  - The whole inflation note on the Total card; the one fund card ("All 3 grew more than prices did"); the fund cards' day change "on Nov 6".
  - The Inflation **?**: "$100 now costs $102"; "$75.11 would need to grow to $76.62". It agrees with the savings line: $75.95 in a year ($75.11 + 84¢), buying what $74.46 buys today.
- **30 clean nights, Oct 10 to Nov 8: ACCEPTANCE ticked.** One reconcile run a night, each ok with no problems and no new alerts; no mismatch alert ever (read-only). Oct 27 (the skipped night) reconciled in the Oct 28 catch-up, and Oct 29 (the missing-close test) at 9:30 pm, both as designed.

### Production session, part 1 done (Fri Nov 6 and Sun Nov 8)

The Sat Nov 7 session (below) moved earlier; Dad ran it in two evenings and one afternoon.
- **Fri Nov 6, 5:16 pm:** "Nightly done?" true; all three branches green (CI #77, #84, #89, each with a full local end-to-end run). Backup by hand `2dce504`. Deployed functions recorded for rollback: nightly v3 (`b2c8179`), health v5 (`77bfa30`); rollback point `b51d129`. The three branches merged on Dad's computer (one PROGRESS conflict and one import conflict in `Inflation.tsx` joined by hand).
- **Two test problems found and fixed first, both in tests and demo data, not app code:** the demo's Nasdaq-100 "big day" depended on the date (its own made-up move could cancel the 3%, so no market-move note; 8 end-to-end tests failed on `main` too) → exactly +3% over the day before (`76f3889`); the pinned nightly test dates made one call catch up 27 days, past the 8 s statement limit → a week at a time (`6d20a9d`). Then pg_net's reply could arrive just after "done" → the test waits up to 30 s for it (`6a24891`). Bounded catch-up added to the price-fix plan (`fd14039`). Friday night's state saved as branch `session-nov8`.
- **Sun Nov 8:** the full local suite (database 2270, unit 428, lint, types) and the end-to-end suite **twice**, 128 of 128 both times; `main` pushed (6a24891), **CI #95** green. Backup by hand `da702a5` (1:22 pm). Dry run, approved by Dad: exactly `20261103000000_rate_help.sql`, then `20261104000000_rate_help_special.sql`; `db push` applied both at 1:24 pm; up to date (56 migrations, latest `20261104000000`). `functions deploy nightly health` at 1:25 pm: **nightly v4, health v6**, both ACTIVE (kid-login v2 and download-backup v1 unchanged).
- **Part 2, Sun Nov 8 (checked read-only at 5:06 pm):** the 4:30 pm run on nightly v4 replied **200** with `done: true` (no prices to fetch on a Sunday, jobs ok through Nov 8, reconcile ok with no problems, badges ok), nothing refused, no alerts; "Nightly done?" true. CI #95 (6a24891) and #96 (ca92b6e, this PROGRESS update) green; both of today's end-to-end runs 128 of 128. **Deploy to GitHub Pages run #9** (ca92b6e) green: the live site serves `index-C99hOtgC.js`, with "Last day", "every $100 earns", "Right now you're earning the special", "Prices usually go up a little each year" and the one fund card ("They go up and down. Over the past year:"); the site answers 200.
- **Next: Monday Nov 9 evening,** the first real price fetch on nightly v4: all three closes stored, Monday's jobs ok, no open alerts, and the Friday Dow buy's close against the official one (onto the correction list if it's off). If prices fail, roll the functions back to nightly v3 and health v5 (from `b51d129`) before 9:00 pm.

### Production session Sat Nov 7, after 11:45 am (planned; Dad, 2026-10-29)

Ships three reviewed branches: `rate-wording` (the rate **?**s and "Last day", two migrations), `price-down-test` (the outage test, the made-up source's switch, test order; it changes the nightly and health functions' shared code, no migration) and `home-learning-text` (the whole inflation note on the Total card and one combined fund card, Dad 2026-11-03; front end only, no migration). Production changes stay outside 4:00–5:00 pm. In order:

1. **Backup by hand** (big-bucks-backups → Actions → Backup → Run workflow), green; note its commit.
2. **Record what's deployed now, for rollback:** `npx supabase functions list` (read-only): each function's version, update time and checksum. Expected today: nightly version 3 (Oct 17, from `b2c8179`), health version 5 (Oct 11, from `77bfa30`), kid-login version 2, download-backup version 1. Rollback = deploy the same functions again from a worktree at that commit (`git worktree add ../bb-rollback <commit>`, then `npx supabase functions deploy nightly health` from it).
3. **Merge** `rate-wording`, `price-down-test` and `home-learning-text` into `main` (PROGRESS.md may need its lines joined by hand), all tests locally, push, CI green.
4. **Dry run**, for Dad's review: it must list exactly `20261103000000_rate_help.sql`, then `20261104000000_rate_help_special.sql`. Stop if it lists anything else.
5. **`db push`**, then a second dry run: "Remote database is up to date."
6. **`npx supabase functions deploy nightly health`**, then the smoke check:
   - `functions list`: both ACTIVE, with new versions;
   - **Health check** by hand (big-bucks-backups → Actions → Health check → Run workflow, Send test alert unticked): green;
   - the nightly with production's own settings: its first real call is the 4:30 pm timer run. After it, check read-only that the call's reply was 200 (not a refusal), Saturday's jobs ran ok and reconcile is ok.
7. **Deploy to GitHub Pages** only after step 6 passes, after 5:00 pm. Check the live bundle has "Last day" and the new **?** lines.
8. **Mon Nov 9 evening**, the first real price fetch on the new function (Saturday and Sunday have no close): Dad asks Buck to check the 4:30 pm run (all three closes stored, Monday's jobs ok, no open alerts). If prices failed, **roll back the functions (step 2) before 9:00 pm**, so the 9:00 pm check and the evening's later runs use the old function.

### Pre-Saturday checks (2026-10-20, Dad's review of deddfa9; built and tested locally, ship with Stage 11's deploy)

- **A. The two notice migrations** (`20261030000000_rate_notice_tips`, `20261031000000_rate_notice_wording`):
  - each replaces only `public.add_rate_unlogged`; the second also adds three glossary rows;
  - neither creates a table, and neither touches the ledger, interest, posting, settlement or balances;
  - against production's version (`20261018060000_audit_minor`), only the notice body's `case` changed; the line inserting the rate row and every check are byte-identical.
- **B. "Matures", not "finishes"** (migration `20261101000000_matures_wording.sql`, wording only):
  - a new **?** "Matures" (shown on the GIC inflation line); "Maturity" and "GIC ladder" reworded only if they still had their original words;
  - the two GIC badges and the badges What's new; `badge_kinds` and `whats_new_features` are append-only with no edit function, so the migration switches their guard off for exactly these rewordings and back on, and checks it's on (`matures_wording_test.sql`, 12 checks);
  - screens: the badge how-to, the GIC choice card, onboarding's banner line, and the learning lines;
  - earned badges store no wording (`badges.details` is `{}` in production); notices already sent keep theirs (test kid only).
  - **Not changed, Dad's call:** the maturity notice "Your {term} GIC finished and earned …" (written by the nightly maturity job, a money function) and the signed agreement's "When a GIC finishes, …" (needs a new agreement version for the girls to sign).
- **C. Supabase's Oct 30 change (no automatic grants on new public tables):**
  - Big Bucks never used those defaults: `20261002040000_rls.sql` switched them off on day one (for functions too), and every table since was granted on purpose.
  - Audit: production (Oct 20 backup's schema) and a fresh local reset have the same 134 grants on every table, view and sequence; locally there are 3 more for `sell_reflections` (Stage 11, not in production yet). Functions match too, apart from Stage 11's new ones. Default privileges match.
  - anon: no table, view or sequence; one function, `ping` (the health check).
  - `20261029000000_learning.sql` already grants `sell_reflections` explicitly (`revoke all`, then `select` to authenticated and service_role), so it wasn't edited (committed migrations stay as they are). backup_reader's SELECT comes from the project's own default privilege, not Supabase's, and is restated in the next migration.
  - New migration `20261102000000_explicit_grants.sql`: every table, view and sequence's grants written out, generated from the audit. A reset with it gives the same 137 grants as without it: a no-op, and on production too.
  - New test `explicit_grants_test.sql`: exact grants per role for every object; nothing for anon or PUBLIC; SELECT only; anon runs only `ping`. A probe table created without grants fails it.
  - The restore drill loads the backup's `schema.sql`, which carries every GRANT. ~~So restores keep production's grants.~~ **Wrong, found Dec 26:** it doesn't carry the defaults production switched off, so a restore into a new project left everything open. Fixed Dec 26 (Stage log).
  - The Supabase CLI is pinned to exactly 2.119.0 (`package.json`; CI runs `npm ci`). Its local images still carry Supabase's old defaults for `supabase_admin`, but our tables are created by `postgres`, whose defaults our migration already sets. A CLI update is a deliberate change, and the grants test shows any difference.
  - CLAUDE.md now says: every migration that creates a table, view or sequence grants it in the same file.
- **Saturday's dry run should list five migrations, in this order:** `20261029000000_learning.sql`, `20261030000000_rate_notice_tips.sql`, `20261031000000_rate_notice_wording.sql`, `20261101000000_matures_wording.sql`, `20261102000000_explicit_grants.sql`.
- **Tests (local):** pgTAP **2239 of 2239**; Vitest **413 of 413**; Playwright **127 of 127**. No money logic changed (wording and grants only), so the time machine runs in CI.
- **Not deployed.** No production changes; production was only read (the Oct 20 backup).

### Beta fixes (2026-10-19, from Dad's 7 pm checks; built and tested locally, ship with Stage 11's deploy)

- **Passed in the beta:**
  - Friday's TSX buy settled at Oct 19's close: 0.43614795 units at $57.32 = $25.00.
  - The 1-month GIC special (5.0%, Oct 26 to Nov 1) and its notice.
  - The scheduled savings cut (2.0% → 1.0% from Oct 26), on Settings and the kid side.
- **1. Settings went blank while typing a new deposit cap.**
  - **Root cause:** while what's typed isn't a whole amount yet (one key added to or removed from "1,000"), the change box worded its button from the cap's starting text, "1,000". That's dollars for reading, which the money formatter (whole cents only) rightly refuses, so it threw. With no error boundary anywhere, React cleared the whole page.
  - **Fix:**
    - the button's words now come from the parsed starting value, or a neutral "Check the value first" (`buttonWords`);
    - a new app-wide safety net (`ScreenBoundary`) shows "Something went wrong on this screen" with Go back and Go to the start, never a blank page.
  - **Other boxes:** the inflation, yield, expiry, switch and note boxes already kept parsed starting values, so only the cap could crash. Rates and specials word their button from the database's preview.
  - **Tests:**
    - `settingInputs.test.ts` (empty, part-typed, typos and normal values for the cap, percents and days);
    - `ErrorBoundary.test.tsx`;
    - `settings.spec.ts` "typing into the cap, a rate and a special, key by key, never blanks the screen".
  - **Nothing was written to production:** typing only ever runs a preview, which is rolled back. A change is saved only when Dad taps Yes. The latest backup (`343ff4e`, 7:00 am Oct 19) has just the original cap row and no cap change in the parent log, but it was taken before the crash; the next morning's backup will show the evening.
- **2. A wrong tip on the savings cut notice.** It said "Tip: GICs bought before then keep today's rates.", which nudged a kid toward a 1-month GIC at 2.5% just before a 5.0% special started.
  - **Fix:** migration `20261030000000_rate_notice_tips.sql` replaces only the notice wording in `add_rate_unlogged`:
    - savings changes get "This doesn't change GIC rates. A GIC keeps the rate it was bought at until it finishes.";
    - a GIC cut gets "Tip: a {term} GIC bought before {date} keeps today's {rate}.", only for that term and only when today's rate holds until then.
  - Notices are stored when sent, so the Oct 19 test notice keeps its words.
  - **Tests:** `rate_notice_tips_test.sql` (16 checks: savings cut alone, savings raise alone, GIC cut alone, GIC raise alone, GIC special alone, tonight's savings cut with a 1-month special the same day, a GIC cut with a special between, and a cut for one term while another term has a special). Updated: the two tests that quoted the old tip, and `parent_approvals_test`'s pinned fingerprint of `add_rate_unlogged` (changed on purpose; noted there).
  - **Saturday's dry run:** now five migrations (see the pre-Saturday checks above).
- **3. Fund names next to ETF prices:** proposed only (in the report to Dad), not changed.
- **Tests (local):** pgTAP **2215 of 2215**; Vitest **408 of 408**; time machine **18 of 18**; Playwright **127 of 127**.
- **Not deployed** (Dad: these ship with Stage 11's deploy, step 6). No production changes.
- **Dad's review (2026-10-19, approved with changes), built the same evening:**
  - **Safety net wording:** kid screens end "...tell Mom or Dad what you were doing."; Dad's screens (everything under /parent, "View as" included) end "...note what you were doing and tell Buck." (`errorText.ts`, tested in `ErrorBoundary.test.tsx`).
  - **Rate notices** (migration `20261031000000_rate_notice_wording.sql`, again only the notice wording in `add_rate_unlogged`):
    - "until it matures" instead of "until it finishes" on the savings line;
    - a GIC increase adds "A {term} GIC bought from {date / today} gets {new}." after the locked-in line, only when nothing contradicts it: no special for that term on its first day, and no other change or special for that term already planned after it;
    - `rate_notice_tips_test.sql` now has 22 checks (a raise today, a raise on a later day, a raise with a special overlapping, a raise with a later cut planned); the fingerprint in `parent_approvals_test` updated on purpose again.
  - **Fund names:** the kid screens say "Dow Jones fund (DIA)", "Nasdaq-100 fund (QQQ)" and "TSX fund (XIC)" (`src/kid/fundNames.ts`): Home's fund cards and mix, Buy / Sell (picker, an "About the {fund}" line with its **?**, the questions, Done, the one-trade-a-day note), Graphs (legends, tables, "Price of one unit of XIC" with the **?**; the fund buttons keep the short name to fit a phone), and the learning lines. Each label is a new glossary term with its **?** text (same migration). Notices, history lines and database errors keep the short name.
  - **Saturday's dry run:** see the pre-Saturday checks above (five migrations).
  - **Tests (local):** pgTAP **2221 of 2221**; Vitest **413 of 413**; Playwright **127 of 127** (Home, Graphs and Buy / Sell checks now expect the new labels; Home opens the TSX fund's **?**). No money logic changed (notice wording and screen labels only), so the time machine runs in CI.
  - **Checked (2026-10-20):** the Oct 20 7:00 am backup (`3a0f5d1`) still has only the original cap row ($1,000 from Jan 1), and the parent log since Oct 19 shows only the two rate saves (7:32 and 7:33 pm). No cap change reached production.

### Stage 11 — Learning features, statements and view modes (done 2026-10-25; in production for test accounts only since 2026-10-24)

- **Plan:** `docs/plans/stage11-plan.md`, approved by Dad 2026-10-17 with A–H as recommended, plus five additions:
  1. Fund gains worked out on their own; the identity tested against the graph; a mutation test.
  2. The interest-timing rule stated and tested.
  3. "GIC interest is paid when each GIC finishes" on the what-if.
  4. "Mom and Dad can see this." on the reflection box.
  5. No What's new for features already on when a girl signs up.
- **Production waits for Stage 10's step 10** (tonight's badge job, read from tomorrow morning's backup).
- **Found while building (no decision needed, each noted in the plan or MESSAGES):**
  - "Inflation" and "GIC ladder" were already in the glossary (Stage 1); their existing wording is used.
  - Selling by amount takes exactly that amount's worth of units (units rounded down, Dad's Stage 2 decision), so a $40.00 sale pays exactly $40.00. My first hand-worked test answer ($40.01) was wrong; the engine was right.
  - October's savings interest is dated Nov 1, so it belongs to November's statement. A statement is ready once its month is over and its jobs are done, so October's is ready on Nov 1.
- **Built:**
  - **Migration `20261029000000_learning.sql`:**
    - six switches (`feature_list`) and six What's new rows;
    - `sell_reflections` (append-only; RLS her rows or the parent; cleared by the pre-launch reset) with `kid_save_reflection` and `kid_reflections`;
    - `kid_features` (all switches in one call), `kid_view_mode`, `kid_set_view_mode`;
    - statements: `statement_fund_gains` (on its own), `statement_figures`, `statement_ready`, `kid_statement_months`, `kid_statement` (never shows numbers that don't add up);
    - `kid_what_if`, `kid_market_compare`, `kid_inflation`;
    - "View as" reads (`parent_view`).
  - **No money function changed** (Dad's condition, checked by `learning_test.sql` and `statements_test.sql`). Only three existing functions are replaced, and their diffs are additions:
    - `feature_list` (the six names);
    - `prelaunch_tables` (`public.sell_reflections`);
    - `parent_view` (the new reads).
  - **Screens:**
    - Home: "What will it buy? 💡" with a line on each option, the basic view, and "Your statements" plus the view switch at the bottom;
    - Graphs: What if? and Markets tabs; the basic view shows three graphs (plus What if?);
    - the Statements page with print;
    - "Why did you sell?" after a fund sale, and "Why I sold" in her history;
    - all of it in "View as", read-only.
  - **Docs:** MESSAGES §14 (draft for Dad's review), the plan.
  - **Local tools:** the demo switches the six features on for test accounts. The time machine checks every statement and the what-if against the reference model, which got an independent statement and what-if.
- **Tests (local, 2026-10-17):**
  - **`supabase test db`:** 42 files, **2199 of 2199** pass.
    - New: `statements_test.sql` (40 checks):
      - a real October and November through the engine, with known answers for every line;
      - the interest timing (Home, the graph and the statement agree; accruing interest is never in total worth; October's interest is on November's statement);
      - the identity for every account and month, and against `daily_balances`;
      - a ledger line from nowhere caught; numbers never shown when they don't add up;
      - RLS; and **the mutation test** (a Fund gains that forgets sales fails the identity check).
    - New: `learning_test.sql` (66 checks):
      - the what-if's known answers (savings, a special, a renewal, a split, a dividend, a withdrawal);
      - markets (a split isn't a fall); inflation; the reflection (refusals, once only, the sell untouched, RLS, append-only);
      - view modes; the switches;
      - What's new for a girl who signs up with features on (none) and for one switched on later (once);
      - no money function mentions any of it.
    - Updated: `rls_test`, `schema_test`, `settings_screen_test` and `stage5_backups_test` (the reset clears 18 tables).
  - **`npm test`:** 28 files, **383 of 383** pass. New: `learnText.test.ts` (20 checks): wording that never scolds (each check also proves it would catch the word), the GIC "still growing" line, the reflection's notes, statements and inflation wording (including Dad's 2026-10-17 note under each statement: "Your October interest is paid on Nov 1, so it shows on your November statement."), and which graphs each view shows.
  - **Time machine:** **PASS, 18 of 18**. Money is unchanged and matches to the cent. New: all 24 statements (2 kids × 12 months) match the model's own statements, every line and the identity, to the cent; the what-if matches for both kids (all three cases).
  - **Playwright:** **126 of 126** pass. New: `learn.spec.ts` (19 tests): the inflation toggle, What if? (gentle wording), Markets, a statement against the graph and its print layout, "Why did you sell?" after a real sell then in her history, the basic view (three graphs plus What if?, the simple statement) and back, "View as", and every new screen at 6 sizes in both views with large text. One fix came from it: basic mode now lays its cards out in one plain column (Home's named areas had squashed a card).
- **Production (2026-10-24 and 25): steps 1–10 done; restore drill PASS on `3f97db9`.**
  1. Step 1 from the 7:00 am Oct 18 backup `6b0833b` (every Oct 17 nightly job ok, outbox empty).
  2. **Backup by hand** (Dad, run #32, 12:02 pm, 59 s): `6a0847b` "Backup 2026-10-24: 36 tables, 1207 rows, 14 ledger rows". Key tables: accounts 1, transactions 14, interest_accruals 13, gic_holdings 3, requests 10, rates 9, settings 13, fund_prices 582, parent_actions 14, notifications 15, badges 2, badge_kinds 6, glossary 55, whats_new_features 3, agreement_signatures 2.
  3. **Dry run** (12:05 pm, approved by Dad): "Would push these migrations: 20261029000000_learning.sql, 20261030000000_rate_notice_tips.sql, 20261031000000_rate_notice_wording.sql, 20261101000000_matures_wording.sql, 20261102000000_explicit_grants.sql"; no seeds, no roles.
  4. **`db push`** applied all five. A second dry run: "Remote database is up to date." `migration list`: 54 local, 54 remote, no mismatch, latest `20261102000000`.
     - Checked read-only (`db dump` of production's schema and data; the data dump was deleted after reading):
       - all four append-only guards on `badge_kinds` and `whats_new_features` are enabled (no `DISABLE TRIGGER` in the dump);
       - grants are exactly the Oct 20 ones plus `sell_reflections` (SELECT for authenticated, service_role, backup_reader): 136 table, view and sequence grants, identical to a fresh local rebuild; anon has none; anon's only function is `ping`;
       - `sell_reflections` exists with 0 rows; the glossary has 59 entries (the three fund labels and "Matures" added; "Maturity" and "GIC ladder" reworded); both GIC badges and the badges What's new say "matures"; nine What's new screens.
  5. **No Edge Function deploy needed:** nothing in `supabase/functions` changed since Stage 10, and each deployed function (nightly Oct 17 2:17 pm, health Oct 11, kid-login and download-backup Oct 10) is newer than its code.
  6. **Deploy to GitHub Pages run #8** (`dc1b2e4`, after CI #65 passed) at 12:27 pm: the live site serves `index-TNo2mwEy.js` (was `index-5p2Df2yK.js`), with "TSX fund (XIC)", "Price of one unit of", "tell Mom or Dad", "tell Buck", "Check the value first" and "matures"; the login screen loads, every app file 200 (only `favicon.ico` 404s, unused: the icon is an SVG). Parent and kid logins: Dad's phone test.
  7. **Backup by hand** `3f97db9` (12:29 pm, 37 tables, 1218 rows, 14 ledger rows): `sell_reflections` 0 rows; `whats_new_features` 9 (the 3 earlier plus Stage 11's 6); glossary 59, with the three fund labels and "Matures".
  8. **The switches** (Dad, Settings, 12:31–12:32 pm), checked read-only from production (`db dump`, deleted after reading):
     - Inflation, What if?, Compare the markets, Reflection, Statements and View modes: each "Test accounts only" from Oct 24 (settings rows 33, 36, 39, 42, 45, 48), one `set_setting` log line each.
     - Unchanged: Make it yours and Badges ("Test accounts only" since Oct 17).
     - Wish List was switched **off** at 12:31:05 pm and back to "Test accounts only" at 12:31:29 (rows 26 and 30, both logged); it ends as before. Nothing else happened in those 24 seconds: no notices, Wish List rows or goals that day, and no cancellations.
     - What's new cards are created when a kid opens the app (`whats_new()`), so none were sent yet. Production has one account, the test kid (`is_test`), so no card can reach a non-test account. She has already seen the Wish List one, so it won't repeat; the six new ones will appear on her next visit.
  9. **Dad's phone test on the new build (Oct 24 afternoon): passed.**
     - The test kid saw the six new What's new cards; the Wish List card didn't come back.
     - "TSX fund (XIC)", "Dow Jones fund (DIA)" and "Nasdaq-100 fund (QQQ)" on Home, Buy / Sell and Graphs; their **?** texts open.
     - "Matures" on the badges and the GIC inflation line; the "Matures" **?** opens.
     - Inflation, What if?, Compare the markets, Statements (with October's interest line) and View modes (portrait and landscape) all OK.
     - Reflection not tested: it needs a sell, skipped to keep the Oct 27 test setup.
     - Parent cap box: typed, deleted to empty, the screen stayed up; cancelled without saving.
     - No buys, sells, approvals or settings saved.
  - **Restore drill on `3f97db9` (Oct 24, after the deploy, at Dad's request): PASS.** 42 of 42 tables match row for row (`sell_reflections` included), and the test kid's 10 balances match to the cent and unit. `after_restore()` reported the usual lines for a new project: the login key made new (PINs to reset), the nightly function's Vault key and the GitHub token to set again. The drill copy was removed; production wasn't touched.
  10. **Step 10, from the Oct 25 7:00 am backup `de87b29`** (37 tables, 1268 rows, 14 ledger rows; read-only):
      - The Oct 24 nightly run (4:30 pm) on the new build: interest (for Oct 23), expire, splits, settle, dividends, notes, gic_maturity, auto_move, monthly and rate_notices all ok; reconcile ok (1 account, no problems, no new alerts, jobs done through Oct 24); badges ok (nothing new to award). Interest for Oct 24 says "waiting: the day isn't over yet", as every night: a day's interest is worked out the evening after (Oct 22 and Oct 23 went the same way).
      - Alerts: none open (the last, Oct 12's, was resolved the same day).
      - Production at `20261102000000_explicit_grants` (`migration list`: 54 local, 54 remote, no mismatch).
      - The six Stage 11 switches are still "Test accounts only" (settings rows 33–48); Make it yours, Badges and Wish List unchanged; no cancellations and no parent actions since the switches.
  - **Why the table counts differ** (36 at 12:02 pm, 42 in the drill): the backup's "tables" counts only the app's own tables in public and private, not views. `6a0847b` (before the push) has 35 public + 1 private = 36; `3f97db9` (after it) adds `sell_reflections`: 37. The drill also checks the backup's 5 "other" tables, the logins and photo storage (`auth.users`, `auth.identities`, `auth.mfa_factors`, `storage.buckets`, `storage.objects`): 37 + 5 = 42. Stage 10's drill had 35 + 5 = 40. `wishlist_photos` (restored from its own CSV) is one of the 37; the three views (`account_balances`, `fund_positions`, `gic_positions`) aren't counted anywhere.
- **Stage 11 is done** (2026-10-25). In production for test accounts only since 2026-10-24; the girls get it at Stage 12, when every phase 2 feature goes on for everyone. Reflection wasn't phone-tested (it needs a sell; kept for the Oct 27 test setup).
- **Phone test, then Nov 1:** in the plan (section 11). On Nov 1, October's statement appears.

### Stage 10 — Make it yours and badges (done 2026-10-18; in production for test accounts only since 2026-10-17)

- **Plan:** `docs/plans/stage10-plan.md`, approved by Dad 2026-10-16 with A1, B, C, D, E (top hat and bow, for now), F (Dashboard alert only), G (retroactive) and H, plus one change:
  - **No event checks inside money functions.** After a money call succeeds, the app makes a separate call: `kid_check_my_badges()` after her GIC purchase or renewal, and `parent_check_badges()` after Dad approves a deposit or changes the Badges switch.
- **Changes from the plan, found while building (for Dad's OK):**
  - **Grape and Forest are a little deeper:** #8E24AA and #1B5E20, not #9C27B0 and #2E7D32. The gold "Watch your bucks grow." on her colour failed 4.5 : 1 with the planned shades (4.37 and 3.56); now 4.88 and 5.46.
  - **The lion replaces the otter:** Fluent's otter lies on its back, so no hat sat on it.
  - **No moose drawing was needed:** Fluent Emoji has one. Only the party hat is ours (Fluent has none).
  - **A finished GIC stops counting as a ladder rung on its maturity day**, even while its money waits for her choice.
  - **The pictures aren't minified** (no new tool): 620 KB in all, compressed by GitHub Pages and cached for offline use.
  - **`goals.reached_at` is left alone:** the crown's badge row holds the goal and the day instead.
- **Built:**
  - **Migration `20261028000000_badges.sql`:**
    - `badge_kinds` (the six badges, their accessories and words; append-only reference data);
    - `badges`: `award_key` (unique, like `posting_key`), `earned_on`, links to the GIC, goal or fund; append-only;
    - `goals.first_target_cents` (the price when set; a trigger keeps it);
    - the allowed colours and animals, checked on `accounts`;
    - the rules (`badge_rules`), `award_badges`, `check_badges_through` (server only), `kid_check_my_badges`, `parent_check_badges` (MFA, logged as `check_badges`), `kid_look`, `kid_set_look`, `kid_badges`, `parent_looks`;
    - "View as" reads `kid_look` and `kid_badges`;
    - the health check skips `badge_check_failed`;
    - the glossary's "GIC ladder".
  - **No money function changed** (Dad's condition). The migration creates or replaces no money function and writes no money table. Its only two replacements are read-only, and their diffs are just these lines:
    - `health_check`: `and al.kind::text <> 'badge_check_failed'` added to the alert query;
    - `parent_view`: the `kid_look` and `kid_badges` reads added.
    - `badges_test.sql` also checks that none of 25 money functions mentions badges.
  - **The nightly function** calls `check_badges_through` last, after `nightly_status`, in its own call inside a try/catch (step 5).
  - **Screens:**
    - Home's avatar card ("Make it yours", "Your badges");
    - the picker (`/kid/look`) and her Badges screen (`/kid/badges`), both in "View as" too, read-only;
    - onboarding step "Make it yours";
    - What's new "Show me" for both features;
    - her avatar next to her questions;
    - Dad's Dashboard (avatars and badges) and Approvals (avatars on question cards);
    - the avatar sheet (`/avatar-sheet`, pictures only, no data).
  - **Pictures:** `public/avatars/` (16 animals, 6 accessories, Microsoft's MIT licence, `ATTRIBUTION.md`).
  - **Docs:** MESSAGES §13 (draft for Dad's review), SPEC "Make it yours and badges (Stage 10)", RUNBOOK (the badge alert, nightly step 5).
  - **Local tools:** the demo switches both features on for test accounts and runs the badge check in its nightly. The time machine does the same, plus the app's own checks after GIC purchases and approvals.
- **Tests (local, 2026-10-16):**
  - **`supabase test db`:** 40 files, **2093 of 2093** pass.
    - New: `badges_test.sql`, 114 checks:
      - each badge rule, with the cases that must not award one (9.9%, a partial sell, a sell request waiting, under $10, weekly closes, a split, 3 GICs on one date, a broken rung, $0.99, dividends and corrections, a goal already reached or reached by lowering its price, an ended goal);
      - once only; previews; the switches; history counting when Badges goes on;
      - "Updating…" making a kid wait; a forced failure that leaves money and other kids alone and is caught the next night; the health check ignoring the badge alert;
      - no money function mentioning badges; her look; RLS, grants and append-only.
    - Updated: `rls_test`, `schema_test`, `parent_approvals_test` (the new table, the new logged function).
  - **`npm test`:** 27 files, **363 of 363** pass. New: `look.test.ts`, 65 checks:
    - every colour's contrast (white text, the gold tagline, on the page);
    - the lists match the database's; every picture and the licence exist;
    - every accessory on every animal stays inside the circle, with a margin (each corner of what you see of it, rotation included);
    - nothing shrinks below 70% to fit, and the moose wears everything at full size. Updated: the onboarding steps test.
  - **Playwright:** **107 of 107** pass.
    - New: `look.spec.ts`, 11 tests:
      - the avatar sheet;
      - the picker;
      - her badges;
      - three GICs through the real Buy / Sell screens giving the GIC ladder;
      - "View as";
      - every size with large text (6 tests).
    - `settings.spec.ts` now also checks that switching Badges on gives Sky her July First GIC, logged once.
  - **Time machine:** **PASS, 16 of 16** (the simulated year, run locally on the final code). Money still matches the reference model to the cent. Two new checks: the 9 badges given over the year match an independent model of the rules, each on the expected day, once, with one notice ("Cool in a drop" came from the crash); and every badge check ran without a failure (360 nightly checks after reconcile, 21 checks after a GIC purchase, renewal or approval). Report: `docs/TIMEMACHINE-REPORT.md`.
- **Dad's sheet review (2026-10-17), fixed:**
  - **Moose:** hats bigger and on top of its head in front of the antlers; the bow by the ear at an antler's base; sunglasses sized to its eye.
  - **Hedgehog:** everything bigger, on top of its head; the sunglasses clearly visible.
  - **Clearance:** an accessory that would touch the circle's edge is drawn a little smaller from its base, so it still sits on the head. It shrinks to 72–78% at most, for the tall party hat and top hat on the owl and frog. A test checks every combination (above).
  - The sheet page takes `?animals=moose,hedgehog` for a closer look.
- **Dad to review before any switch goes on in production:**
  1. MESSAGES §13 (all the wording).
  2. The avatar sheet (`test-results/avatar-sheet.png`, sent in chat).
  3. Grape and Forest a little deeper, and the lion instead of the otter (above).
- **Production, Sat Oct 17, 2026** (each step after Dad's OK, all between about 1:40 and 3:00 pm Alberta time):
  1. **Last night, from backup `280522f`** (Backup 2026-10-17: 35 tables, 962 rows, 8 ledger rows):
     - every Oct 16 job was OK; the market-move note waited one round and was OK at 5:00 pm;
     - Oct 16's interest was waiting for the day to end, as normal; Oct 15's was OK;
     - the last nightly call went out at 5:00 pm Oct 16;
     - all 31 outbox rows were sent (today's two morning starts got 204); no open alerts.
  2. **Backup by hand:** green (the one above).
  3. **Dry run:** listed only `20261028000000_badges.sql`.
  4. **`db push`** applied it at 2:16 pm; a second dry run said "Remote database is up to date."
  5. **`functions deploy nightly`** at 2:17 pm.
  6. **Deploy to GitHub Pages run #7** (`b2c8179`) at 2:19 pm. The live site serves the pictures, the licence, both badge checks and the $10 ladder wording.
  7. **Backup by hand** `1bf8d06` (36 tables, 969 rows, 8 ledger rows): `badge_kinds` 6, `badges` 0, `goals.first_target_cents` present. "GIC ladder" was already in the glossary (since Stage 1), so its existing wording is the badge's **?**; MESSAGES §13 now quotes it.
  8. **The switches:** Theme colours and avatars, then Badges, both "Test accounts only". **Dad's phone test as test_kid passed:**
     - the picker (puppy and party hat; her colour on the header and buttons, never on the option colours);
     - the bell: First GIC, "You earned this on Oct 15. Badges just arrived!";
     - her Badges screen: the date, five still to discover, no counts;
     - "View as" read-only; the Dashboard card with her avatar and badge;
     - the GIC ladder after a $10 3-month and a $10 6-month GIC, with its top hat wearable.
  9. **Backup by hand** `d8a6e14` (Backup 2026-10-17: 36 tables, 990 rows, 10 ledger rows):
     - `badges` has 2 rows: First GIC (earned Oct 10, her $20 3-month GIC; given 2:26 pm by Dad's check after the switch) and GIC ladder (earned and given 2:32 pm, 0.2 s after her $10 6-month GIC, by her app's own check). The 6-month made the third date, after Nov 15 and Jan 10.
     - Their notices: "You earned this on Oct 10. Badges just arrived! Your animal can wear a party hat now." and the ladder's usual words.
     - The log: the two switch rows and one `check_badges` row ("…gave First GIC to Test Kid.").
     - Only one GIC was bought today (the 6-month); a 3-month buy, if tried, didn't go through. No money was affected.
     - **Restore drill on this backup: PASS.** 41 of 41 tables match row for row, and the test kid's 6 balances match to the cent and unit. `after_restore()` gave the usual lines for a new project (Vault keys, PINs).
  10. **The next night, from this morning's backup `6b0833b`** (Backup 2026-10-18: 36 tables, 1011 rows, 10 ledger rows; taken 7:00 am Sun Oct 18), read-only. Last night's run (Oct 17, nightly call at 4:30 pm, sent):
     - every money job for Oct 17 was OK the first time: expire, splits, settle, dividends, notes, GIC maturity, auto-move, monthly, rate notices;
     - Oct 16's interest was OK (finished in that run). Oct 17's waits for the day to end, as every night; tonight's run does it;
     - `reconcile` for Oct 17 was OK, no problems (and Oct 14, 15 and 16 too);
     - **then `badges` for Oct 17 was OK**, at 4:30:29 pm, after reconcile (4:30:28 pm): the test kid checked, nothing new, none skipped, none failed;
     - no `badge_check_failed` alert ever (alerts: 4 in all, none open); the outbox has nothing waiting (33 rows, all sent).
- **Stage 10 is done** (2026-10-18). The girls get both features at Stage 12, when every phase 2 feature goes on for everyone.
- **The planned production steps** (kept for the record):
  1. Check tonight's nightly run is finished (Dashboard) and the outbox is empty.
  2. Take a backup by hand (big-bucks-backups → Actions → Backup → Run workflow). It must be green.
  3. `supabase db push --dry-run` lists only `20261028000000_badges.sql`.
  4. `supabase db push`, then the dry run again: "Remote database is up to date."
  5. `supabase functions deploy nightly`.
  6. Push to `main`: CI green, then Deploy to GitHub Pages green.
  7. Take a backup by hand: `counts.json` lists `badge_kinds` (6) and `badges` (0).
  8. Settings: Make it yours → Test accounts only; then Badges → Test accounts only. Then the phone test below.
  9. Take a backup by hand, then `npm run restore:drill -- <that backup>`. It must PASS.
  10. The next evening: `job_runs` has a `badges` row, ok, after `reconcile`; every money job is ok as before.
- **Phone test as test_kid (after step 8):**
  1. Sign in as test_kid. Two What's new cards ("Make it yours", "Badges"): Show me opens each screen.
  2. The bell: "🎉 Badge: First GIC!" saying "You earned this on Oct 15. Badges just arrived!"
  3. Home → tap the avatar circle. Try each colour (the header and buttons change; savings, GIC and fund colours don't). Pick an animal and the party hat → Looks great!
  4. Large text (Android Settings → Display → Font size and style → largest), then landscape: nothing cut off. Put the text size back.
  5. Home → 🏅 Your badges: First GIC with its date; five "Still to discover".
  6. GIC ladder: Buy / Sell → $10.00 into a 3-month GIC, then $10.00 into a 6-month GIC. With the Oct 15 one-month GIC, that's three dates: the top hat arrives right after.
  7. Goal reached (from about Oct 23): set the Oct 16 wish's price to her total + $5, make it her goal, ask for a $10.00 deposit, and approve it on your phone: the crown.
  8. "Something looks wrong?" on any line: her avatar next to it, and on your Approvals card.
  9. Your phone → View as test_kid: same colour, animal, hat and badges; nothing can be changed. Your Dashboard card shows her avatar and badges.
  10. By themselves: Kept it to the end on Nov 15's evening; First dollar of interest probably with Dec 1's interest. Cool in a drop needs a real 10% fall: proven by the tests and the time machine.
- **Known issues:** none open. `supabase test db` still expects a freshly reset local database.

### Stage 9 — Wish List and goals (2026-10-16, in production for test accounts only)

- **Plan:** `docs/plans/stage9-plan.md`, approved by Dad 2026-10-16 with A1 (photos in the database), B1 (one goal at a time) and C1 (savings-rate projection, 5-year limit), plus four conditions:
  - backup growth measured over 30 days, with photos in their own file;
  - no photo bytes in the list;
  - a gentle line when funds drop;
  - production outside 7:00–11:45 am and 4:00–5:00 pm, with a dry run first.
- **Nothing touches money:**
  - no writes to the ledger, rates or settings;
  - no change to the nightly or morning jobs;
  - nothing reaches outside the database.
  - So the local time machine wasn't run; CI runs it on every push.
- **Built:**
  - **Migration `20261027000000_wishlist.sql`:**
    - the `wishlist_photos` table (RLS: her own rows, or the parent);
    - `wishlist_items.wait_from`, its limits, and one goal at a time; `goals.ended_at` and `ended_how`; `photo_url` dropped (nothing ever wrote to it);
    - kid functions `wish_add`, `wish_update`, `wish_set_photo`, `wish_remove_photo`, `wish_reorder`, `wish_done`, `wish_make_goal` and `wish_stop_goal`, and the reads `kid_wishlist`, `kid_goal` and `wish_photo`;
    - for Dad, `parent_wishlists` and `parent_wishlist_mark` (MFA, logged as `wishlist_mark`);
    - `parent_view` reads `kid_goal` for "View as"; `prelaunch_reset` clears `wishlist_photos`.
  - **The Wish List tab** (`src/kid/wishlist/`):
    - add or change a wish, with stars, Move up / Move down, progress and the projected words;
    - the "funds went down" line;
    - a link shown as its site name, with Open link ↗;
    - photos shrunk on the phone;
    - "Still want this?" and switching goals;
    - I got this / Remove, and the Done list.
  - **Other screens:**
    - Home's goal card;
    - onboarding step 3, "Your first wish";
    - Dad's **Wish lists** tab, with the "Got it" marker.
  - **Docs:**
    - the wording in MESSAGES §12;
    - SPEC's "Wish List and goals (Stage 9)" section;
    - BUILD-PLAN and SPEC updated for A1;
    - RUNBOOK's rebuild step now loads the photos CSV.
  - **Backups:**
    - `OWN_FILE_TABLES` keeps `wishlist_photos` out of `data.sql`. The photos stay in `csv/public.wishlist_photos.csv`, and `counts.json` still checks every row.
    - The restore drill loads them back with `\copy`.
    - `npm run backup:growth` measures repo growth on the local copy.
- **Tests (local, 2026-10-16):**
  - **`supabase test db`:** 39 files, **1979 of 1979** pass.
    - New: `wishlist_test.sql`, 162 checks: the 7-day rule, the switch, limits, links, photos, known answers for progress and the projection, the funds-drop line, one goal at a time, RLS on items, photos and marks, the marker invisible to kids, logging and grants.
    - Updated: the rls, schema, parent_approvals and stage5_backups tests (the reset clears photos and marks).
  - **`npm test`:** 26 files, **294 of 294** pass. New: the wording, links, photo shrinking, and the drill's photo file.
  - **Playwright:** **96 of 96** pass.
    - New: `wishlist.spec.ts`, 6 tests, with both wish list screens checked at 6 sizes, with normal and large text.
    - Fixed: three older specs (approvals, settings, onboarding) read Dad's newest log row before his save landed. They now wait for the screen's "Done." first. This was a race in the tests, not an app bug.
  - **Restore drill with 30 photos:** **PASS**. 40 of 40 tables match row for row, and every balance matches to the cent.
  - **Backup growth** (30 daily backups, 30 photos, 10 photo changes):
    - photos in their own file: 6.5 MB packed (bundle 6.5 MB, one day's folder 8.9 MB);
    - photos inside `data.sql`, for comparison: 17.3 MB (one day's folder 16.6 MB).
- **Known issues:** `supabase test db` expects a freshly reset local database, as in CI. After the end-to-end tests or the demo, run `supabase db reset` first.
- **ACCEPTANCE:** tick "Wish list items can be added and reordered, and become goals only after 7 days" once Dad has proven it on production with the test kid. Day 7 is about Oct 23 for a wish added Oct 16.
- **Production, done 2026-10-16** (each step after Dad's OK, all between about 6:00 and 7:30 pm Alberta time). Times below are Alberta time; the backup names use the UTC date (Oct 17).
  1. **Backup scripts:** big-bucks-backups `dcac7e0`, only `scripts/backup.ts` and `scripts/guards.ts` (+28 −5). They were pushed as Dad from a scratch clone, not his sync clone. Checked first: the repo's old copies matched Big-Bucks before Stage 9, so there was no drift. Dad reviewed them; nothing to install on his PC (`sync-backup.ps1` is unchanged).
  2. **Backup #11 by hand:** green. "Backup 2026-10-17: 34 tables, 941 rows, 8 ledger rows". This proved the new script on a database with no photo table yet.
  3. **Dry run:** listed only `20261027000000_wishlist.sql`.
  4. **Before the push, read from Backup #11 (6:14 pm):**
     - every Oct 16 job was OK, plus Oct 15's interest; the market-move note waited one round and was OK at 5:00 pm;
     - the last nightly call went out at 5:00 pm;
     - all 29 outbox rows were sent.
     Then `db push` applied the migration, and a second dry run said "Remote database is up to date."
  5. **Backup by hand:** green, 35 tables. `counts.json` lists `public.wishlist_photos` (0 rows), its CSV holds just the header, and `data.sql` has no photo rows.
  6. **Deploy to GitHub Pages:**
     - run #5 deployed `e854155`;
     - Dad's phone test then found that a card showed no goal option before day 7, and showed a goal date on a wish with no price;
     - fixed screen-only in `f38a6c9` (each card says when it can be her goal, "Edit", "See photo"; CI #53 green; no migration);
     - Deploy run #6 shipped it, and the live bundle has the new wording.
  7. **The switch:** Dad switched the Wish List on for test accounts only in Settings, then tested on his phone as the test kid.
  8. **Backup with photos, by hand:** "Backup 2026-10-17: 35 tables, 957 rows, 8 ledger rows" (`1bc18f4`).
     - `csv/public.wishlist_photos.csv` holds **2** rows: Dad's new photo (7:20 pm) and one from his first test (6:37 pm, on a wish now in the Done list). Both are JPEGs: 72 KB and 73 KB, with 6 KB and 7 KB thumbnails.
     - `counts.json` agrees (2 rows), and `data.sql` has no photo rows.
     - **Restore drill on this real backup: PASS.** 40 of 40 tables match row for row (photos included, checked by each row's checksum, so the bytes match), and the test kid's 6 balances match to the cent and unit. `after_restore()` reported the usual lines for a new project: Vault keys to set again, and the PINs to reset.
- **Day-7 test (Dad, Oct 25, as the test kid on production): passed.**
  - The first wish offered "Still want this?"; Dad made it her goal. Home shows the goal card with its progress bar, "You're x% of the way there" and the projected words.
  - The second wish behaved correctly: the switch prompt, and "Can be your goal from …".
  - Tablet portrait, landscape and large text all OK.
  - **Move up (Dad, Oct 25):** the second wish moved to first, the order stayed after closing and reopening the app, and the goal on Home was unchanged; moving it back worked too.
  - **ACCEPTANCE ticked** (2026-10-25): "Wish list items can be added and reordered, and become goals only after 7 days".
- The girls get the Wish List at Stage 12, when every phase 2 feature goes on for everyone.

### Stage 12 — Launch prep (not started)

- **Dad's rule (2026-10-09):** "Before creating the girls' real accounts: a fresh read-only audit scoped to changes since the third pre-launch audit."
- **To finish before Stage 12** (Dad, 2026-10-09):
  - the parent screens for **"record a market closure"** (`record_market_closure`, `record_early_close`) and **"fix a close"** (`correct_fund_price`, including confirming a non-final close). The database functions exist and are tested; until the screens exist, RUNBOOK says "stop and ask".
- **Full-screen app on the girls' devices: no wrapper needed** (Dad, 2026-10-10). The TWA wrapper evaluation is off this list.
  - **Why:** Big Bucks installed as a proper app through Chrome (a WebAPK, full screen) on one of the girls' Samsung Galaxy tablets, a fresh device that had never had a failed attempt.
  - **Dad's S26 is the only device affected:** its first install attempt was blocked by Play Protect, and Chrome there still offers only "Create shortcut" and shows "Could not open app". `chrome://webapks` and Android's app list show no Big Bucks.
  - **The live site isn't the cause** (checked 2026-10-10, read-only):
    - Chrome's own installability check (`Page.getInstallabilityErrors`, headless Chromium, phone viewport) reports no errors for Big Bucks or Inventory.
    - The manifest (`id`, `start_url` and `scope` all `/Big-Bucks/`, `display: standalone`, real 192 and 512 PNGs plus a 512 maskable), the service worker (scope `/Big-Bucks/`, controls the page) and the headers all check out.
    - There's no `related_applications`, intent or link-capture setting.
  - Dad's admin side was always meant for another browser anyway (BUILD-PLAN Stage 6: Firefox or Samsung Internet); the Chrome shortcut works meanwhile.
  - **Don't** reset Chrome's site data for `jarrettwd.github.io`: Big Bucks and Inventory share that address, so it would wipe Inventory's saved data too.
  - **Closed 2026-11-01:** Dad's S26 now installs Big Bucks as a real app (no longer only "Create shortcut"), without the options below. Kept for the record.
  - **Was parked, low priority** (Dad, 2026-10-10): cosmetic, Dad's phone only.
    - **Tried, no change** (still "Create shortcut" only): removing leftover Big Bucks icons, then retrying; clearing Google Play Store's cache; clearing Chrome's cache. These kept all site data and sign-ins.
    - **Remaining options, Dad's call later:**
      - **Chrome Beta:** a separate app with its own fresh record. Install Big Bucks from it; it then runs in Chrome Beta, signed in separately.
      - **`adb logcat` diagnosis:** read Android's own log when the toast appears. This needs Developer options switched on, Dad's call.
    - **Excluded:** clearing `jarrettwd.github.io` site data (Inventory's data), clearing Chrome's data (all sign-ins), turning off Play Protect, and a new manifest `id`.
- **Pre-launch check: install on a girl's phone** (Dad, 2026-10-10). On the girls' phone (Samsung, supervised with Google Family Link), install Big Bucks through Chrome (**⋮** → **Add to home screen** → **Install**) and confirm:
  - it opens full screen from its own icon, with no address bar;
  - it appears in Android's app list;
  - Family Link didn't block or hold the install for approval. If it asks, the approval is Dad's, in Family Link.
  - Then sign in with the test kid's login to check the app works there (her own account comes at Stage 12). Do this before Stage 12's real accounts.
- **Order of these four** (Dad, 2026-11-16): 1. the inflation switch → 2. fixed-trade labels → 3. big market days → 4. the explainer cards. Items 3 and 4 may slip to post-launch if Stage 12 gets tight.
- **1. The inflation switch, made obvious** (approved by Dad 2026-11-14; **first**). Today's "💡 What will it buy?" doesn't look like a switch, and the lines it adds appear on other cards.
  - **Button:** "🛒 Will my money buy as much next year?" with a state tag: **Show** when off, **Hide** when on (still `aria-pressed`). When on, under it: "The 🛒 lines on your cards show what your money will buy next year. Tap again to hide them." Each added line starts with 🛒 instead of 💡 (💡 stays for Buy / Sell tips).
  - **Total card**, her own figures instead of the general note: "Prices go up about {rate}% a year, so if it didn't grow at all, next year your {total} would buy about what {real} buys today. Growing your money is how you keep up. That's why GICs and funds matter." {real} = her total ÷ (1 + inflation), rounded to the nearest cent, as the savings line's "buys about what…" figure.
  - **Build:** app-only for the button and lines; one small migration so the read-only `kid_inflation` also gives her total and what it would buy. No money function touched. Detailed mode only, remembered per device, as now.
- **2. Fixed trades on the Graphs tab** (approved by Dad 2026-11-16). Today a trade's label on the fund graph ("You bought $10.00 at $519.02"), the table's "You" column and the graph's pop-up use the price on her original ledger line. "Fix a close" never changes that line (append-only); it adds a correction line linked to it, which `fund_chart` doesn't read. So after a fix the ▲/▼ mark sits on the right close but its label shows the old one. A fixed sale of everything also leaves out the money the fix added.
  - **Fix:** a new version of the read-only `fund_chart` reads each trade's "Fix a close" correction (`fix:close:<fund>:<day>:<request>…`).
    - **The fix added units or money:** the label shows the fixed close and the fixed amount, tagged: "You bought $10.00 at $523.33 · price fixed **?**".
    - **The fix changed nothing for her** (a sale at a close that was too high, so she kept the better price): the price she got, tagged: "You sold $20.00 at $650.10 · price fixed, you kept the better price **?**".
    - The **?**: "The price Big Bucks first used for this day was wrong. Mom and Dad fixed it, and you got everything you were owed. Your notice has the details."
  - **Build:** one migration (`fund_chart` only; no new table, no grant changes). No money function touched; the nightly unchanged. Front end: `graphText.ts`, `Graphs.tsx`, MESSAGES §10. Tests: pgTAP known answers (a fixed buy shows the fixed close and its tag; a fixed sale of everything shows the added money; a kept-the-better-price sale), Vitest for the words, end-to-end at phone, tablet and desktop sizes.
  - **Until then** (Nov 21's fixes #17, #35, #37, test kid only): the Graphs labels still show the old prices. Expected.
- **3. Big market days, one note instead of repeats** (approved by Dad 2026-11-16; may slip to post-launch). Today each big day on a fund graph repeats one of the same two sentences, and each note is written once on the night of the move, so a close fixed later (for example QQQ Nov 5, #35) can leave a wrong big day, or a wrong "rebound" the next day.
  - **Fix:** under the "Big market days" heading, one general note: "Markets have big days in both directions — sometimes a few in a row. One big day doesn't tell you what comes next, and over many years markets have usually recovered from drops." Then one line per day: "**Nov 5** · ▼ down 6.3%", "**Nov 9** · ▲ up 3.5%" (arrow in the down/up colour). The ◆ pop-up and the table show the same move.
  - **Worked out live** in `fund_chart` from the stored closes: a change of more than 2% from the previous stored close (as now), one decimal place. A fixed close fixes its big days by itself.
  - **Settings → "Market-move notes" card removed.** The general note is fixed wording in MESSAGES §10. The nightly keeps writing its old note rows (unchanged, so the nightly isn't touched); they're no longer shown to the girls.
  - **Build:** in the same `fund_chart` migration as item 2 if both are built together. No money function touched. Tests: pgTAP known answers (a 6.3% drop listed as down 6.3%; a 1.9% day not listed; a big day gone after its close is fixed), Vitest, end-to-end.
- **4. "Why save? Why invest?" cards** (approved by Dad 2026-11-14; may slip to post-launch if Stage 12 gets tight). From the **?** beside Total worth: "Why save? Why invest? →" opens four cards, one at a time (**Next**, **Done**). Stored as glossary entries (one data-only migration), so Dad can edit them in Settings → **?** explanations. No money function touched.
  1. **Why save?** "Saving means keeping some of your money for later instead of spending it all now. It helps you reach something bigger, like a wish on your Wish List. It also gives you a cushion for surprises, like a broken bike or a gift you forgot."
  2. **Why does interest help?** "When your money is in savings or a GIC, the bank pays you a little extra for keeping it there. (In Big Bucks, that's Mom and Dad.) That's interest: your money earning money. The longer you leave it, the more it earns, and later your interest earns interest too."
  3. **Why do rising prices matter?** "Most things cost a little more each year. That's called inflation. Money that just sits still buys a bit less every year. Money that grows at least as fast as prices keeps up."
  4. **Why do funds go up and down?** "A stock fund owns tiny pieces of many real companies. Its price changes every day, and it can drop, sometimes a lot. Over many years, funds like these have usually grown more than savings, but nobody knows what will happen next. That's why fund money is money you can leave alone for a long time." Last line: "You choose your mix. There's no single right answer, just trade-offs."

### Stage 5 — Backups and data protection (done 2026-10-10)

#### Stage 5 close-out (2026-10-10)

**Done.** Every Stage 5 deliverable is built, tested and live. RUNBOOK backup setup steps 1–11 are all checked by Dad.

- **The private repo `big-bucks-backups`** runs two daily workflows.
  - **Health check (14:07 UTC, 8:07 am; was 14:00 until Oct 11):** moved there; the old copy was removed from Big-Bucks.
  - **Backup (14:37 UTC, 8:37 am; was 14:30 until Oct 11):** three jobs, take → commit → record.
  - It has committed two real backups so far. The first ("743 rows") proved the pooler accepts `backup_reader` with `verify-full`; the second ("766 rows") proved the three-job workflow.
- **Restore drill on a real production backup: PASS.** 39 of 39 tables match, and every balance to the cent and unit. ACCEPTANCE ticked.
- **The OneDrive copy:** a daily 9:30 am Task Scheduler run of the installed `C:\BigBucksBackup\sync-backup.ps1`. It writes `latest`, `big-bucks-history.bundle` and `last-sync.txt`, and shows a pop-up only when something needs a look.
- **Download backup on Dad's phone:** "Saved big-bucks-backup-2026-10-10.zip", with the csv and json folders, `manifest.json` and `README.txt`. Dad deleted the zip afterwards. ACCEPTANCE ticked: "The Download backup button produces a complete zip".
- **`prelaunch_reset()`:** proven locally (pgTAP, plus a real run on the local copy, including the refusal after launch). It runs on production only at Stage 12.
- **Security:**
  - the read-only backup login;
  - Supabase's CA certificate checked (`verify-full`; it expires 2031-04-26);
  - Guard 1: the installed sync script never runs pulled code;
  - Guard 2: no third-party code shares a job with the push token, and only backup files are committed;
  - actions pinned to commits;
  - every workflow and its scripts checked by actionlint and shellcheck in CI.
- **Found and fixed along the way:**
  - the health check's quoting bug, which failed every normal run since `a013ea4`;
  - `sync-backup.ps1` reporting the wrong "newest backup";
  - the first-night `nightly_status()` gap (migration `20261024000000_first_night.sql`, live).
- **Tests at the close:** pgTAP 1711 of 1711, Vitest 276 of 276, Playwright 90 of 90, time machine PASS 14 of 14. CI is green on every pushed commit except `a291f83`, whose run was cancelled by a newer push; `99ddeb4` covers it.

**Dad's approval conditions for the first-night fix, answered:**
- **(a)** After `prelaunch_reset('clear the test history')`, `first_account_day()` returns the test kid's opening day (Oct 10), not launch day. It's the earliest account's opening day, and the reset keeps every account (unchanged `created_at`) and every `job_runs` row. That's right for launch night: the nightly jobs really ran every night since Oct 10, so launch night's "yesterday" has a genuine interest result, and the evening finishes after one call, with or without the fix. Test checks 15–21 prove it, including against the old function.
- **(b)** Only `nightly_status()` changed. The migration holds exactly two statements: `create or replace function public.nightly_status(…)` and its `comment`. No interest accrual or monthly posting code, no `run_daily`, no table and no permission was touched.

**Oct 11, 2026: neither scheduled workflow fired** (Dad checked: the schedules were correct, with no disabled banner; the Actions list showed only his manual runs). Likely a brand-new repo's schedules not yet registered, at the busy :00 and :30 marks, where GitHub delays and can drop scheduled runs. **Fix:** Health check moved to `7 14 * * *` (8:07 am) and Backup to `37 14 * * *` (8:37 am), committed by Dad, which also re-registers both schedules. **The real test is Mon Oct 12.** A check that doesn't depend on GitHub follows (part 2).

**A skipped day is noticed without GitHub (Dad, 2026-10-11; live on production 2026-10-11, checked by Dad below):**
- **Migration `20261025000000_outside_jobs.sql`:**
  - `job_runs` gains job `health`, and `alerts` gains kind `health_check_missing`;
  - `record_health_check()` (service role only): the health function records each run and settles an open `health_check_missing` alert;
  - `check_health_age()`: one `health_check_missing` alert after 36 hours without a health check (once one ever ran);
  - `check_outside_jobs()` runs both that and `check_backup_age()`;
  - `nightly_kick()` gains exactly one call, `check_outside_jobs()` from 4:30 pm, before its "done" check. It's otherwise identical (diffed against Stage 4's).
  - No interest, GIC, fund or posting code is touched.
- **The `health` function** calls `record_health_check()` first, which needs a redeploy. Checked locally: it answered 200 and recorded its run.
- **`sync-backup.ps1`:** it warns (pop-up, 0x3) when the newest backup is more than 30 hours old, by commit time; it was "more than 2 days" by date. The time it shows is converted to Alberta time explicitly (Windows' "Mountain Standard Time" zone, daylight saving included), whatever the computer's own zone. Tested in a throwaway repo: 31 hours → warning, pop-up, 0x3; 29 hours → 0x0 and no pop-up; a backup committed Oct 10 03:00 UTC shows as "Oct 9, 9:00 PM Alberta time". **Needs Dad's review and install** (his rule).
- **Test first:** `supabase/tests/outside_jobs_test.sql`, 27 known answers through `nightly_kick()`:
  - **must not alert:** no Vault setup (2½-day-old records), before any backup or health check ever, two good mornings, and 4:30 and 8:00 pm on the skipped day (32 and 35½ hours);
  - **alerts:** exactly one of each kind at 9:00 pm on the skipped day (not quiet, in plain words), still one at 9:30, and `health_check()` reports both;
  - **settling:** each settles with its own next run;
  - **after the reset:** no alert right after `prelaunch_reset`;
  - **money unaffected:** the kick queues tonight's call at every step, alerts or not;
  - **permissions:** only the service role can record a health check.
  - Before the fix it failed (`record_health_check()` didn't exist). Against the old `nightly_kick()` (rolled back), the 8 alert checks fail and every must-not-alert and queueing check passes, so the change is only the alerts.
- **RUNBOOK:**
  - "A backup failed" covers "no run at all that morning" (run it by hand; if it recurs, stop and ask);
  - a new "The health check didn't run" section, which the new alert points to;
  - "The daily backup" says it's now watched from the database's timer and Dad's computer;
  - step 9's pop-up list says 30 hours.
- **SPEC:** the build decision and the data model are updated.
- **Checked live by Dad (2026-10-11):**
  - **Manual Health check** (big-bucks-backups): green, "All well."
  - **Its run is recorded** in production's `job_runs`: id 26, job `health`, status `ok`, finished 2026-10-11 10:54:03 Alberta time. So the migration is applied and the redeployed `health` function calls `record_health_check()`.
  - **Schedule confirmed on GitHub:** `backup.yml` cron `37 14 * * *`.
  - **`sync-backup.ps1` `47d66f3` reviewed and installed** as `C:\BigBucksBackup\sync-backup.ps1` (Claude confirmed its content matches the repo's `47d66f3` copy, line endings aside). The task ran with result 0x0 and no pop-up. `last-sync.txt`: "Synced 2026-10-11 10:57. Newest backup: 2026-10-11 Backup 2026-10-11: 34 tables, 766 rows, 3 ledger rows. Script: installed copy matches the repo's (47d66f3 of 2026-10-11)."

**Sunday Oct 11 interest check (Dad): PASS.** The first evening with the first-night fix live:
- `job_runs` interest: id 27 for 2026-10-10, `ok`, finished 4:30:02 pm Alberta time; id 37 for 2026-10-11, `retrying`, "the day isn't over yet", at 4:30:02 pm (correct: a day's interest is worked out once it's over).
- `calls_since_4pm` = 1: a single nightly call (Oct 10, before the fix, had about 14 extra calls).

**Mon Oct 12, 2026: GitHub's schedule fired, 8 hours late** (Dad). The scheduled Health check (#6) ran at 4:04 pm and failed: the newest backup was then about 42 hours old (the manual one from Oct 10, 9:35 pm), so `check_backup_age()` raised `backup_failed`, and GitHub emailed Dad (expected). The scheduled Backup (#3) ran at 4:13 pm, green, and its record settled the alert. The 4:30 pm kick raised nothing, and the Dashboard showed no open alerts, as predicted. That evening's price check passed (dow and nasdaq100 for Oct 12, tsx for Oct 9; 2 calls, both ok). Big-Bucks' own scheduled health check had run only once, on Oct 10, 4 hours 15 minutes late, so GitHub's scheduler was never reliable here.

**Tue Oct 13, 2026:** both scheduled runs green, about 6 hours late (Health check 2:12 pm, Backup 2:20 pm). CI run #47 (`bdfe365`): `morning_dispatch_test.sql .. ok`, Files=38, Tests=1816, Result: PASS; time machine green (Dad read the log). Prices for Oct 13 all in. **XIC was called twice, both ok:** at 4:30 pm Alpha Vantage didn't have Monday's TSX close yet, so the `notes` job waited on one missing close (`retrying`, "missing_closes: 1"); the 5:00 pm kick called XIC again and stored the Oct 13 close at 5:00:06. The day's work then finished (2 nightly calls). Oct 12 had no TSX close: Thanksgiving, the TSX was closed.

**The morning start: live in production 2026-10-13** (Dad's go, with the evening blackout relaxed on conditions):
- **Checks first (read-only, 7:08 pm):** `nightly_status(Oct 13)` done, reconciled, nothing waiting; every job for Oct 13 `ok` (interest for Oct 12 `ok`; Oct 13's "the day isn't over yet", as always); no unsent outbox row.
- **Right after the 7:30 pm kick** (ran 01:30:00.10–.13 UTC, succeeded): the dry run listed only `20261026000000_morning_start.sql` (no seeds, no roles); `db push` applied it at 7:31 pm; a second dry run: "Remote database is up to date".
- **Checked on production afterwards:** `big-bucks-morning` (`0,15,30,45 13,14,15,16,17 * * *`, `select public.morning_kick(); select public.send_outbox();`) next to `big-bucks-nightly` (unchanged); `morning_kick()` and `set_github_dispatch()` exist; no GitHub Vault entries yet (the kick answers "not set up" until Dad's token steps); no unsent outbox row; no open alerts.
- **big-bucks-backups `4b88117`:** the two workflows and `sync-backup.ps1`, each identical to `ops/backup-repo/` (`bdfe365`, `20094d8`). Pushed from a separate scratch clone, not Dad's sync clone. **The script needs Dad's review and install.**
- **Dad's steps, the same evening (RUNBOOK, "The morning start"):**
  - **Sync script `4b88117`** reviewed, pulled into the clone, installed as `C:\BigBucksBackup\sync-backup.ps1`, and run once by hand: no pop-up.
  - **GitHub token** `big-bucks-morning-start`: fine-grained, only `big-bucks-backups`, Actions read and write (plus the Metadata read-only GitHub adds), nothing else, expires **Wed Oct 13, 2027**. GitHub's first attempt failed on its side ("We failed to generate the API credential"); Dad deleted it and the second worked.
  - **Vault:** `github_dispatch_token` saved through the Vault screen (not the SQL Editor), described "Starts the morning backup (expires 2027-10-13)". Clipboard cleared.
  - **SQL Editor:** `set_github_dispatch('<username>/big-bucks-backups', date '2027-10-13')` → "Saved: <username>/big-bucks-backups, token expires Oct 13, 2027. The token is in Vault too: the first start is at 7:00 am."; `morning_kick()` → "outside the morning window: 7:00 to 11:45 am Alberta time" (so the Vault entries are found).
  - **Reminders (Moose):** renew the token on Wed Sep 22, 2027, 7 pm (the Dashboard reminder follows from Sep 22, 21 days ahead). Tomorrow 9:00 am: expect Backup about 7:00 and Health check about 7:15, both "workflow_dispatch".
- **Next:** Wed Oct 14, the first morning start. Dad says "check", and Claude runs the read-only queries (the GitHub outbox rows with `reply_status`, the backup and health records, open alerts). That evening is the last Stage 4 price check.

**The morning start (Dad, 2026-10-12; option B, approved):**
- **Migration `20261026000000_morning_start.sql`:**
  - `morning_kick()` (pg_cron `big-bucks-morning`, `0,15,30,45 13,14,15,16,17 * * *` = every 15 minutes, 7:00 to 11:45 am Alberta time, all year at UTC−6): starts the **Backup** once a day (unless a backup is already recorded today), then the **Health check** once that backup is recorded, or at 9:00 am if it never is. Reminds Dad 21 days before the GitHub token expires (`github_token_expiring`, once per expiry date).
  - `send_outbox()`, still the only sender: also sends GitHub's starts (`POST /repos/<repo>/actions/workflows/<file>/dispatches`, `ref: main`), with the token and repo read from Vault, never stored in the outbox; and it reads GitHub's reply to each start (`outbox.reply_status`). A refusal, or no reply within an hour, raises one `github_dispatch_failed` alert; the next accepted start settles it. The nightly call is sent exactly as before.
  - `set_github_dispatch(repo, expires)` (owner only, SQL Editor): the repo (must be `<username>/big-bucks-backups`) and the token's expiry date (after today, at most 366 days). The token goes in through the Vault screen.
  - Each workflow is started at most once a day (unique `dispatch_key`). `after_restore()` puts the morning timer back and says whether the token is there.
  - No interest, GIC, fund, posting or nightly code is touched, so no local time machine run (CI runs it).
- **Test first:** `supabase/tests/morning_dispatch_test.sql`, 78 known answers: no Vault setup; the setup's refusals; a normal morning (the exact request to GitHub, the token never in the outbox, the Health check after the Backup, each once); a backstop the same day (harmless); a backup already in before 7:00 am; no backup by 9:00 am; a 401 (one alert, plain words, fails the health check; settled by the next 204); no answer within an hour; previews; the token gone at send time; the expiry reminder; January's window the same as June's; the timer; the nightly sender unchanged; after a restore; who may call what.
  - **Before the migration:** 0 of 78 ran ("function public.morning_kick() does not exist").
  - **After:** 78 of 78, on the local demo database and on a fresh one.
- **Backup repo workflows** (`ops/backup-repo/`, to copy to big-bucks-backups): the schedules become the backstop, Backup `37 18 * * *` (12:37 pm) and Health check `7 19 * * *` (1:07 pm), both fixed in UTC because Alberta no longer changes its clocks. A new first Backup job, **fresh** (scheduled runs only; git alone, read-only), stops the backstop when the newest commit is the bot's and less than 12 hours old. `take`, `commit` and `record` say their conditions outright (`!cancelled()` and the job before succeeded), so a skipped **fresh** on a started run doesn't skip them.
- **RUNBOOK:** new "The morning start" (the token, step by step), "The morning start failed", "Renew the GitHub token"; "The daily backup", "A backup failed", "The health check didn't run" and "Rebuilding production" updated.
- **SPEC:** the build decision and the data model.
- **Local results (fresh database):** pgTAP 1816 of 1816 (38 files), Vitest 276 of 276, Playwright 90 of 90, lint and workflow checks clean.
- **`sync-backup.ps1`: Alberta time as UTC−6** (Dad, 2026-10-12). It used Windows' "Mountain Standard Time", which on this computer still falls back on Nov 1: a backup at 03:00 UTC Nov 5 would have shown as "Nov 4, 8:00 PM", not 9:00 PM. Now every time it shows (the "Synced" stamp, the newest backup's date, the 30-hour warning) is UTC−6, the database's rule; the 30-hour check itself was always by UTC and is unchanged. Throwaway-repo test (bare origin, clone, installed copy): a backup at Oct 10 03:00 UTC shows "Oct 9, 9:00 PM", 71 hours → 0x3; 31 hours → warning, 0x3; 29 hours → 0x0, no warning; "Synced" stamp = UTC−6. The newest backup's date is now Alberta's too, so the Oct 10, 9:35 pm backup reads "2026-10-10 Backup 2026-10-11: …" (the bot names backups by UTC date). **Needs Dad's review and install** (his rule), pushed to big-bucks-backups together with the workflow changes.

**Open follow-ups:**
1. **ACCEPTANCE "The daily backup commits to GitHub every day, and the copy on Dad's computer updates":** tick after a few days of 14:37 UTC backups and 9:30 am syncs without a pop-up.
2. **`ubuntu-24.04` revisit:** every workflow in both repos is pinned. Before GitHub retires 24.04 (watch the run logs for its notice), try Ubuntu 26 with a manual Backup, a restore drill, CI and a deploy, then move them all.
3. **Supabase CLI:** v2.120.0 is available (installed: v2.119.0). Note only, no update now. When it's updated, run the full local suite and a restore drill.
4. **`supabase-ca.crt` expires 2031-04-26:** before then, download the new certificate (RUNBOOK backup setup step 4.5) and replace it in both repos.
5. **`actions/upload-artifact@v4`** in Big-Bucks' `ci.yml` runs on Node 20, which GitHub is retiring: update it with the next CI change.
6. **Any change to `sync-backup.ps1`:** Claude tells Dad explicitly that it needs his review and install (Dad's rule).


#### Plan, approved by Dad (2026-10-10)

- **Backup repo:** `big-bucks-backups`, private (not created yet: Part B step 1). Dad's GitHub two-factor sign-in is on.
- **Cloud folder:** OneDrive. Dad's computer runs Windows.
- **Pre-launch reset:** keep every account (test kid included) and clear only the history.
- **Backup login:** the read-only `backup_reader` role; fall back to `postgres` only with Dad's OK.
- **Moving the workflows:** the health check and the backup run in the backup repo, whose daily commit keeps their schedules on.
- **Done when:** a backup lands in the private repo, a restore drill passes locally, and `prelaunch_reset` is proven locally, refusal after launch included.

#### Part A: built and tested locally (nothing touched production)

- **Migration `20261023000000_backups.sql`:**
  - `ping()`: the daily API request; anon may call it, and it reads nothing.
  - `backup_reader`: reads every table in public and private (row-level security bypassed, as a dump needs), and every future table too (default privileges). It can change nothing. `set_backup_login()` (owner only) makes its password and shows it once.
  - `private.backup_auth()`: the three login tables a restore needs (users with password hashes, identities, MFA factors) as JSON text, plus the storage counts. Postgres can't grant the auth schema, so it goes through this function. Sessions and refresh tokens are left out on purpose.
  - `private.backup_balances()`: each account's savings, held, GICs, and fund units and cost, from the database's own views.
  - `record_backup()` (backup login only) writes `job_runs` (job `backup`) and settles a `backup_failed` alert.
  - `check_backup_age()`: one `backup_failed` alert after 36 hours without a backup, once any backup was ever recorded. The `health` function calls it.
  - `parent_backup_export()`: parent with MFA; every table as CSV and JSON text; a PIN reset code's hash left out; logged as `download_backup`.
  - `prelaunch_reset('clear the test history')` and the `prelaunch_resets` record (append-only, parent read).
  - `after_restore()`: puts back the login guard on `auth.users` and the nightly timer, makes a new login key, and says what's left.
- **The daily backup:** `ops/backup-repo/` holds the backup repo's contents (copied over in Part B):
  - `backup.yml` (daily 14:30 UTC; 14:37 since Oct 11) and `health-check.yml` (moved; it reads `SUPABASE_URL` and `SUPABASE_ANON_KEY` there);
  - `scripts/backup.ts`, `snapshot.ts` and `guards.ts`;
  - `package.json` and its lockfile (`pg` only), `.gitattributes` (no line-ending changes in `backup/`) and a README.
- **How a backup is taken:** one exported snapshot holds `counts.json` (rows and a checksum of every row, per table), `balances.csv`, a CSV of each table, `auth.sql`, and pg_dump's `schema.sql` and `data.sql`, so every file describes the same moment.
  - It fails on purpose, leaving the last backup in place, when the export is empty, a table is gone, an append-only table shrank (allowed once after a pre-launch reset, for the tables it cleared), or storage holds anything.
  - The workflow refuses any login but `backup_reader` through the session pooler, pings, commits, and only then records the backup.
- **Download backup:**
  - the `download-backup` Edge Function (it uses Dad's own token, never the service role key) zips the database's text with fflate 0.8.2, the dependency flagged in the plan;
  - the Settings button is switched on (`BackupDownload.tsx`).
- **Restore drill:** `npm run restore:drill -- <backup folder>`:
  - it uses a throwaway local Supabase with its own name and ports (`scripts/local/restore-drill/`) and removes it afterwards;
  - it restores, runs `after_restore()`, and compares every table, the logins and every account's balances;
  - `--tamper` must FAIL; it refuses a backup whose line endings git changed.
  - `npm run backup:local` backs up the local copy the same way.
- **OneDrive copy:** `sync-backup.ps1` (since moved into the backup repo, below). It pulls the clone in `C:\BigBucksBackup`, copies `latest` and `big-bucks-history.bundle` into OneDrive, writes `last-sync.txt`, and exits with 1 on failure.
- **Docs:**
  - RUNBOOK: Backup setup (Part B, steps 1–11), "The daily backup", "A backup failed", "Restore drill", "Rebuilding production from a backup", "The pre-launch reset";
  - SPEC: Build decisions, "Backups and data protection".
- **The Stage 4 notes are all handled:**
  - `kid_pin_resets` and `outbox` cleared; `fund_price_corrections` and `price_calls` kept;
  - the private schema is in the backup;
  - a new login key, PIN resets and step 7 after a restore into a new project.

**Changes from the approved plan, for Dad's review:**

1. **pg_dump instead of `supabase db dump`.** The CLI always runs `SET ROLE postgres`, which a read-only login can't do. So the backup runs pg_dump itself (Postgres 17 image), with `schema.sql` adjusted the way the CLI adjusts it. This kept the read-only login with no fallback to `postgres`.
2. **Logins: three tables, not the whole auth schema.** Users, identities and MFA factors. No live sign-in tokens sit in the repo, and after a restore everyone signs in again.
3. **The reset's confirmation is a phrase** (`'clear the test history'`), not the project ref: the database doesn't know its own ref.
4. **Kept by the reset, beyond the plan's list:**
   - `cancellations`: clearing them would bring cancelled rate changes back to life;
   - `job_runs`: clearing it would make nights re-run;
   - the parent log.

   Also, each account's agreement and onboarding start again, since their signatures are history.
5. **Two existing security tests changed:** "anon can run no function" now allows exactly `ping()`. Three lists (parent-logged functions, tables, and functions naming the time zone) gained the new Stage 5 entries.
6. **Dad's change at review (2026-10-10): the backup verifies Supabase's certificate.** Both pg_dump and the Node client use `verify-full` against Supabase's published CA certificate, kept as `supabase-ca.crt` in the backup repo (public; Dad downloads it in RUNBOOK backup setup step 4.5). The backup and the workflow refuse to run without it. Tests: `backup.test.ts` (a missing or bad certificate is refused; the local copy uses no TLS).

**Tests (local, 2026-10-10):**
- pgTAP **1690 of 1690** (fresh database), including `stage5_backups_test.sql` (71):
  - the backup login's reads and refusals;
  - recording, the 36-hour alert and its settling;
  - Download backup (refusals, every table, exact CSV and JSON, the hash left out, logged);
  - every reset refusal (app, server, sign-in, phrase, no fresh backup, changed since the backup, after launch);
  - what's cleared and kept, the guards back on, and `after_restore()`.
- Vitest **276 of 276**:
  - `ops/backup-repo/scripts/guards.test.ts`: CSV, every fail-on-purpose rule, the reset exception, the schema adjustment, the drill's verdicts;
  - `backup.test.ts`: certificate checked for Supabase, refused without it, no TLS locally;
  - `backup_zip.test.ts`.
- Playwright **90 of 90**, including "Download backup saves a zip of every table, and is logged".
- Time machine **PASS, 14 of 14** (31 of 31 planned outcomes).
- Lint, type checks and build clean.
- **By hand on the local copy:**
  - backup as `backup_reader`, then the drill: **PASS** (39 of 39 tables; every account to the cent and unit);
  - `--tamper`: **FAIL** as it must (the checksum, and Robin's savings off by 1¢);
  - a backup with converted line endings: refused;
  - `prelaunch_reset`: a wrong phrase refused; then cleared 296 rows from 16 tables (3 accounts and 9 rates kept, total worth $0.00);
  - the next backup was allowed once, "(after the pre-launch reset)";
  - after `launched_at`: refused;
  - a backup whose ledger shrank: failed on purpose, the old backup untouched;
  - `sync-backup.ps1` against a throwaway repo: synced, pulled a new commit, the bundle cloned back with its history, and a missing clone exited 1 with the reason.
- **Not yet checked (needs production, Part B):**
  - whether the session pooler accepts `backup_reader` (if not: stop and ask);
  - the auth table columns matching between hosted and local (the drill on a real backup checks this).

#### Part B: production setup (started 2026-10-10)

- Part A pushed as `ac81ab7`; CI run 38091270581 green (test and timemachine).
- **Step 1** (Dad): `big-bucks-backups` created, private, empty.
- **Step 2** (Claude, with Dad's OK): `db push` of `20261023000000_backups.sql` only (dry run first), then `functions deploy download-backup health`. `download-backup` refuses an unsigned caller (401).
- **Step 3** (Dad): `set_backup_login()`; password in his password manager.
- **Step 4** (Dad): `SUPABASE_DB_URL` built in his password manager (backup_reader, session pooler, port 5432).
- **Step 4.5** (Dad): Supabase's CA certificate downloaded. Checked by Claude: **Supabase Root 2021 CA**, SHA-256 80:70:25:AD:…:CA:FA. **It expires on April 26, 2031**: before then, download the new one (RUNBOOK backup setup step 4.5) and replace `supabase-ca.crt` in both repos, or every backup will fail.
- **Step 5** (Dad): the backup repo's secrets (`SUPABASE_DB_URL`, `HEALTH_CHECK_KEY`) and variables (`SUPABASE_URL`, `SUPABASE_ANON_KEY`).
- **Step 6** (Claude, with Dad's OK): cloned to `C:\BigBucksBackup\big-bucks-backups`; 11 files from `ops/backup-repo/` (not the two test files, which run in Big-Bucks' CI), plus the certificate as `supabase-ca.crt` (also in Big-Bucks); a secrets scan was clean; committed as Dad (`9ef92b1`) and pushed.
- **Step 7** (Dad): the first backup ran green: "Backup 2026-10-10: 34 tables, 743 rows, 3 ledger rows", committed by github-actions[bot] (`2021e37`). This proves the session pooler accepts `backup_reader` with `verify-full` against the CA certificate. The repo is still private.
- **Runner pinned** (Dad, 2026-10-10): GitHub moves `ubuntu-latest` to Ubuntu 26 from Oct 19, 2026, so `backup.yml` and `health-check.yml` (both copies) now say `runs-on: ubuntu-24.04`. **To revisit:** before GitHub retires the 24.04 image (watch for its deprecation notice in the run logs), try Ubuntu 26 with a manual Backup run and a restore drill, then move both. Big-Bucks' own workflows are pinned too (Dad, 2026-10-10): `ci.yml` (test and timemachine), `deploy.yml` (build and deploy) and `backfill-prices.yml`. **Every workflow in both repos now runs on `ubuntu-24.04`**, and the revisit covers all of them: when the time comes, also run CI and a deploy on the new image.
- **Step 8, first try** (Dad): part 1 (Send test alert) worked end to end: red, GitHub's email arrived, the Dashboard alert was acknowledged. Part 2 (the normal check) went red with `line 37: unexpected EOF while looking for matching '"'` and exit code 2, although production answered 200 "All well.".
  - **Cause:** in `health-check.yml`, `echo "::error::${summary:-… the app's parent Dashboard …}"`. Bash reads the apostrophe inside `${…:-…}` in double quotes as an opening quote, so the whole `case` block can't be parsed, and every normal run fails.
  - **When:** introduced by `a013ea4` (Stage 4's plain-words health check), not by the pin. The live Big-Bucks copy had it too. It hadn't run on a schedule since then, so tomorrow's 8 am run would have been the first false red.
  - **Part 1 was a real result:** bash runs the test-alert `if` block (which ends in `exit 1` with the test-alert words) before it reaches the broken `case`. Reproduced locally: the old script exits 1 with the test-alert words for part 1, and exits 2 with Dad's exact error for part 2.
  - **Fixed** in all three copies (big-bucks-backups, `ops/backup-repo`, and Big-Bucks' own until it's removed). The default is set on its own line, then `echo "::error::$summary"`. Checked by running the script with faked answers: 200 → green "All well."; 503 with words → those words; 503 without → the fallback; test alert; 401; no answer. Each gives the right message and exit code.
  - `backup.yml` had no such problem (actionlint clean).
  - **New CI check:** `npm run check:workflows` (`scripts/ci/check-workflows.ts`) runs actionlint 1.7.7 (Docker, pinned), with shellcheck on every `run:` script, over Big-Bucks' workflows and the `ops/backup-repo` copies. It's a CI step after the commit email check. Proven on two broken copies (the old health check, and `backup.yml` with a quote removed): both caught, exit 1.
- **Step 8 re-run** (Dad): part 1 red with the test-alert words (exit 1), the email arrived, the alert was acknowledged; part 2 green, "All well.". Big-Bucks CI on `6e50647` green, including the new "Workflows and their scripts check out" step.
- **Old health check removed** from Big-Bucks (Dad's OK, 2026-10-10): `.github/workflows/health-check.yml` is gone. The check runs only from big-bucks-backups. RUNBOOK's three "Repo → Actions → Health check" steps now point there.
- Pins and the removal pushed (`5804236`, `73ac002`); CI run 38096850126 green on `ubuntu-24.04` (test, with the workflow check, and timemachine). Big-Bucks' workflows are now CI, Deploy (manual) and Backfill (manual).
- **`sync-backup.ps1` fix** (found checking step 9 on the real clone): it reported the newest *commit* as the newest backup, but a workflow fix can be newer than the last backup. That would show the wrong backup and could hide the "more than 2 days old" warning. It now reads the newest commit that changed `backup/`. Checked against the real clone, into a scratch folder: "Newest backup: 2026-10-10 Backup 2026-10-10: 34 tables, 743 rows, 3 ledger rows", although the newest commit is a workflow fix.
- **Step 9** (Dad): the manual run synced. `last-sync.txt` reads "Synced 2026-10-10 18:17. Newest backup: 2026-10-10 Backup 2026-10-10: 34 tables, 743 rows, 3 ledger rows." OneDrive's **Big Bucks backup** holds `latest`, `big-bucks-history.bundle` and `last-sync.txt`. The scheduled task (daily 9:30 am, missed starts run later) ran with result 0x0. Dad also unticked "Start the task only if the computer is on AC power".
- **The task's copy can't go stale** (Dad spotted the gap; Claude's call). `sync-backup.ps1` moved from `ops/` into the backup repo (`ops/backup-repo/scripts/`, and `scripts/` there). The task runs the copy inside the clone, which the script pulls each run, so a fix pushed to the repo arrives by itself and runs from the next run on.
  - It finds its own clone, and `last-sync.txt` now ends "Script: <commit> of <date>." It says when that copy has changes not committed, and when a newer version just arrived ("the one before <commit> (which just arrived…)").
  - It would fail loudly, never mix versions, if the clone's copy were edited by hand (the pull refuses).
  - Tested into scratch folders: in the real clone before and after the commit, and in a throwaway repo where the pull brought a newer script (the next run shows the new version).
  - **Dad to do:** point the task at `C:\BigBucksBackup\big-bucks-backups\scripts\sync-backup.ps1`, then delete the old `C:\BigBucksBackup\sync-backup.ps1`.
- **Self-updating script risk** (Dad, 2026-10-10). With the task running the clone's copy, whatever reached `scripts/sync-backup.ps1` ran on Dad's computer. The Backup job ran npm packages with a token that could push anywhere, and `actions/checkout` left that token on disk. Claude's assessment: real. A "made by Dad" author check would be useless, because a commit's author is just text anyone with the token can write. Pinning npm adds little: the lockfile already pins exact versions with checksums. Dad approved two guards, plus action pinning and a pop-up:
  - **Guard 1 (Dad's computer):** Task Scheduler runs an installed copy again, `C:\BigBucksBackup\sync-backup.ps1`, never the clone's. A pull only copies files (git runs nothing from a repo).
    - The installed copy compares its content (SHA-256, ignoring line endings, which git on Windows changes by itself: tested LF against CRLF, a match) with the repo's `scripts/sync-backup.ps1`. When they differ, it still syncs, writes "NEEDS A LOOK … A newer sync script is in the repo (<commit>) … NOT been installed …", shows a Windows pop-up and ends with 0x3.
    - The pop-up (built in: WScript.Shell, no modules) also shows for a backup more than 2 days old (0x3) and for any failure (0x1, with the reason). It closes by itself after 12 hours, so a run never hangs, and never shows when all is well.
    - It refuses to run from inside the clone.
    - Tested in a throwaway repo, with the pop-up off except where noted:
      - all well → 0, no warning;
      - newer script in the repo → 3, the warning, the installed copy untouched;
      - after installing → 0;
      - newest backup 3 days old → 3;
      - no clone → 1;
      - the clone's copy run by mistake → 1, refused;
      - with the pop-up on: a warning run took 5.3 s (a 5-second test pop-up, then closed by itself), an all-well run 1.1 s with no pop-up.
  - **Guard 2 (Backup workflow):** three jobs.
    - **take** (`contents: read`, `persist-credentials: false`, `npm ci --ignore-scripts`) makes the backup and hands `backup/` on as an artifact, kept 1 day.
    - **commit** (`contents: write`) runs no npm, Node or Docker. `scripts/check-incoming.sh` lets through only `schema.sql`, `data.sql`, `auth.sql`, `counts.json`, `balances.csv`, `manifest.json` and `csv/(public|private).<table>.csv` (no links, no other files or folders, none missing or empty). It also refuses if anything outside `backup/` would change, then commits and pushes.
    - **record** (`contents: read`) records the backup after the push.
    - Tested on a real local backup in Linux bash: the good copy passed (40 files). Seven doctored copies all refused: an added `scripts/sync-backup.ps1`, a stray top-level file, a non-CSV in `csv/`, a link to `/etc/passwd`, a `.github/workflows` folder, a missing `counts.json`, an empty `data.sql`.
  - **Actions pinned to commits**, each at least 12 weeks old (the newest releases were only 3 days old):
    - checkout v7.0.1 `3d3c42e5…` (2026-07-17);
    - setup-node v7.0.0 `82076278…` (2026-07-13);
    - upload-artifact v7.0.1 `043fb46d…` (2026-04-10);
    - download-artifact v8.0.1 `3e5f45b2…` (2026-03-11).
    - The Postgres image isn't pinned to a digest (Dad's call).
  - `npm run check:workflows` now also runs shellcheck on `ops/backup-repo/scripts/*.sh`.
  - **Remaining risk:** the take job must hold the read-only database login, so a bad package there could read the data (never change it). Kept small: one library (`pg`), from the lockfile, no install scripts.
  - **Rule (Dad, 2026-10-10):** whenever `sync-backup.ps1` changes, Claude tells Dad explicitly that it needs his review and install.
- Also seen: CI warns that `actions/upload-artifact@v4` (Big-Bucks' `ci.yml`) runs on Node 20, which GitHub is retiring. Harmless for now; update it with the next CI change.
- **Guards live, checked by Dad** (2026-10-10):
  - **A.** Installed `296b75f` as `C:\BigBucksBackup\sync-backup.ps1`; Claude confirmed it's byte-for-byte the clone's copy.
  - **B.** The task runs the installed copy, with "Run only when user is logged on".
  - **C.** A manual Backup ran green in all three jobs (take, commit, record) with the pinned actions, and the bot committed `2cc0fd4`: "Backup 2026-10-11: 34 tables, 766 rows, 3 ledger rows" (dated in UTC).
  - **D.** The sync ran with no pop-up and result 0x0: "Script: installed copy matches the repo's (296b75f of 2026-10-10)."
- **Step 10, the first restore drill on a real production backup** (Dad): **PASS**, 39 of 39 tables matching row for row, and the test kid's 4 balances to the cent and unit. `after_restore()` put back the login guard and the nightly timer and made a new login key; the nightly Vault entries were reported missing (expected outside production). **ACCEPTANCE: "One backup has been restored into the local copy of Supabase, with balances matching" ticked.**
- **What grew between the two backups** (743 → 766 rows; ledger unchanged at 3):
  - `alerts` 1 → 3: the two step 8 test alerts;
  - `parent_actions` 3 → 5: their two acknowledgements;
  - `job_runs` 12 → 22: one `backup` record, and nine more `interest` rows for Oct 10 with status `retrying`;
  - `outbox` 2 → 11: one queued nightly call per 30-minute kick.
- **First-night quirk (Stage 4, to watch; no change made):** on the evening the first account opened, `nightly_status()` waits for the *day before's* savings interest (Oct 9). That day can't exist, because no account was open, so the evening never counts as done. The timer kicks every 30 minutes until 10:30 pm (about 14 extra nightly calls), and each kick logs today's interest as `retrying` (correct: a day's interest is worked out once it's over). There are no price calls on a Saturday, no alerts, and no money effect.
  - **Self-resolving:** from Oct 11, the day before is Oct 10, whose interest runs at the first kick.
  - **The gap:** `nightly_status()` lacks the "not before the first account opened" exception `jobs_behind()` got in `a013ea4`. It only bites on the very first night ever (the pre-launch reset keeps the accounts).
  - **Check:** Oct 11's backup should show interest for Oct 10 `ok` and only one or two outbox calls that evening. If not, stop and ask.
- **First-night fix** (Dad, 2026-10-10: fix it anyway): migration `20261024000000_first_night.sql`. It holds exactly two statements, a new `nightly_status()` and its comment. No interest accrual or posting code, no table, and no grant changes (still `postgres` and `service_role` only).
  - **The rule:** the day before's savings interest is waited for only when an account was open that day. With no account at all, it isn't waited for. This is the same exception `jobs_behind()` has.
  - **Test first:** `supabase/tests/first_night_test.sql`, 21 known answers through the real timer (`nightly_kick()` at 4:30 and 5:00 pm, with `run_daily` and `reconcile_through` in between, as the nightly function runs them). The time machine runs the jobs directly, so it never covered this path. The cases:
    - an empty project;
    - the first night (one call, then done at 5:00 and 10:30 pm);
    - the second night (a real day's missing interest is still waited for);
    - **launch night:** a week of beta nights, then `prelaunch_reset('clear the test history')` after a fresh backup, two new accounts, and one call.
  - **Before the fix:** 7 failed (the first night queued 3 calls, the empty project waited, 4 calls over two nights), reproducing production's Oct 10.
  - **After:** 21 of 21. Run against the old `nightly_status()` (rolled back), launch night's 7 checks pass anyway.
  - **Why launch night was never at risk:** `first_account_day()` is the earliest account's opening day. After the reset it's still the test kid's (Oct 10), not launch day, because the reset keeps every account and `job_runs`, and the nightly jobs have run every night since. So the day before launch has a real interest row. Using launch day instead would be wrong: the jobs would think the days between never ran, and the health check would think nothing could be behind. The fix matters for a fresh start (a new project, or a database with no accounts yet).
  - **On a database with accounts already** (the local demo), the test reports all 21 as SKIP with the reason. It prints a NOTICE either way ("ran all 21 checks" or "SKIPPED"), which shows in CI's log.
  - **Local:** pgTAP 1711 of 1711 (fresh), Vitest 276 of 276, Playwright 90 of 90, time machine PASS 14 of 14, lint and workflow checks clean.
  - **Live (2026-10-10, with Dad's OK):**
    - committed `bc64aa8` at 10:35 pm, after the last nightly kick;
    - CI run 38112055805 green; Dad read its log: "NOTICE: first_night_test: ran all 21 checks on a database with no accounts beforehand", "Files=36, Tests=1711", "Result: PASS" (the CI log needs a signed-in viewer, so Claude can't read it);
    - the dry run at 10:56 pm listed only `20261024000000_first_night.sql` (no seeds, no roles);
    - `db push` applied it, and a second dry run says "Remote database is up to date".
  - **Sunday's 5 pm check (Dad) is unchanged:** Oct 10 had an account, so its interest is still waited for, and is worked out at the first kick.

**Known issues:** none in Part A. The reset proof's `launched_at` row on the local copy is gone: the time machine reset the database afterwards.

**Dad to do by hand:** Part B, one step at a time: RUNBOOK "Backup setup (Stage 5)", steps 1–11.

### Stage 4 — Live setup (done 2026-10-14)

#### Stage 4 close-out (2026-10-14)

**Done.** The last box, a few nights of real closes, passed Mon–Wed Oct 12–14, 2026 (Dad checked each evening; Claude confirmed on production, read-only, on Oct 14):
- **Real daily closes:** DIA (dow) and QQQ (nasdaq100) for Oct 12, 13 and 14, stored at about 4:30 pm; XIC (tsx) for Oct 13 and 14, stored at about 5:00 pm. No TSX close for Oct 12: Thanksgiving, the TSX was closed, as the holiday table says.
- **Price calls:** one each for DIA and QQQ every night; XIC twice on Oct 13 and 14 (all ok). Alpha Vantage hadn't published the TSX close by 4:30 pm, so the jobs waited on that one close (`notes` `retrying`) and the 5:00 pm kick fetched it. Nothing was guessed. 2 to 4 calls a night, of the 20-call budget.
- **Every evening finished:** `nightly_status` done, `reconcile` ok for every day Oct 10–14, no mismatch alerts, no unsent outbox rows.
- **Health check:** green on normal days (Oct 13 and 14), red with GitHub's email on Oct 12 while a `backup_failed` alert was open.
- **ACCEPTANCE ticked (Phase 1, live):** `check_time_rules()` on production; the test alert (Dashboard and email); real closes plus two years of history; the morning health check green and red.
- **XIC at 4:30 pm (Dad asked for Claude's view):** leave it. The extra call costs 1 of 20 a night; starting XIC at 5:00 pm would change the nightly function and its tests (and the time machine) to save it, and a 5:00 pm start would delay a night when the close *is* ready. Revisit only if the call budget gets tight (for example more funds).

**Wed Oct 14: the first morning start, checked on production (read-only, 6:17 pm):**
- outbox: Backup queued and sent at 7:00:00, Health check at 7:15:00, both `reply_status` 204, no `last_error`;
- job_runs: backup ok at 7:01:26, health ok at 7:15:08; the backstop Health check recorded at 4:13 pm (harmless); the backstop Backup (3:54 pm) stopped in **fresh** after 9 s, so no second backup;
- no open alerts; tonight done and reconciled; no unsent outbox row.

#### Stage 4 live setup log (2026-10-10 to 10-14)

- **Dad's rule (2026-10-04):** "Before creating real accounts or any real deposit: run an independent pre-launch audit of the whole money engine and security setup (fresh agent, read-only), fix findings, then proceed."
- **Step 1: first audit (2026-10-08).** A fresh read-only agent audited every migration and function, RLS and grants, the money rules, notice rules, corrections, the parent log, previews, the demo's safeguards, and secrets. Findings:
  - **Must fix:** 1 (the PIN lockout could be bypassed by signing in to Supabase Auth directly);
  - **Should fix:** 8;
  - **Minor:** 7.
- **Dad's answers (2026-10-08):**
  - **Dividends:** pro-rata by the days held.
  - **Closures:** yes, as a logged MFA parent action.
  - **Prices:** savings interest and GICs never wait for fund prices.
  - **GIC choice:** if anything stalls, her GIC choice window stretches by the stall.
  - **Notice:** the 11:59 pm notice stays as the spec says.
  - **Email:** the repo is already public, so history isn't rewritten. Future commits must use his GitHub noreply address, with a check.
- **Fixed (local only, not committed, awaiting Dad's review). New migrations:**
  - `20261018000000_audit_logins`:
    - her Supabase Auth password is a keyed hash of her login id and PIN (`kid_auth_password`, key in Supabase Vault), never the PIN;
    - the lockout works per device (5 in a row) and per username (20 in a row from any devices);
    - devices are told apart by a hashed IP;
    - one open alert per username, and usernames that aren't a kid's share one quiet alert;
    - attempts are trimmed after 30 days;
    - a trigger refuses any change to a kid's password or email.
  - `20261018010000_audit_prices`:
    - `final_close()`;
    - `fund_prices` and `fund_splits` are append-only;
    - `correct_fund_price` and `fund_price_corrections`;
    - `record_market_closure`.
  - `20261018020000_audit_jobs`:
    - two job chains: fund work waits for prices, the rest doesn't;
    - late money counts from the next Alberta midnight and gets the interest it missed, as its own line;
    - `gic_holdings.choice_ends` stretches her choice window;
    - pro-rata dividends;
    - reconciliation updated for all of these.
  - `20261018030000_audit_clock`: `mark_production()`, `app_now()` ignores the clock override on a marked database, and `check_time_rules()` gets a production-mark row.
  - `20261018040000_audit_outside_calls`: `outbox` and `queue_outside()`, the only door out of the database (does nothing in a preview).
  - `20261018050000_audit_agreement_gate`: the agreement is enforced by the database (see SPEC "Pre-launch audit decisions").
  - `20261018060000_audit_minor`:
    - Dad's screens can read more than 200 history lines;
    - the notice for a rate change hidden by a running special;
    - TRUNCATE is refused on the What's new tables.
- **Also changed:**
  - **kid-login:** server-made password, device-aware lockout, every failure answered in 1.5 s.
  - **The scripts that create kids:** a random hidden email, and the password comes from the server.
  - **The seed** refuses a marked production database.
  - **The time-machine and demo guards** refuse a marked database.
  - **The time machine** countersigns after she signs. Its reference model now has pro-rata dividends and the stretched GIC window.
  - **`supabase/config.toml`:** `max_rows` 20000 (growth_by_option already passed 1,000 rows for a 1-year range with 3 options), and `secure_password_change` on.
  - **Commit emails:**
    - the repo's git email is set to Dad's noreply address;
    - `npm run check:emails` runs in CI, and as a pre-commit hook (`.githooks`, `core.hooksPath` set on this computer);
    - commit `3d52ac7` is the one allowed exception.
  - **Docs:** `docs/RUNBOOK.md` (first part: never-do list, marking production, two production settings, commit emails). SPEC, with the dividend rule and a new "Pre-launch audit decisions" section, and MESSAGES updated.
- **Changes to stage-8 behaviour Dad should confirm** (they follow from the approved fix plan):
  - Once a new agreement version exists, her older signed version no longer allows deposits until she signs the new one.
  - Dad must countersign before approving her first deposit. MESSAGES §11's "Her deposit is in, but Dad hasn't signed yet" screen state can no longer happen; its text is still in the app, harmless.
- **Results (all local, 2026-10-08):**
  - `npm run test:db` (pgTAP): **1403 of 1403**, including the new `audit_fixes_test.sql` (81 known answers over a simulated Oct 2026 – Jan 2027).
  - `npm test` (Vitest): **210 of 210**.
  - `npm run timemachine`: **PASS, 14 of 14**, 103 of 103 actions agreed.
  - `npm run test:e2e` (Playwright): **83 of 83**, including the new test that guessing her PIN straight against Supabase Auth gets nowhere. The first run failed because the local functions container had stopped before this session began; after `docker start supabase_edge_runtime_big-bucks`, everything passed.
  - Lint and build: clean.
- **Not built yet (comes later in stage 4):**
  - the screens for "record a market closure" and "fix a close";
  - the outbox sender;
  - the production settings themselves.
- **Second audit (2026-10-08):** a fresh read-only agent reviewed the uncommitted fixes. Every first-audit finding is fixed, and no CREATE OR REPLACE lost a check, grant or log. It found:
  - **Must fix:** none.
  - **Should fix 1:** the per-device lockout trusts the first `X-Forwarded-For` entry, which a caller can fake, so only the 20-per-username lock really applies.
  - **Should fix 2:** a stored close that isn't "final" (an unexpected early close, or an early fetch of the right value) can't be confirmed by Dad, so the fund work stays stuck.
  - **Should fix 3:** approving needs Dad's signature on every version she signed, but Approvals only offers her latest, which can leave Dad stuck.
  - **Should fix 4:** the time machine never exercises the new late-money rule.
  - **Minor:** 11 items.
- **Dad's review of the second audit (2026-10-08):** fix all four should-fix items and all minor items, with three changes:
  1. **New agreement version:** only new deposits wait until she has signed it and Dad has countersigned. Everything else keeps working under the version they both signed before, with a Home banner asking her to sign. Dad still countersigns before approving her first deposit.
  2. **PIN reset:** a parent action in the app ("Reset Robin's PIN"), needing the authenticator code, logged, with a notice to her. She sets a new PIN at her next sign-in. Also available in the setup script.
  3. **RUNBOOK:** the 20,000-row setting goes in the Stage 4 production setup checklist.
- **Done so far (WIP, 2026-10-09):** `20261018050000_audit_agreement_gate` rewritten to decision 1 (it wasn't committed yet):
  - only new deposits wait on a new version;
  - approving needs Dad's signature on the latest version she signed, which is the one Approvals shows (no dead end);
  - nothing money-related works if there is no agreement version.

  `onboarding_test.sql` is updated for the new message. **Nothing has been re-run since this change.**
- **WIP commit, not pushed (2026-10-09):** Dad asked for a local work-in-progress commit of everything so far. From here on, CLAUDE.md's rule applies: the committed audit migrations are never edited again. The fixes below go in new migrations.
- **Second round, done (2026-10-09, local only, not pushed).** New migrations, because the first round is committed:
  - `20261019000000_audit2_logins`:
    - Lockouts escalate: 15 minutes, then an hour, then 24 hours within a day.
    - A device's count resets only on a right PIN from that same device.
    - The username-wide count is every wrong PIN in the last 24 hours; a right PIN doesn't reset it.
    - PIN reset:
      - `reset_kid_pin` (authenticator code, logged, a notice to her) signs her out everywhere and gives Dad a one-time 6-digit code, valid 7 days;
      - `check_pin_reset_code` and `finish_pin_reset` are for kid-login;
      - `set_kid_pin` is for the setup script;
      - `parent_logins` feeds the Settings card;
      - the codes live in a `private` schema.
    - `new_kid_login_key()` makes a new login key if the old one is lost.
  - `20261019010000_audit2_prices`:
    - Dad can confirm a non-final close with the same value.
    - `record_early_close` for an unexpected early close.
    - A closure is refused on a quarter's first trading day whose dividends are paid.
    - Dad's own rows don't count for the holiday warning.
    - Price fixes, settlement and dividends take turns via an advisory lock per fund and day.
  - `20261019020000_audit2_misc`: `assert_not_production()`, called by the seed, so the guard has a test.
- **Also changed:**
  - **Agreement gate** (`20261018050000`, rewritten before the WIP commit):
    - only new deposits wait on a new version;
    - approving needs Dad's signature on the latest version she signed.
    - Her Home banners are reworded: "Dad changed the house rules…" while she hasn't signed, then "You signed the new agreement! New deposits wait until Dad signs it too."
  - **kid-login:**
    - the device address comes from the platform's own headers (`cf-connecting-ip` / `x-real-ip`, else the last `X-Forwarded-For` entry);
    - every failure, server errors included, is padded to 1.5 s;
    - the PIN-reset sign-in flow.
  - **Kid login screen:** Dad's code, then a new PIN typed twice. Lock messages say "a break" and give minutes or hours.
  - **Settings → Logins:** "Reset {name}'s PIN", with a confirmation step and the code shown once.
  - **`npm run setup-account`:** a `pin` option.
  - **Time machine:**
    - a second late close: the Dow's Dec 31, 2027 close arrives Jan 5;
    - kid A's sale and the Jan 3 dividends post late, with the interest they missed;
    - the reference model has its own independent version of the late-money rule;
    - the model refuses a GIC choice before the nightly run has matured the GIC.
  - **Commit-email checks:**
    - the pre-commit hook reads git's real author and committer identities;
    - a new pre-push hook checks every commit about to be published;
    - `.gitattributes` keeps the hooks' line endings Unix.
  - **Time-machine guards:** they are now small tested functions (`scripts/timemachine/db.test.ts`).
  - **Placeholders** replace Dad's GitHub address in the test and RUNBOOK.
  - **Docs:**
    - RUNBOOK has the Stage 4 production checklist (including the 20,000-row setting, and checks that the login key, the login trigger and the device addresses work on production), PIN resets and a lost login key;
    - SPEC and MESSAGES are updated.
- **Not covered by a test (noted):**
  - "no agreement version at all" can't be set up in a test, because versions are append-only;
  - the new banners and Settings card are covered by the layout and PIN-reset end-to-end tests, not by unit tests.
- **Results (all local, 2026-10-09):**
  - `npm run test:db` (pgTAP): **1472 of 1472**, including the new `audit_second_test.sql` (69).
  - `npm test` (Vitest): **222 of 222**.
  - `npm run test:e2e` (Playwright): **84 of 84**, including the PIN reset end to end.
  - `npm run timemachine`: **PASS, 14 of 14**, 104 of 104 actions agreed. The 5 late-interest lines and the late sale and dividends match the independent model to the cent.
  - Lint and build: clean.
- **Third audit (2026-10-09):** a fresh read-only agent reviewed everything changed since the first audit. Every earlier finding is verified fixed, and there are no money, RLS or grant regressions.
  - **Must fix:** none.
  - **Should fix:**
    1. **Not signed out right away:** after a PIN reset, an open session keeps working until its access token runs out (up to 1 hour).
    2. **Lockout not cleared:** a PIN reset doesn't clear an active lockout, which can be up to 24 hours.
    3. **Device address unverified:** the RUNBOOK check can't catch a caller faking the device-address headers. It needs a forged-header test on production.
    4. **Setup-script PIN option is local only:** the RUNBOOK's fallback changes only the local database, and `set_kid_pin` doesn't sign her out.
    5. **Model too coarse:** the reference model treats a whole fund-day as late, while the database settles each trade and fund separately. They agree on today's scenario but would disagree on others.
    6. (Already done: the results above were recorded after the audit read this file.)
  - **Minor:** 11 items, including:
    - lock escalation restarts after each 24-hour lock;
    - closures and early closes don't take the price lock;
    - a closure overwrites an official holiday row;
    - no RLS on `private.kid_pin_resets`;
    - the hook files aren't marked executable (Mac and Linux).
  - **Test-coverage gaps:** 10.
- **Dad's review of the third audit (2026-10-09):**
  - fix all five should-fix items as suggested, all the minor items, and the main test-coverage gaps;
  - add the forged-header test to the production checklist;
  - no fourth full audit: verify each fix with targeted tests, then run every suite and the time machine;
  - commit locally, don't push.
- **Third round, done (2026-10-09). New migration `20261020000000_audit3`, and app and script changes:**
  1. **Ended sessions stop working at once.** `session_alive()` is checked by `my_account_id()`, `is_parent()` and `kid_account()`.
     - Verified:
       - `audit_third_test.sql`: after a reset, her old token can't act, read or pass row-level security, and an ended parent session isn't a parent;
       - the PIN-reset end-to-end test: her device from before the reset gets refused at once.
  2. **A PIN reset lifts her lockouts** and resolves the lockout alert (`clear_kid_lockouts`).
     - Verified: `audit_third_test.sql`.
  3. **Production checklist step 7:** the forged-header test (RUNBOOK).
     - Verified locally: `e2e/kidlogin.spec.ts` shows which header gives the device address, and that it's stored only as a hash. On your own computer the platform header can be forged, so the production check is what decides.
  4. **The setup script's PIN option:** RUNBOOK now says it's for your computer's copy only. `set_kid_pin` also signs her out and lifts lockouts.
     - Verified: `audit_third_test.sql`.
  5. **The reference model works trade by trade and fund by fund,** like the database. Money not yet posted by the run can't be spent in the model.
     - Verified by two new time-machine cases:
       - the Nasdaq-100's Sep 30, 2027 close arrives Oct 4: only its Oct 1 dividend is late, while the Dow and TSX pay on time;
       - on Dec 31, kid B's TSX buy settles on time while the Dow waits.
- **Minor items:**
  - **Lockouts:**
    - escalation counts locks over a week, so a lock after a 24-hour lock is 24 hours again;
    - the open alert shows the latest lock.
  - **kid-login:**
    - a comment explains the two quick, unrecorded answers;
    - if her new PIN was saved but signing in failed, the reply says so: "Your new PIN is saved!…".
  - **PIN reset:**
    - reset codes are hashed with their own prefix (`pin_reset_code_hash`; codes made before this migration are cleared);
    - Settings → Logins shows a code that ran out;
    - `private.kid_pin_resets` has row-level security.
  - **Closures and early closes:**
    - they take the same per-fund, per-day lock as settlement;
    - a closure keeps an official holiday row's source.
  - **Agreement and approvals:**
    - approving needs her signature;
    - before Dad signs her first agreement, one first deposit at a time.
  - **Other:**
    - `mark_production()` dates its rows by the app clock;
    - both git hooks are executable (mode 755);
    - the Home banner logic is a small tested function (`homeBanner`).
- **Test-coverage gaps closed:**
  - **kid-login, called directly** (`e2e/kidlogin.spec.ts`):
    - every failure takes 1.5 s, known username or not;
    - the order the device address is taken in, and that it's stored hashed;
    - wrong reset codes count as wrong PINs;
    - the right code leads to a new PIN, and works only once.
  - **"Record an early close" refusals:** a kid or Dad without his code; once a trade has settled at the usual close; on a non-trading day; and its grants.
  - **Also covered:**
    - `parent_logins` refusals;
    - `set_kid_pin` ending a pending reset;
    - `reset_pending` after expiry;
    - approving without a signature;
    - the Home banners.
- **Results (all local, 2026-10-09):**
  - `npm run test:db` (pgTAP): **1510 of 1510**, including `audit_third_test.sql` (38).
  - `npm test` (Vitest): **226 of 226**.
  - `npm run test:e2e` (Playwright): **87 of 87**.
  - `npm run timemachine`: **PASS, 14 of 14**, 105 of 105 actions agreed; 7 late-interest lines and the on-time trades and dividends match the model to the cent.
  - Lint and build: clean.
- **Still open (by design):**
  - the advisory lock is checked by its source text only (two sessions can't run at once in pgTAP);
  - `max_rows`, `secure_password_change` and the hooks' executable bit can't be tested automatically: RUNBOOK and the commit carry them;
  - the forged-header result on production is a Stage 4 checklist step.
- **Dad approved the audit fixes (2026-10-09).** Pushed to GitHub `main` as commit `60dbd20` (with the earlier work-in-progress commit `a34f0cf`). The pre-push email check passed.
- **CI on GitHub:** run 38019899477 passed on 2026-10-09 for commit `60dbd20`, both jobs green: https://github.com/JarrettWD/Big-Bucks/actions/runs/38019899477
  - **test:** commit-email check, lint, unit tests, type-check and build, database tests (pgTAP).
  - **timemachine:** the simulated year against the reference model.
- **Next:** Stage 4 Part A, below. Stage 12: a fresh read-only audit of changes since the third pre-launch audit before the girls' real accounts.

#### Stage 4 plan, approved by Dad (2026-10-09)

Facts checked on 2026-10-09:
- **Supabase Free:** projects pause after 1 week of inactivity; 2 active free projects; 500 MB database; no backups; 1 day of logs.
- **Supabase Pro:** from US$25/month, never pauses, daily backups kept 7 days.
- **Alpha Vantage free key:** 25 requests a day.

**Dad's answers:**
1. **Supabase plan:** Free, permanently, with the daily keep-alive. No Pro. Two triggers become **alerts only**, so Dad hears straight away:
   - **The project paused:** the daily health check can't reach it, so the workflow fails and GitHub emails Dad.
   - **The database passes about 400 MB:** a `database_size` alert from the health check.

   **Stage 5 must move the scheduled workflows (health check, backup) to the private backup repo.** That repo gets a commit every day, so GitHub never turns its schedules off for inactivity (it does after 60 days without commits).
2. **Price provider:** Alpha Vantage free key. The key exists; Dad stores it himself as a Supabase secret and never pastes it anywhere.
3. **Backfill:** option A.
   - The last 100 days come from the free daily series.
   - Older history comes from the free weekly series, marked as weekly.
   - No trade ever settles on a backfilled price.
4. **Region:** Canada (Central).

**Part A: build and test locally (no production).**
- **A1. Migrations:**
  - **Price source:** `fund_prices.source` (`daily` or `weekly_backfill`).
  - **`store_close()`:** server only, and the only way a close is saved. It refuses:
    - a close before that market's close time;
    - a non-trading day.

    It raises a quiet alert when a close moves more than 25% with no split recorded.
  - **`record_split()`:** future dates only, or today before the nightly run.
  - **`nightly_kick()`:** pg_cron calls it every 30 minutes from 22:00 to 04:30 UTC. It does nothing:
    - before 4:30 pm Alberta time (worked out with `edmonton_local()`);
    - when tonight's work is already finished;
    - when the function's address and key aren't in Vault.

    Otherwise it queues one call to the `nightly` Edge Function through the outbox.
  - **`send_outbox()`:** the one named sender, through pg_net. It stops at once in a preview.
  - **`missing_price` alert:** at 9:00 pm Alberta time, one per fund per day.
  - **Size alert:** a `database_size` alert past about 400 MB (from the health check).
  - **Extensions:** turn on pg_cron and pg_net, and schedule the job.
- **A2. Edge Function `nightly`** (server only, secret key). In order:
  1. **Prices:** one `TIME_SERIES_DAILY` call per fund covers every missing trading day. Retries, never a guess, and a budget of 20 calls a day.
  2. **Splits:** `SPLITS` once a week per fund.
  3. **Jobs:** `run_daily` through today, or through yesterday before 4:30 pm.
  4. **Check:** `reconcile` for every date not yet checked.

  On Dad's computer it uses a made-up price source, so no key is needed to test it.
- **A3. Edge Function `health`** (secret key):
  - returns `health_check()`, and an error status when anything is open (database size included);
  - a "send test alert" mode;
  - the GitHub workflow never holds the service role key.
- **A4. GitHub workflows:**
  - `health-check.yml`: daily, plus a manual **Send test alert** option. It's also the keep-alive.
  - `backfill-prices.yml`: manual run only.
- **A5. `scripts/prod/setup-account.ts`:** accounts and PIN resets on production. It needs all of these:
  - `--production`;
  - the project ref, typed to confirm;
  - the service role key only from Dad's own terminal for that session, never saved.
- **A6. `deploy.yml`:** builds the app with the production address and anon key from GitHub repository variables.
- **A7. Tests:**
  - **pgTAP:**
    - `store_close` refusals;
    - `nightly_kick` timing (4:29 pm vs 4:30 pm Alberta) and never repeating finished work;
    - `send_outbox` in a preview;
    - the 9:00 pm missing-price alert;
    - recording splits;
    - the size alert.
  - **End-to-end:** the local nightly function, with the made-up price source, **catches up after a skipped day**.
  - **Also:** the time machine (the nightly jobs count as money logic) and every other suite.
- **A8. Docs:** RUNBOOK gets the full production setup, plus "a close is missing", "the project paused" and "the database is getting big". SPEC, PROGRESS and ACCEPTANCE are updated.

**Part B: production setup.** ✋ = Dad by hand. Claude runs nothing on production without Dad's OK on that step.
- **B1. ✋ Create the project.** Supabase Dashboard → **New project**:
  - Name `big-bucks`;
  - a strong database password, kept in Dad's password manager;
  - Region **Canada (Central)**;
  - Plan **Free**.
- **B2. ✋ Sign-in settings.** Under **Authentication**:
  - **Sign In / Providers**: **Allow new users to sign up** off; **Email** on; **Secure password change** on.
  - **Multi-Factor**: **TOTP** on.
  - **URL Configuration**: Site URL `https://jarrettwd.github.io/Big-Bucks/`.
- **B3. ✋ Data API.** **Project Settings** → **Data API** → **Max rows** `20000` → **Save**.
- **B4. ✋ Edge Function secrets.** **Edge Functions** → **Secrets** → **Add new secret**:
  - `ALPHAVANTAGE_API_KEY`;
  - `NIGHTLY_KEY` (a long random string);
  - `HEALTH_CHECK_KEY` (another).
- **B5. Link, push, deploy.**
  - ✋ Dad runs `npx supabase login` once.
  - Then, with Dad's OK, Claude runs `npx supabase link`, `npx supabase db push` and `npx supabase functions deploy` (kid-login, nightly, health), and shows the output of each.
- **B6. ✋ SQL Editor:**
  - RUNBOOK checklist steps 1–3: `mark_production()`, `check_time_rules()`, the login key and the login trigger;
  - two Vault entries: the nightly function's address and its key.
- **B7. ✋ GitHub:**
  - Repo **Settings** → **Secrets and variables** → **Actions**: secret `HEALTH_CHECK_KEY`; variables `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY`.
  - Your picture → **Settings** → **Notifications** → **Actions**: **Email** on, failed workflows only.
- **B8. ✋ Backfill:** **Actions** → **Backfill prices** → **Run workflow**. About 6 Alpha Vantage calls; the first checks that `XIC.TRT` works.
- **B9. Deploy, accounts and phone:**
  1. ✋ **Actions** → **Deploy to GitHub Pages** → **Run workflow**.
  2. Dad's parent account and one **test** kid, with the production setup script. The girls' real accounts wait for the Stage 12 audit.
  3. ✋ Install the app on Dad's phone from Chrome.
  4. ✋ RUNBOOK steps 6–7: the device-address check and the forged-header test.

**Part C: done when:**
- [ ] Locally, the nightly run catches up after a skipped day.
- [ ] `check_time_rules()` passes on production.
- [ ] Production has a few nights of real closes for DIA, QQQ and XIC.
- [ ] ✋ **Send test alert** reaches Dad's email.
- [ ] Every test suite and the time machine pass, CI is green, and PROGRESS is updated.

**Order of work:** Part A in a fresh session (Dad clears the chat first), then stop for review before B1.

#### Stage 4 Part A: built and tested locally (2026-10-09; approved by Dad)

Nothing touched production.

- **A1. Migration `20261021000000_stage4_nightly`:**
  - `fund_prices.source` (`daily` / `weekly_backfill`). `final_close()` now returns only daily closes, so a weekly one can never settle a trade, pay a dividend or write a market-move note.
  - `store_close()` (server only, the only way a close is saved) and `store_closes()` (several at once; refusals reported, not fatal). Refuses before the close time, a non-trading day, and a weekly close on or after the first account's day. Never overwrites ("already" / "differs"). A move over 25% with no split in between raises a quiet `price_jump` alert. Storing a close settles its missing-close alert. Takes the same per-fund, per-day lock as settlement.
  - `record_split()`: future days, or today before tonight's split job. Too late, or a different ratio for a recorded split, changes nothing and raises a `late_split` alert for Dad. Splits from before any account are ignored ("history").
  - The price-call budget: `price_calls` (new table, parent read only), `claim_price_call()` (20 a day), `finish_price_call()`.
  - `nightly_target()`, `missing_closes()`, `nightly_status()`, `nightly_plan()`, `reconcile_through()`.
  - `nightly_kick()`: does nothing without its Vault entries, before 4:30 pm Alberta time, or once tonight's work is done; at most one call per 25 minutes; from 9:00 pm, `raise_missing_price_alerts()` (one per fund and day).
  - `send_outbox()`: the one named sender, through pg_net, address and key read from Vault at send time (never stored in a table). Stops at once in a preview.
  - `database_size_alert()` / `check_database_size()` (over 400 MB, one open at a time) and `raise_test_alert()` (the health check's "Send test alert").
  - `set_nightly_vault()` (owner only, SQL Editor): saves the address and **makes the key in Vault**, answering it once.
  - pg_cron and pg_net turned on; the job `big-bucks-nightly` runs `select public.nightly_kick(); select public.send_outbox();` at `0,30 22,23,0,1,2,3,4 * * *` UTC.
- **A2. Edge Function `nightly`** (`supabase/functions/nightly`, logic in `supabase/functions/_shared/lib.ts`): prices (one daily-series call per fund with missing days, one retry, about 5 calls a minute, stops making calls after 95 s so it never hits the 150 s platform limit), splits weekly, `run_daily`, `reconcile_through`. Mode `backfill`: daily series (100 days) plus weekly series back 2 years, TSX first. Prices stay strings from provider to database (no floating point). Locally it uses the made-up price source (`PRICE_SOURCE=fake` in `supabase/config.toml`), refused on hosted Supabase, as is any key starting `local-`.
- **A3. Edge Function `health`:** `check_database_size()`, then `health_check()`; 200 when clear, 503 when anything is open. Its answer holds only kinds of problems and job names (the workflow log is public), never alert wording or names.
- **A4. Workflows:** `health-check.yml` (daily 14:00 UTC = 8:00 am Alberta, plus the manual **Send test alert** tick; also a plain API request as the keep-alive) and `backfill-prices.yml` (manual only).
- **A5. `scripts/prod/setup-account.ts`** (`npm run setup-account:prod -- --production`): the ref typed twice, the service role key pasted hidden for that run only, refuses a key of the wrong role or project, and refuses a database not marked as production. Asks you to type "real" before a non-test kid. Account creation and the prompts moved to `scripts/shared/` (the local script uses the same code).
- **A6. `deploy.yml`:** builds with `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` from repo variables; refuses if missing, not `https://*.supabase.co`, or a service role / secret key.
- **A7. Tests:**
  - `supabase/tests/stage4_nightly_test.sql`: **90 known answers** over Feb–Mar 2027: store_close refusals (2:59 vs 3:00 pm, weekend, holiday, bad prices), never overwriting, weekly closes never final, the 25% alert with and without a split, splits (future, today before and after the split job, late, history, different ratio), the budget (20, then refused, fresh next day), the kick at 4:29 vs 4:30 pm, waiting, "done" never repeated, the 9:00 pm alert (8:59 none, one per fund, not repeated, fails the health check), the sender in a preview and out of one (to the Vault address and key, key never in the outbox), the size and test alerts, set_nightly_vault, grants, and the schedule.
  - `parent_approvals_test.sql`: its "only the named sender may call out" check compared names as `public.send_outbox()`, while Postgres prints `send_outbox()`, so until now **its "the sender stops in a preview" check never matched anything**. It now compares by identity, and does check the real sender. `schema_test.sql` lists `price_calls`.
  - `supabase/functions/_shared/lib.test.ts` (16) and `scripts/prod/guards.test.ts` (3), in `npm test`.
  - `e2e/nightly.spec.ts` (3, its own project, last): a wrong key gets nothing; **the local nightly function catches up after a skipped trading day** (every close final, every job done for the skipped day and the next, both reconciled with no problems, a second call fetches nothing); and the database kicks the run itself (`nightly_kick` + `send_outbox` → pg_net → the function → done; the next kick says "done").
- **A8. Docs:** RUNBOOK rewritten with the full production setup (14 steps, the old checklist folded in), "How the nightly run works", "A close is missing", "The project paused", "The database is getting big", and the production PIN option. SPEC has "The nightly run, prices and alerts" in Build decisions and four data-model rows. ACCEPTANCE has three new boxes.
- **Results (all local, 2026-10-09):**
  - `npm run test:db` (pgTAP), on a fresh database as CI has it: **1600 of 1600** (33 files); **1603 of 1603** after the mutation-check fixes.
  - `npm test` (Vitest): **245 of 245**.
  - `npm run timemachine`: **PASS, 14 of 14**, 105 of 105 actions agreed.
  - `npm run test:e2e` (Playwright): **90 of 90** (87 before, plus the 3 nightly tests).
  - Lint, type-check and build: clean.
- **Differences from the approved plan, for Dad to confirm:**
  1. **`NIGHTLY_KEY` is made by the database, not by you** (`set_nightly_vault()`, RUNBOOK step 7), because the SQL Editor keeps a history of queries and a pasted key would stay in it. So B4 has two secrets, and the nightly key is added after the SQL Editor step.
  2. **The backfill workflow needs `NIGHTLY_KEY` as a GitHub secret too** (RUNBOOK step 8). The plan's B7 listed only `HEALTH_CHECK_KEY`.
  3. **"Send test alert" also puts a test alert on the Dashboard** (ACCEPTANCE says dashboard and email). Until you tap Acknowledge, the morning health check keeps failing.
  4. **A split reported too late raises a loud alert** (`late_split`); the plan only said "future dates only". The 25% move is a quiet alert, as planned.
  5. Deploy and accounts (RUNBOOK step 10) come before the test alert (step 11), so you can see it on the Dashboard.
- **Known issues and limits:**
  - Not tested against the real Alpha Vantage: parsing follows its documented replies (unit tests), and the first backfill call checks `XIC.TRT` (B8).
  - Whether an Alpha Vantage close fetched at 4:30 pm Alberta could still be preliminary isn't known; the 25% alert and Dad's fix-a-close are the guard.
  - The screens for "record a market closure" and "fix a close" are still not built (RUNBOOK says "stop and ask" for now).
  - The Edge Functions aren't type-checked by `tsc` or ESLint (Deno code); they ran in the local edge runtime and the end-to-end tests.
  - `cron.job_run_details` (about 14 rows a night) isn't trimmed automatically; RUNBOOK's "getting big" section covers it.
- **Notes for Stage 5:** `prelaunch_reset()` should keep `price_calls` (like prices) or clear it; Vault's nightly entries don't move to a new project (redo RUNBOOK step 7 after a restore).
- **Dad to do by hand:** review Part A. Then Part B starts at B1 (RUNBOOK "Production setup").
- **Dad's review (2026-10-09):** Part A approved, with all five changes above. Two follow-ups before committing:
  1. A mutation check of the key safety guards (below).
  2. The closure and fix-a-close screens go on the list to finish before Stage 12 (Stage 12 entry).
- **Mutation check (2026-10-09, local only).** Each guard was broken on purpose in the local database (one precise change to the live function, trigger or policy), the tests that should catch it were run, and the original was put back exactly by a script, followed by a fresh reset. For the kid-login function, the edge runtime was restarted after each change, and a direct call confirmed the break was live.
  - **35 breaks in all. After the fix below, every one is caught, each by the assertion you'd expect:**
    - Preview sender: `send_outbox` and `queue_outside` without their `in_preview()` check.
    - PIN lockout:
      - 5 → 500 per device, 20 → 2000 per username;
      - locks recorded but never enforced;
      - kid-login's own lock checks removed (caught by `e2e/kid.spec.ts`).
    - Direct sign-in bypass: her Auth password = her PIN; a kid allowed to change her own password.
    - Kid-to-kid isolation: the `transactions` and `accounts` read policies opened to all; `can_read_account` saying yes to anyone.
    - Append-only:
      - UPDATE/DELETE on transactions, rates, settings, fund_splits and parent_actions;
      - `fund_prices` made editable;
      - TRUNCATE on transactions, parent_actions and fund_prices.
    - Parent action log: `log_parent_action` writing nothing.
    - 7-day cut rule: rate cuts, and cap and yield cuts.
    - Correction limits: over the deposit cap, over her free savings, more than the line it fixes.
    - Agreement gate: a deposit without signing, before signing a new version, or before Dad countersigns a new version; a second first deposit before Dad signs; trades and withdrawals before Dad signs.
  - **Missed, and fixed:**
    1. **TRUNCATE on `settings`, `rates` and `fund_splits` passed every test.** `clock_test.sql` accepted *any* error for `truncate settings` (a foreign-key error satisfied it), and `truncate rates cascade` was refused by a *neighbouring* table's guard, so the rates guard itself was never tested. `fund_splits` had no TRUNCATE test. `append_only_test.sql` now checks all 13 append-only tables:
       - each one's UPDATE/DELETE and TRUNCATE guards exist, are switched on and fire on the right operations (this also covers tables that are empty in a test);
       - each one refuses TRUNCATE **by its own guard**, with every other table's TRUNCATE guard switched off for that moment.

       Re-run: all six TRUNCATE breaks are now caught, plus a code-level break (the guard function letting only `rates` be emptied), which only the second check can see.
    2. **The "sender stops in a preview" check matched nothing** (found in Part A, fixed then; confirmed caught above).
  - **Not a gap:** removing only kid-login's early lock check still refused a locked device with the right PIN (423), because `record_login_attempt` checks the lock again. That's defence in depth.
  - **Noticed (older, not a guard):** `npm run test:db` only passes on a freshly reset database (`npx supabase db reset`). With the demo loaded, about 70 tests fail: they count the seed's own rows, for example "every rate row is still there" expects exactly 7 rates. That's how CI runs it (fresh), and it has been true since the demo existed. On this computer, run `npx supabase db reset` before `npm run test:db`. It's not caused by the nightly test: a fresh demo shows the same failures.
- **Committed and pushed (2026-10-09):** commit `4b418dc` on `main`. CI run 38027684395 passed with both jobs green: https://github.com/JarrettWD/Big-Bucks/actions/runs/38027684395
  - **test:** emails, lint, unit tests, build, pgTAP.
  - **timemachine:** the simulated year against the reference model.
- **Next:** Part B, step B1 (RUNBOOK "Production setup", step 1).

#### Stage 4 Part B: production setup (started 2026-10-10)

- **Done so far (RUNBOOK "Production setup"):**
  - steps 1–4 by Dad: project `qcjplrvbpqdvmoundipw`, Canada (Central), Free plan; sign-in settings; Max rows 20,000; two function secrets;
  - step 5: Dad linked the folder; with his OK, Claude ran `db push` (all 42 migrations, no seed) and deployed `kid-login`, `nightly` and `health`;
  - step 6: marked production; `check_time_rules()`, the login key and guard, and the timer all checked;
  - step 7: `set_nightly_vault()`, and `NIGHTLY_KEY` set;
  - step 8: GitHub secrets, variables and notifications;
  - step 9: backfill. Each fund has 100 daily closes to Oct 9, 2026 and 84–85 weekly closes back to Oct 11, 2024. No alerts;
  - step 10: app deployed, parent account and one test kid made with `setup-account:prod`, parent signed in on Dad's phone (authenticator set up);
  - step 11: **the test alert reached Dad's email** and showed on the Dashboard, where he acknowledged it. The second run was red, as expected before the first nightly run.
  - step 12: device addresses. Two Wi-Fi sign-ins gave the same `client` code, and mobile data gave a different one: the device lockout tells devices apart.
  - step 13: forged headers, run by Claude with Dad's OK, using the public anon key read from the live app.
    - With a faked `cf-connecting-ip`, Cloudflare refused all three calls at the door (403, "error code: 1000").
    - With only `x-real-ip` and `X-Forwarded-For` faked, all three reached the login (401, about 1.75 s each), and `tries_left` went 4 → 3 → 2 across different fake addresses. The `client` code was the same on all three rows: **pass**.
    - Test rows deleted. RUNBOOK step 13 corrected (no `cf-connecting-ip`; `curl.exe` in PowerShell).
- **Must fix before Stage 4 is done (Dad, 2026-10-10):**
  1. **Installing on Dad's Samsung fails** ("could not open app"; App info shows no version, so Chrome's WebAPK never finished). The live manifest, scope, start_url, icons and service worker check out. Fix: give the manifest an explicit `id` (`/Big-Bucks/`) and drop the portrait lock (CLAUDE.md requires landscape, tablets and foldables). Then retry. Samsung's Auto Blocker can also block WebAPKs; that setting is Dad's call. Using a Chrome shortcut meanwhile.
  2. **Health check in plain words:** when it fails only because jobs are behind (no open alert), the workflow message and the Dashboard say so ("Nightly jobs haven't finished since …"), not "open the Dashboard". A brand-new account isn't "behind" before its first nights could have run (today the first morning after setup is a false red for interest).
- **Must fix before the girls' accounts (Dad, 2026-10-10):**
  - `setup-account:prod`: pasting into the hidden prompts was unreliable in PowerShell. Add a clipboard option (read the key from the clipboard, never shown or saved).
- **The three fixes, built and tested locally (2026-10-10; not committed, nothing redeployed, awaiting Dad's OK):**
  1. **Phone install:** the manifest has `id: "/Big-Bucks/"` and no orientation lock (`vite.config.ts`). `e2e/app.spec.ts` checks id, start_url, scope and no lock. Landscape layouts were already covered by `e2e/layout.spec.ts`. Needs the app redeployed, then Dad retries the install (Auto Blocker left as it is, to learn which cause it was).
  2. **Health check in plain words:** migration `20261022000000_health_words`:
     - `jobs_behind()` counts a job only once it could have run since the first account opened (no false red the morning after);
     - `health_check()` gains a `summary` ("Nightly jobs haven't finished since Feb 1 (…). They catch up by themselves at the next evening run; …", or "1 open alert: open the parent Dashboard to see it.", or "All well."), with job names, dates and counts only;
     - `parent_nightly_status()` (parent with MFA) gives the Dashboard the same words, shown in the Alerts card.
     - The health function passes the summary on, and `health-check.yml` prints it as the error line.
     - Tests: `health_words_test.sql` (16).
     - Needs `db push`, the health function redeployed, and the app redeployed.
  3. **Clipboard option:** in `setup-account:prod` (and the local script), pressing Enter at the key or password prompt reads the clipboard (`scripts/shared/clipboard.ts`: PowerShell `Get-Clipboard` on Windows). It's never shown, it's checked, and the clipboard is cleared straight after; a password from the clipboard isn't asked twice. Tests: `scripts/shared/prompt.test.ts` (8). Checked for real on Dad's Windows computer with a marker value (read, cleared, empty after). No redeploy needed; RUNBOOK step 10 updated.
- **Results (local, 2026-10-10):**
  - pgTAP **1619 of 1619** (fresh database);
  - Vitest **253 of 253**;
  - time machine **PASS, 14 of 14** (31 of 31 planned outcomes, health checks included);
  - Playwright **90 of 90**;
  - lint and build clean.
  - Not checked by eye: the Dashboard's "jobs behind" line (the demo is never behind); its wording is tested in pgTAP.
- **Made live (2026-10-10, each with Dad's OK):**
  - commit `a013ea4`, with CI run 38080462474 green (test and timemachine);
  - `db push` of `20261022000000_health_words` (dry run first: that one migration, no seed);
  - `functions deploy health`;
  - Dad ran Deploy to GitHub Pages: green. The live manifest has `id: "/Big-Bucks/"` and no orientation.
- **The Samsung install after the fix:** still blocked, now by Play Protect ("built for an older version of Android"). Dad uses a Chrome shortcut. The full-screen app goes through the TWA evaluation (Stage 12 list); the comparison with the Inventory app is noted there.
- **Part C status:**
  - [x] Locally, the nightly run catches up after a skipped day.
  - [x] `check_time_rules()` passes on production.
  - [x] Send test alert reaches Dad's email (and the Dashboard).
  - [x] Every suite and the time machine pass, CI is green, and PROGRESS is updated.
  - [x] **Production has a few nights of real closes for DIA, QQQ and XIC** (Mon–Wed, Oct 12–14, 2026; see the close-out).
- **Dad to do by hand:** RUNBOOK step 14 each evening Mon–Wed, and check the morning Health check.

### Stage 8 — Parent screens, settings and onboarding, local only: complete (2026-10-07)

The whole stage in one place. The details, Dad's decisions and each review are in the entries below.

- **Built:**
  - **Part A, Approvals:**
    - deposits, withdrawals and "Something looks wrong?" questions, each previewed (the real action, rolled back, with `in_preview()` on) and confirmed;
    - the append-only `parent_actions` log of every parent action;
    - previews that can never reach outside the database.
  - **B1:** request expiry as a parent setting (3–30 days, with a notice to the girls), and the Dashboard (the girls' figures, what you owe, what's waiting, the 48-hour warning, GICs coming due, automatic moves, notices read, the holiday warning).
  - **"View as <kid>":** her real screens, read-only, through `parent_view`.
  - **B2, Settings:**
    - rates and specials, the cap, request expiry, inflation, dividend yields and feature switches, each with a preview of every notice and when it's sent;
    - 7 days' notice for any cut (rates, yields, the cap), checked day by day;
    - Cancel for a planned change;
    - rewording market-move notes and **?** explanations;
    - the Download backup button, placed and switched off until stage 5.
  - **B3, Fix a mistake:**
    - a new linked correction line, with a note, rounded in her favour;
    - no single correction larger than the cap;
    - a confirming tap to take money, and the amount typed again to add more than $100;
    - a reduction never more than its line or her free savings;
    - it counts in the graphs like the line it fixes;
    - her history and notice name what it fixes.
  - **B4, onboarding:**
    - the welcome and a required tour;
    - the account agreement (Dad's reviewed wording, numbers from the settings in force and the engine's own rules, a frozen signed copy, Dad's countersignature on his phone, new versions signed again);
    - signing before her first deposit (enforced by the database);
    - the app locked to onboarding until both have signed and her first deposit is in;
    - resuming where she left off;
    - her first deposit asked for, and asked again after a no, inside her first decision;
    - What's new.
- **Migrations added in stage 8:**
  - `20261011000000_parent_audit_approvals`
  - `20261012000000_request_expiry_dashboard`
  - `20261013000000_parent_view`
  - `20261014000000_settings_screen`
  - `20261015000000_fix_a_mistake`
  - `20261016000000_onboarding`
  - `20261017000000_onboarding_resume`
- **Final results (all run locally on 2026-10-07):**
  - `npm run test:db` (pgTAP): **1278 of 1278**, from empty.
  - `npm test` (Vitest): **202 of 202**.
  - `npm run test:e2e` (Playwright): **82 of 82**, including every new screen at all six sizes with normal and large text.
  - `npm run timemachine`: **PASS, 14 of 14** with 103 of 103 actions agreed, on the B4 code (2026-10-05). Rounds 2 and 3 changed no money logic: `request_deposit` and its rules are unchanged since that run. CI ran the time machine on the push: passed.
  - Lint is clean and the build succeeds.
- **ACCEPTANCE.md:** nothing can be ticked yet: every Phase 1 box is proven live in the solo beta, and "Before any real money" needs stage 4.
  - **Ready for the solo beta** (built and tested locally; to be proven live with test-kid accounts):
    - **Accounts and logins:** each girl logs in with username and PIN; 5 wrong PINs lock for 15 minutes and alert Dad; Dad's login needs the second factor; **onboarding and the signed account agreement**.
    - **Money in and out:** a deposit holds, Dad approves, it lands in savings; a declined request shows Dad's reason; an unanswered request expires (after the request-expiry setting, 7 days to start) and releases the hold; a deposit over the cap is blocked; a withdrawal waits 24 hours; cashing out of a GIC or fund goes through savings.
    - **Savings and GICs:** interest on the 1st matching "How was this calculated?"; a 1-month GIC maturing on the right day, rounded up; the maturity banner and the 7-day move to savings; breaking a GIC early.
    - **Stock funds:** settlement at the next close (Friday evening settles Monday); one trade per fund per day; 2:00 pm summer and 3:00 pm winter settlement times; a partial sell; the standard note on a day over 2%; the quarterly dividend (already proven in the time machine).
    - **Rates and settings:** a savings rate change with its notice and 7-day default; existing GICs keeping their locked-in rate; a special ending on its end date; a cap change reaching both girls.
    - **Safeguards:** "Something looks wrong?" with Dad's reply in her history; the nightly reconciliation; a skipped night caught up with no duplicates; trades waiting through a price outage (all proven in the time machine, to be proven live).
  - **Waiting for later stages:**
    - **Stage 4 (live setup):** `check_time_rules()` on production; each fund tracking its ETF to the cent (live prices); a test alert by email; "the project has never paused".
    - **Stage 5 (backups):** the daily backup to GitHub and Dad's computer, a restore into the local copy, and the Download backup button.
    - **Phase 2** boxes are stages 9–12.
- **Known issues and notes:** see each part's entries below. The main ones:
  - rates change one at a time;
  - rewording in the app doesn't reach the repo files;
  - "Make it yours" and "your first wish" join onboarding with stages 9 and 10;
  - the local `vector` (logging) container keeps restarting, which nothing uses.
- **Dad to do by hand:** nothing for stage 8. **Next: stage 4 (live setup).** Dad's rule from 2026-10-04 applies first: before creating real accounts or any real deposit, an independent pre-launch audit of the whole money engine and security setup (fresh agent, read-only), fix the findings, then proceed.

### Stage 8 — Parent screens, settings and onboarding, local only (started 2026-10-03)

- **The plan Dad approved (2026-10-03):**
  - **Part A, the Approvals screen** (deposits, withdrawals and "Something looks wrong?" questions), then stop for Dad's review.
  - **Part B, the rest:** the dashboard, settings (rates, specials, cap, inflation, yields, feature switches, notes and glossary wording, the Download backup button placed but off until stage 5), onboarding with the account agreement and "What's new", and **Fix a mistake**.
  - **Phone first:** Dad mostly uses a Samsung S26 phone, sometimes a PC. Every screen still follows the screen-size rule.
  - **Every parent action that changes money or rates** shows a summary and a confirmation first, and is recorded with who did it and when.
  - Parent wording can be plainer; anything the girls see as a result goes in MESSAGES.md.
  - The demo data fills the screens.
- **Dad's additions at approval:**
  1. **Previews never cause anything outside the database,** now or later (for example push notifications in a future stage). A test enforces it, and CLAUDE.md tells future notification code to skip previews.
  2. **Recreating the parent functions changes nothing except adding the log row,** with a test or diff check proving behaviour is otherwise unchanged.
  3. **Fix a mistake (Part B):** from any history line and from a question. Corrections can go either way, but each is a new linked entry (never an edit), has a note she can read, rounds in her favour, needs an extra confirmation when it reduces her balance, and can never take savings below zero. Known-answer tests first, plus a time machine run.
- **Part A, the Approvals screen: built, waiting for Dad's review (2026-10-03).** Not committed yet.
- **Migration `20261011000000_parent_audit_approvals.sql`** (new):
  - **`parent_actions`, the log of every parent action:** who (`done_by`), when (`done_at`, from `app_now()`), what, which kid, the request, question, rate, setting or alert it was about, a plain-English summary and the details (note, reason, answer, new rate…).
    - Append-only for every role, the database owner included (the same triggers as the ledger).
    - Only the parent with the code can read it; kids can't, even about themselves.
    - It stores the user id, so Mom's login (version 2) shows as her.
  - **The six parent actions are logged without being changed** (Dad's addition 2):
    - `approve_request`, `decline_request`, `answer_question`, `acknowledge_alert`, `add_rate` and `set_setting` were **renamed** to `…_unlogged`, not edited. Their bodies are byte for byte what stages 2 and 3 committed.
    - A new function with the same name, arguments, defaults, result and security settings calls the committed one, then writes one log row, in the same transaction. If the action is refused, nothing is logged.
    - Nobody can call the `…_unlogged` functions directly, so nothing can skip the log.
  - **Previews stay inside the database** (Dad's addition 1):
    - `in_preview()` is true while a preview's dry run is running.
    - `move_preview` (Buy / Sell) is wrapped the same way (renamed to `move_preview_unflagged`, body unchanged) and turns the flag on for its dry run.
    - **CLAUDE.md** (Security rules) now says: anything that reaches outside the database (push notifications, email, HTTP via pg_net or an Edge Function) must check `in_preview()` and do nothing in a preview; never use a Supabase database webhook for it; any new preview turns the flag on. It also says every parent function writes one log row.
  - **`parent_inbox()`:** everything the Approvals screen shows. Every amount, date and time comes from the database:
    - deposits and withdrawals waiting, real kids first, then test accounts, oldest first;
    - when each was asked, the 24-hour unlock time and the seconds left, when it expires and the seconds left;
    - for a deposit: the cap, money put in so far, deposits waiting and room left;
    - for a withdrawal: savings, on hold and free to use;
    - savings after approving;
    - open questions, with the history line they're about (the kid's own `my_activity` line, including its "How was this calculated?" working);
    - the latest 20 decisions from the log, with who and when.
  - **`parent_decision_preview(kind, id, text)`:** what approving, declining or answering would do.
    - It runs the real (logged) action with `in_preview()` on, captures the notices she'd get and the log line, then always rolls it all back.
    - A rule the action would break comes back as the action's own message.
    - Kids and a parent without the code are refused outright.
- **The screen (`src/parent/approvals/`):**
  - **Tabs:** Dashboard · **Approvals** (with the number waiting) · Settings, at the bottom on phones and along the top from 720 px.
  - **Approvals:** "Deposits and withdrawals", then "Questions" (side by side from 960 px), then "Recent decisions".
    - **Each request card:** the amount, the kid (test accounts tagged **Test**), when she asked, and the money behind it. A withdrawal inside its 24 hours shows "🔒 24-hour wait: you can approve from Oct 4 at 10:38 pm (in 23 h 59 min)", and its **Approve** stays off. The countdown counts the database's seconds; when it runs out, the screen asks the database again. The expiry date turns bold in the last 24 hours.
    - **Approve:** the summary ("Approve Robin's $50.00 deposit?"), the cash reminder with her savings before and after ("Only approve once you have Robin's $50.00 in cash… $402.70 → $452.70"), an optional note, **Robin will see:** with the real notice, then **Yes, approve $50.00** or **Back**.
    - **Decline:** a reason is required; the button stays off until there is one, and she sees it in the preview.
    - **Answer:** her question, the line it's about with its working, your answer, the preview, then **Send answer**.
    - **The button only works once the preview matches exactly what's typed,** so you confirm what you saw.
    - **After each decision:** "Done. Approved Robin's $50.00 deposit. Recorded: Dad, Oct 3 at 10:39 pm."
  - **Wording:** parent wording is in `approvalsText.ts`. The girls' notices didn't change; MESSAGES §1 now explains that Dad's note, reason or answer appears exactly as typed, and that he sees the preview first.
  - **Also fixed, found by the tests:** when Dad finishes the code step on one device, Supabase ends his other half-finished sign-ins. The code screen used to say "That code didn't work" forever on the other device. It now says the sign-in has ended and to tap **Cancel and sign out**, then sign in again.
- **Demo additions:** a $10 withdrawal from Robin past its 24 hours (ready to approve), a $5 withdrawal asked for at the moment the demo finishes (a live countdown), and an open question from Robin about her September interest line. Sky's $15 withdrawal is the test-account request. Every earlier demo decision now shows in "Recent decisions" as Dad's.
- **Tests (all run locally on 2026-10-03):**
  - `npm run test:db` (pgTAP): **824 of 824**, after `supabase db reset`. That's 769 before, plus 54 new in **`parent_approvals_test.sql`**, plus 1 in `rls_test.sql` (a kid can't see the log). `schema_test.sql` and `rls_test.sql` know the new table.
    - **Unchanged behaviour:**
      - the md5 fingerprints of the six committed bodies and `move_preview`'s, taken before the migration ran;
      - each wrapper's arguments, defaults, result and security settings match the original;
      - each wrapper calls the original exactly once and writes nothing itself;
      - the grants are as before;
      - refusals give the committed messages word for word;
      - all 769 earlier tests (which call these functions by name) still pass.
    - **The log:**
      - one row per action, with who, when (the app clock), the kid, the target and the summary;
      - refusals log nothing;
      - update, delete and truncate are refused for everyone;
      - a kid and a parent without the code see nothing, and a kid can't write to it.
    - **`parent_inbox`:** known answers at 3:30 pm for a 10:00 am withdrawal: unlocks in 66,600 seconds (18 h 30 min), expires after 7 days, the cap and balances, savings after ($60.00 or $105.00), the open question with its line, recent decisions newest first. Who may call it.
    - **`parent_decision_preview`:** leaves nothing behind (no decision, notice, ledger line, log row or released hold); its notice and log line are word for word what the real action then writes; problems come back as the real messages; a kid is refused.
    - **Previews never reach outside the database:**
      - A stand-in for future outside-world code (a trigger that refuses to run unless `in_preview()` is true) proves both previews run their dry runs with the flag on and the real actions with it off.
      - The flag is off again afterwards.
      - A guard fails if any function that makes an HTTP call skips `in_preview()`, or if any table has a database webhook.
  - `npm test` (Vitest): **167 of 167** (5 new in `approvalsText.test.ts`: the countdown and its rounding, card facts, the unlock and expiry lines, and the confirmation wording).
  - `npm run test:e2e` (Playwright): **52 of 52**.
    - **New `approvals.spec.ts`**, in its own Playwright project that runs after the kid tests, because it changes Robin's requests. Each test is checked against the database:
      - **the screen matches the database:** what's waiting, the counts, the tab's "N waiting", and the 24-hour lock with the database's own time;
      - **approving a withdrawal:** going **Back** changes nothing; the summary shows her savings before and after; the note shows in the preview; then the ledger line, the request, her notice (word for word the preview) and the log row (Dad, the request);
      - **declining:** **Yes, decline** stays off until there's a reason; then the request, no ledger line, her notice and the logged reason;
      - **answering:** her line and its working are shown; then the question, her notice and the log row.
    - **`layout.spec.ts`:** the Approvals screen, an approval with its preview open, and an answer being written, at all six sizes with normal and 130% text: no problems.
    - **`parent.spec.ts`:** a new test for a sign-in ended on another device. Its tests now run one at a time.
  - `npm run timemachine`: **PASS, 14 of 14** (the parent functions it calls now go through the logged wrappers).
  - `npm run lint` is clean and `npm run build` succeeds.
- **ACCEPTANCE.md boxes now testable locally** (they're ticked live in the solo beta): "A deposit request holds the money, Dad approves it, and it lands in savings"; "A declined request shows her Dad's reason"; "A withdrawal waits 24 hours before Dad can approve it"; and Dad's side of "'Something looks wrong?' sends Dad a question, and his reply shows in her history".
- **Known issues and notes:**
  - **Previews skip ID numbers** on requests, notices and log rows, as Buy / Sell's previews already did. Nothing else is left behind.
  - **On one computer,** the kid and parent sign-ins share a browser, so use a normal window for a kid and an Incognito window for the parent (as in stage 6).
  - **The end-to-end tests reload the demo** (new PINs and a new parent password). Run `npm run demo` for a fresh set.
  - The Dashboard is still the stage 6 placeholder, plus a link to Approvals. It's built in Part B.
- **Dad to do by hand:** nothing. To try it:
  1. Run `npm run demo`, then `npm run dev`.
  2. Open an **Incognito** window in Chrome (**Ctrl+Shift+N**) and go to **http://127.0.0.1:5173/Big-Bucks/parent/login**.
  3. Press **F12**, then **Ctrl+Shift+M**, and pick a phone size.
  4. Sign in with `parent@demo.example`, the password the demo printed, and the code from `npm run demo:code`.
  5. Tap **Approvals**.
- **Follow-up the same night (Dad's request, not committed): nothing can skip the log.** The six renamed originals (`approve_request_unlogged`, `decline_request_unlogged`, `answer_question_unlogged`, `acknowledge_alert_unlogged`, `add_rate_unlogged`, `set_setting_unlogged`), plus `move_preview_unflagged` and the log writer `log_parent_action`, can only run inside their logging wrappers. No code changed: the migration already revoked every grant. These tests now prove it:
  - **Every role:** no role but the owner (`postgres`) may execute any of them. That covers `anon`, `authenticated` (kids and parents), `service_role`, `authenticator` and every Supabase role. Before, the test checked only three roles' privileges.
  - **Real calls, in the database** (`parent_approvals_test.sql`, section 7): each of the eight is actually called as a parent **with** the authenticator code, as a kid, as a signed-out visitor and as the server role. All 32 calls are refused with "permission denied for function …". The waiting deposit, the open question, the open alert, the ledger, notices, log, rates and settings are all unchanged.
  - **No other path:** a guard fails if any function anywhere in the database (outside the test schema) calls an original, except its own wrapper (and `log_parent_action` only from the six wrappers).
  - **Real calls, through the app** (`approvals.spec.ts`, first test): Dad signed in with the code, Robin signed in with her PIN, and a signed-out visitor each call the six originals through the Supabase API (`/rest/v1/rpc/…`). All 18 calls get 401 or 403 "permission denied for function …". Robin's withdrawal still waits, her question is still open, and nothing else changed.
  - **Mutation check:** I granted kids and parents EXECUTE on `approve_request_unlogged`, and added a function that called `decline_request_unlogged` directly, in the live local database. Five tests failed, as they should: the privilege checks, the "no other path" guard, and the real calls (the parent's direct approval went through). Then I rebuilt the database from empty.
  - **Results (2026-10-03):**
    - `npm run test:db`: **832 of 832**, after `supabase db reset` (8 new).
    - `npm test`: **167 of 167**.
    - `npm run test:e2e`: **53 of 53** (1 new).
    - `npm run timemachine`: **PASS, 14 of 14**.
    - `npm run lint` is clean and `npm run build` succeeds.
  - **`dev-5180`** stays in `.claude/launch.json` (Dad's choice): a second dev server on port 5180 for when 5173 is taken.
- **Part A committed** (`26949da`, 2026-10-04) after Dad's review. CI passed (test and timemachine).
- **The Part B plan Dad approved (2026-10-04):** four sub-parts, each followed by a stop for Dad's review.
  - **B1:** request expiry becomes a parent setting, plus the dashboard (described below).
  - **B2:** Settings: the rates screen with specials, preview and history; the cap, inflation, yields, expiry and feature switches; editing market-move notes and glossary wording; the Download backup button, placed but off until stage 5.
  - **B3:** Fix a mistake.
  - **B4:** onboarding, the account agreement and "What's new".
- **Dad's two additions:**
  1. **Request expiry is a parent setting:** default 7 days, allowed 3–30, changed from Settings with the usual preview, confirmation and log row. Each request's expiry is fixed when she asks; a changed setting applies only to new requests. Update SPEC, the glossary and any kid wording that says "7 days".
  2. **Dashboard warning** when any real kid's request expires within 48 hours, with dates worked out by the database. Test accounts' warnings are folded away like their alerts.
- **Dad's answers to the plan's questions:**
  1. Stop for review after each of B1, B2, B3 and B4.
  2. **Yes, tell the girls when request expiry changes,** with a short notice (for example "Dad now has up to 10 days to answer your requests"), sent when the change takes effect. The account agreement (B4) must use the current setting, not a fixed "7 days".
  3. **Corrections only in dollars,** into or out of savings.
  4. **Warning wording:** "expires tomorrow at 4:00 pm (in 29 hours)".
- **Design notes from the plan:**
  - Each request gets `expires_at` when she asks. The nightly expiry job, approving, the Approvals screen and the dashboard all use it.
  - Two of Part A's originals change on purpose: `approve_request_unlogged` (the expiry check) and `set_setting_unlogged` (the new key and its notice). A test proves nothing else in them changed.
  - Corrections use a new `corrects_id` link, not `reverses_id`, which reconcile treats as "never happened".
- **B1, request expiry and the dashboard: built, waiting for Dad's review (2026-10-04).** Not committed yet.
- **Migration `20261012000000_request_expiry_dashboard.sql`** (new):
  - **The setting `request_expiry_days`:** starts at 7 days; whole days from 3 to 30.
    - Each deposit and withdrawal gets `requests.expires_at` when she asks: the setting in force that Alberta day × 24 hours.
    - A trigger sets it, replacing anything an insert says, and another refuses any later change, for every role.
    - Requests made before this migration got exactly 7 days.
    - Moves have no expiry; a check constraint enforces both rules.
  - **Two Part A originals changed on purpose:**
    - `approve_request_unlogged`: approving uses the request's own expiry. The message now says when: "This request ran out of time on Oct 16 at 10:00 am (after 10 days), so it has expired."
    - `set_setting_unlogged`: accepts the new key, and sends the girls' notice when a change starts today.
    - **Proof that nothing else changed:** a test swaps the new lines back for the committed ones and gets the committed md5 fingerprint. Part A's fingerprint test now lists the two new fingerprints, with a comment saying why.
    - The `set_setting` wrapper's log line adds "Request expiry set to 10 days from Oct 6."
  - **The girls' notice `rule_change`:** "Dad now has up to {N} days to answer your requests", with a body saying requests already made keep their time.
    - Sent when the change takes effect: right away when it starts today, otherwise by the expiry job on that day (catch-up included).
    - Never sent when the number doesn't change, and never the same news twice in a row to a kid.
  - **`expire_requests`:** expires each request at its own `expires_at` (`decided_at` = that time). Her notice says how long it waited ("waited 10 days…").
  - **The nightly check:** `reconcile_account` is wrapped like Part A's functions (renamed to `reconcile_account_core`, body unchanged). The wrapper adds the `expiry` problem once the expiry job has done the date:
    - a request still waiting after its expiry;
    - one approved after it;
    - an expired one with the wrong time.
  - **`parent_inbox`** uses each request's own expiry.
  - **`parent_dashboard()`**, every figure and date from the database:
    - each kid's figures;
    - the liability (real kids only), with test accounts listed apart;
    - what's waiting;
    - **the 48-hour warning**, real kids and test accounts apart;
    - automatic moves in the last 14 days;
    - GICs waiting for her choice or maturing within 30 days;
    - open alerts, with quiet ones apart;
    - rate, cap and rule notices in the last 30 days, with when each kid read them;
    - the holiday-table warning, 60 days before a market's confirmed dates run out (unconfirmed years count as missing). The TSX's starts on Nov 1, 2026.
    - **The warning's wording (Dad's choice):** "Robin's $25.00 deposit expires tomorrow at 6:00 pm (in 28 hours)."; "…ran out of time today at 10:00 am. Tonight's run cancels it."; "(in 30 minutes)", "(in 1 hour)". Hours round down. `fmt_relative` says today, tomorrow, yesterday or the weekday.
  - **`parent_settings()` and `parent_change_preview()`:**
    - The Settings screen's figures: the rule in force, any scheduled change, and the history with who and when (from the log).
    - The rolled-back dry run (with `in_preview()` on, per CLAUDE.md) shows the log line and exactly what the girls will be told, and when. For a change that starts later, it dry-runs that day's notice too. B2 extends it to rates.
  - **Glossary:** "Request expiry", worded without a number of days, because Dad can change it.
- **Screens:**
  - **Dashboard** (`src/parent/dashboard/`), on phones in this order:
    1. **Needs you:** what's waiting, with **Open Approvals**; "⏳ Running out of time", each warning linking to Approvals; test accounts' warnings folded under "Test accounts (n)"; the holiday warning.
    2. **Alerts**, each with **Acknowledge**: a confirmation, then a log row ("Done. Alert acknowledged. Recorded: Dad, …"). Test accounts' alerts are folded.
    3. **The girls:** each total worth with savings, GICs, funds and money put in; **What you owe them**; test accounts listed apart, "not included".
    4. **GICs coming due.**
    5. **Automatic moves (last 14 days).**
    6. **Have they read it?** Each notice, and when each kid opened it.
    - Two columns from 960 px.
  - **Settings** (`src/parent/settings/`), the B1 part: **Time to answer a request**.
    - Shows the current number, any scheduled change and the history.
    - **Change** opens a confirmation:
      1. days (checked as typed: whole days 3–30);
      2. **Starts on** (defaults to today, from the database);
      3. an optional note for your records;
      4. "This will be recorded: Request expiry set to 12 days from Oct 4.";
      5. the girls' notice, and when they get it ("right away" or "On Oct 7");
      6. then **Yes, change to 12 days** or **Back**.
    - After saving: "Done. … Recorded: Dad, Oct 4 at 1:07 pm."
  - The stage 6 placeholders are gone.
  - **Her history line** for an expired request now reads "Nobody answered in time, so it was cancelled. You can ask again any time."
- **Docs:**
  - **MESSAGES.md §1:** the expired notices say "waited {days} days"; a new "Time to answer a request" section with the `rule_change` notice and when it's sent.
  - **MESSAGES.md §7:** the expired history line.
  - **GLOSSARY.md:** "Request expiry".
  - **SPEC:** "Stale requests"; Build decisions (the rule, the notice, the 48-hour warning, and "the account agreement quotes the setting in force"); the admin settings list; the settings keys; the data model (`expires_at`, `rule_change`, `parent_actions`).
  - The other "7 days" in SPEC are different rules (GIC choice, rate notice, wish-list goal) and are unchanged.
- **Demo:** Robin's $25 and Sky's $8 deposits, asked 6 days before, so the dashboard shows a warning and a folded test-account one.
- **Time machine:** the scenario now lengthens expiry to 10 days from Jan 10, 2028 (saved Jan 5).
  - Sky's Jan 8 deposit still expires after 7 days (Jan 15).
  - Her Jan 12 $15 withdrawal is still waiting on day 9, and expires after 10 days (Jan 22), releasing the hold.
  - The independent model has its own expiry rule (set when she asks, from the rule in force that day) and its own known-answer tests.
- **Tests (all run locally on 2026-10-04):**
  - `npm run test:db` (pgTAP): **911 of 911**, after `supabase db reset`. New:
    - **`request_expiry_test.sql` (60):**
      - the default;
      - expiry fixed when she asks, and unchangeable by anyone;
      - 3 and 30 allowed; 2, 31, 7.5, "ten" and "010" refused;
      - the log line;
      - the notice on the day a change starts, only once, and not for the same number, including on a catch-up night;
      - 7-day and 10-day requests side by side;
      - approve at 9:59 am, refused at 10:00 am with the new message;
      - the expired notices saying 7 and 10 days;
      - the Approvals screen's expiry;
      - the two "only these lines changed" proofs;
      - the nightly check's new rule (caught, not before expiry, not before the job runs, cleared once expired);
      - the Settings read, the preview (with nothing left behind, and in-preview on) and who may call.
    - **`parent_dashboard_test.sql` (19):**
      - totals and liability against `account_balances`;
      - waiting counts;
      - the warning's known answers (ran out, 30 minutes, 28 hours, exactly 48 hours in, 48 hours and 1 minute out, 1 hour) and test accounts apart;
      - moves (14 days), GICs (waiting, 22 days, too far), alerts and quiet alerts, notices read;
      - the holiday warning on Oct 31 (none) and Nov 1 (TSX);
      - who may call.
    - **Updated:** the glossary count (55), the notification types (`rule_change`) and Part A's two fingerprints.
  - `npm test` (Vitest): **174 of 174**. New: the dashboard wording (moves, GICs, counts, read status) and the Settings wording (days typed 3–30, when they're told), plus 2 model tests for the expiry rule.
  - `npm run test:e2e` (Playwright): **57 of 57**.
    - **New `dashboard.spec.ts`** (reads only, so it runs early, in the layout group), each check against the database:
      - the girls' totals, what you owe, and what's waiting;
      - Robin's warning in the database's words, Sky's folded until opened, and the link to Approvals;
      - GICs waiting, and each notice's read status.
    - **New in `approvals.spec.ts`:** changing expiry. A later-dated preview ("On Oct 7…") then **Back** changes nothing; 31 is refused; then 10 days from today, with the log line, the status message, the setting and Robin's notice word for word as previewed.
    - **`layout.spec.ts`:** the dashboard (folded lists opened) and Settings (a change being previewed) at all six sizes, normal and 130% text.
    - **`parent.spec.ts`** checks the new dashboard.
    - **Test helper:** parent sign-ins now take turns through a lock shared by all test workers. With up to nine at once, one finishing the code step was ending another's half-finished sign-in (Supabase's rule, found in Part A).
  - `npm run timemachine`: **PASS, 14 of 14**, on the finished B1 code. 78 of 78 actions agreed with the model (3 new), and 12 of 12 planned outcomes, including the three new expiry checks.
  - `npm run lint` is clean and `npm run build` succeeds.
- **ACCEPTANCE.md boxes:** none can be ticked yet (they're live). Newly testable locally: an unanswered request expires at its own time with a notice, and the dashboard's liability total leaves out test accounts.
- **Known issues and notes:**
  - The browser pane's screenshots cropped at 2× pixel scaling during my own check (the page measured exactly 412 px, with no sideways scroll), so I reviewed the Playwright full-page shots instead.
  - Requests still running out of time but not yet cancelled show on the dashboard until the nightly run, because nothing runs nightly locally. Run `npm run jobs:local` to process them.
- **Dad to do by hand:** nothing. To try it:
  1. Run `npm run demo`, then `npm run dev`.
  2. In an Incognito window go to **http://127.0.0.1:5173/Big-Bucks/parent/login** and sign in (password from the demo, code from `npm run demo:code`).
  3. Look at **Dashboard**, then try **Settings → Change**.
- **B1 committed** (`a90475e`, 2026-10-04) after Dad's review. CI passed (test and timemachine).
- **"View as <kid>", its own step before B2: plan approved by Dad (2026-10-04).**
  - **Dad's decisions:**
    - Views aren't logged.
    - No local time machine run for this step, because no money logic changes; CI runs it.
    - **New rule in CLAUDE.md ("How to work"):** run the time machine locally only when a step changes money logic. Otherwise rely on CI. When it is needed, run it in the background while Dad reviews, and report the result before committing.
    - **For B4:** the account agreement gets a line that Mom and Dad can see her account, for example "Mom and Dad can look at your Big Bucks screens any time, just like they can see your wish list." It will be drafted into MESSAGES.md with the rest of the agreement.
  - **Built, waiting for Dad's review.** Not committed yet.
- **Migration `20261013000000_parent_view.sql`** (new; reads only): **`parent_view(account, read, args)`**.
  - **Who:** a parent with the authenticator code; kids (even for themselves), a parent without the code, signed-out visitors and the server role are refused.
  - **What:** it allows only a fixed list of 20 reads and refuses anything else ("There's no "trade_options" to view."). Each read is answered by the same read function or view her own app uses, for that one account:
    - her name;
    - today;
    - her balances, Home GICs, unread notices and unread count;
    - "Updating…" and the Wish List switch;
    - current rates;
    - funds, history, notices and questions;
    - all the graph reads.
  - Her own read functions didn't change.
  - It's `stable`, and has no insert, update or delete (a test checks).
- **Screens:**
  - **`src/kid/kidView.ts`:** whose screens these are, and how they read. In her own app, the screens read exactly as before. In "View as", **every read goes through `parent_view`**, including the reads her app makes straight from tables and views (balances, GICs, notices), which a parent could otherwise see for every kid.
  - **Marking notices read** goes through one helper that does nothing when Dad is viewing.
  - **Her shell** (`KidShell`) now serves both:
    - her name and the links come from the view;
    - in "View as", a banner sits on top: "Viewing Robin's screens — read-only" with **Exit**;
    - only Home and Graphs are tabs (Buy / Sell and the Wish List are hers), and there's no Sign out;
    - any other address (like Buy / Sell's) goes to her Home.
  - **Switched off in "View as", and pointing at the banner for screen readers:** "Choose what's next" and "Choose" (a waiting GIC), "Got it", and "Something looks wrong?". "Show more" and opening a line's "How was this calculated?" still work, because they only read.
  - **Dashboard:** a **View as Robin** button on each girl's card (and on each test account).
  - **Routes:** `/parent/view/<her account>`, plus `/history`, `/graphs` and `/notices`, behind the parent guard (authenticator code).
- **Not through `parent_view`:** the funds list (names and colours) and the glossary. They're the same reference data for everyone, not hers, and a parent may read them anyway.
- **Tests (all run locally on 2026-10-04):**
  - `npm run test:db` (pgTAP): **930 of 930**, after `supabase db reset`. New **`parent_view_test.sql`** (19):
    - **Each of the 20 reads compared** with what kid A herself gets through her own app's reads, run as her with her own permissions. Kid B (a test account) has her own data, so a wrong account would show.
      - All 20 match, and none is empty.
      - Her unread notices and balances are hers, not her sister's, which matters because a parent could see both.
    - **Viewing changes nothing:** after every read, no request, ledger line, notice, question, GIC or log row has changed, and nothing is marked read.
    - **Who may call:** refused for a kid (herself or her sister), a parent without the code, signed-out visitors and the server role. Unknown reads and unknown accounts are refused.
    - **Every kid action refuses a parent with the code:** deposit, withdrawal, GIC buy, GIC break, the maturity choice, a trade and a question ("Only a kid's account can do this."); marking notices read ("Only a kid can mark her notices as read."); even Buy / Sell's preview. None changed anything.
    - **Her own app is unchanged:** a kid still can't read her sister.
  - `npm test` (Vitest): **174 of 174**.
  - `npm run test:e2e` (Playwright): **61 of 61**.
    - **New `viewas.spec.ts`** (reads only, so it runs early, in the layout group). Each check is against what Robin herself gets, run as her in the database:
      - **from the dashboard:** the banner, "Hi, Robin!", her total worth, only Home and Graphs as tabs, "Choose what's next", "Got it" and "Something looks wrong?" switched off, no Sign out, Buy / Sell's address goes to her Home, and **Exit** goes back to the dashboard; nothing changed;
      - **her history** (as many lines as she has, up to the first 30), **her questions** and **her notices**, with the same "New" tags; after leaving, the bell still counts them, and **nothing was marked read**;
      - **her Graphs:** the mix's percents match hers; the Nasdaq-100 note shows;
      - **through the app's API with Dad's own signed-in session (with the code):** all 9 of her actions are refused with the database's messages; **with Robin's own session, `parent_view` is refused**; nothing changed.
    - **`layout.spec.ts`:** View-as Home, history with a line open, notices, and three graphs, at all six sizes with normal and 130% text: no problems.
  - `npm run timemachine`: **not run locally** (Dad's rule: no money logic changed). CI runs it on push.
  - `npm run lint` is clean and `npm run build` succeeds.
- **ACCEPTANCE.md boxes:** none (this is a new parent tool, not in the checklist).
- **Dad to do by hand:** nothing. To try it:
  1. Run `npm run demo`, then `npm run dev`.
  2. Sign in as the parent in an Incognito window.
  3. On the **Dashboard**, tap **View as Robin**.
- **"View as" committed** (`32f9ef6`, 2026-10-04) after Dad's review.
- **B2, Settings: built, waiting for Dad's review (2026-10-04).** Not committed yet.
- **Migration `20261014000000_settings_screen.sql`** (new). No money logic changes: rates and settings are still saved by the committed `add_rate` and `set_setting`, unchanged.
  - **Two new parent actions, each logged** in `parent_actions` in the same transaction:
    - `edit_note(note, wording)`: reword a market-move note already written (at most 300 letters).
    - `edit_glossary(term, wording)`: reword a **?** explanation (at most 400 letters). Terms are fixed, because the app asks for them by name.
    - Notes and the glossary are wording, not money history, so they're edited in place. The log keeps the wording **before and after**.
    - Refused: the same wording, no words, too long, an unknown note or term, a kid, or a parent without the code.
  - **`parent_change_preview` now covers rates and the two edits.** It still runs the real action with `in_preview()` on and always rolls it back.
    - Each of the girls' notices now says **when** she gets it: right away, on the day a change goes live, or the day after a special ends. For a special that's three notices.
    - It also returns plain "facts" for the screen (before → after, from when, and for a special, the rate it goes back to).
    - `notices_on` is gone (each notice has its own date). B1's test was updated to match.
  - **`parent_settings` returns everything the screen shows:**
    - every rate in force today, any special (its last day and the regular rate underneath), scheduled changes, and the full rate history with notes, who and when;
    - the cap, inflation, the three dividend yields and the feature switches (wishlist, personalisation, badges, plus any other switch already set), each with its scheduled changes and history;
    - the standard up-day and down-day notes, the latest 30 notes written, the glossary;
    - the latest 10 Settings changes, with who and when.
    - The defaults come from the database: a new rate starts 7 days out, and a special runs a week.
- **The screen (`src/parent/settings/`):**
  - **Jump links** at the top: Rates · Cap and limits · Inflation and dividends · Feature switches · Wording · Backup. Pairs of cards sit side by side from 960 px.
  - **Rates:** one list (savings, then the six GIC terms), each with **Change**. Change opens, under that rate:
    1. the new rate (typed as a percent; kept as exact text, never a decimal number);
    2. **Limited-time special**, with first and last day;
    3. **Starts on** (7 days out by default);
    4. a note the girls see;
    5. the preview: "3-month GIC: 3.0% → 2.75% from Oct 11.", "GICs already bought keep their locked-in rate.", the log line, and **each notice the girls will get and on which day**;
    6. **Yes, save 2.75% from Oct 11** or **Back**.
    - A special in force shows "⭐ Special until Oct 11, then 5.0%". Below the list: **History of rate changes**.
  - **Deposit cap** (typed in dollars), **Time to answer a request** (B1, unchanged), **Inflation rate**, **Dividend yields**, **Feature switches** (Off / Test accounts only / Everyone): each the same way, with a start date, preview, confirmation and history.
  - **Market-move notes:** the standard up-day and down-day wording (dated settings, for new notes), and the notes already written, each with **Edit**.
  - **The ? explanations:** "Show all 55 explanations", a **Find a word** box, and **Edit** on each.
  - **Backup:** the **Download backup** button, switched off, saying it arrives in stage 5.
  - **Recent changes** at the bottom.
  - As before: the button only works once the preview matches exactly what's typed, and after saving it says "Done. … Recorded: Dad, Oct 4 at 3:12 pm."
- **Docs:**
  - **SPEC:** the Download backup button sits on Settings (the B2 plan); Build decisions now describe the Settings preview, and editing notes and explanations in place with a log; the data model says `parent_actions` includes rewording.
  - **MESSAGES §5 and §6** and **GLOSSARY.md:** Dad can reword these in the app. Edits made in the app stay in that database and aren't copied back to these files.
  - No new kid wording: the rate, special and cap notices are the stage 2 ones.
- **Tests (all run locally on 2026-10-04):**
  - `npm run test:db` (pgTAP): **993 of 993**, after `supabase db reset`. New **`settings_screen_test.sql`** (63):
    - the rates as shown, and the 7-day and one-week defaults;
    - **rate previews, exact JSON:**
      - savings 2.0% → 1.5%: the notice now and the "now live" one on Oct 12;
      - a one-week special: three notices with their dates;
      - a change from today: one notice only;
    - previews leave nothing behind (rates, settings, notices, log, notes, glossary);
    - the real messages for a past date, a special ending before it starts, too many decimals, an unknown term, not savings or a GIC, not a number, and 100% or more;
    - **saved for real:** her notice right away and the one on Oct 12 are **word for word what the preview showed**, and so is the log line;
    - Settings shows the scheduled change and the history (note, who, when);
    - **a special ending on time:** in force on its last day, gone the day after, and both kids told it has ended;
    - cap, inflation, yield and switch previews (the cap's notice to both kids, no notice for inflation, "Off → Test accounts only"); the cap's card with its scheduled change and history;
    - rewording a note and an explanation: the preview, the log's before and after, she reads the new wording, and every refusal;
    - who may call: a kid, a parent without the code; only the four Settings functions are callable at all, and the helpers are internal;
    - all three dry runs run with `in_preview()` on; the real action with it off.
    - **Updated:** B1's preview test (the new shape), and Part A's "nothing skips the log" guard now allows the two new actions to log themselves.
  - `npm test` (Vitest): **179 of 179** (5 new: typed percents and wording, and the rate and setting wording).
  - `npm run test:e2e` (Playwright): **66 of 66**.
    - **New `settings.spec.ts`**, in its own project that runs last, because it changes rates and the cap:
      - **a rate change:** a typo is refused, **Back** changes nothing, then save; the rate, the log, the status message, and **Sky's notice word for word as previewed, also seen in her own app**;
      - **a one-week special:** three notices, the day-after notice word for word, "Special until …, then 5.0%", and the database's rate on its last day and the day after;
      - **the cap:** both girls' notices word for word;
      - a feature switch, rewording a note (with **Back** first) and an explanation, each checked in the database;
      - Download backup is switched off.
    - **`layout.spec.ts`:** Settings with request expiry being changed, then with a one-week special previewed and every history and the glossary opened, at all six sizes, normal and 130% text: no problems.
  - `npm run timemachine`: **not run locally** (Dad's rule: no money logic changed). CI runs it on push.
  - `npm run lint` is clean and `npm run build` succeeds.
- **ACCEPTANCE.md boxes:** none can be ticked yet (they're live). Newly testable locally: Dad's rate change, special, cap change and their notices, all from the app.
- **Known issues and notes:**
  - **Rates change one at a time.** An inverted-curve month means changing several terms, and each sends the girls its own notice.
  - **Rewording in the app doesn't reach the repo.** A note or explanation reworded on the live app changes only that database. GLOSSARY.md and the migrations keep the original wording.
- **Questions for Dad:**
  1. ~~Should a dividend yield change send the girls a notice?~~ **Answered: yes** (built after the review, below).
  2. ~~Feature names OK?~~ **Answered: yes.**
- **Dad to do by hand:** nothing. To try it:
  1. Run `npm run demo` (already done; the demo is loaded), then `npm run dev`.
  2. In an Incognito window go to **http://127.0.0.1:5173/Big-Bucks/parent/login** and sign in (password from the demo, code from `npm run demo:code`).
  3. Tap **Settings**. Try **Change** on a rate, tick **Limited-time special**, and watch the notices appear. **Back** changes nothing.
- **Dad's B2 review (2026-10-04): a gap and three changes.** Dad set savings from 1.75% to 1.0% starting the next day and it was accepted, which broke the 7-day notice promise. Dad's decisions:
  1. The database refuses a rate or dividend yield cut that starts less than 7 days out. Raises can start right away. The preview and the refusal explain the rule. Known-answer tests first, and a time machine run.
  2. A dividend yield change sends the girls a notice, with the same advance notice as a rate change.
  3. **Cancel** for a planned rate or setting change: an appended cancellation (no edits), logged, with one notice to the girls if they'd been told, and none if they hadn't.
  4. The feature switch names are fine.
  - **Asked and answered:** cancelling a promised raise less than 7 days before it starts counts as a cut, so it's refused. A cut is measured day by day: each of the next 7 days, before and after.
- **Fixes: built, waiting for Dad's review (2026-10-04).** Not committed yet. All in the still-uncommitted migration `20261014000000_settings_screen.sql`.
  - **7 days' notice for a cut:**
    - For each day from today to today + 6, the rate the girls expect before the change is compared with the rate after it. If any day would be lower, the change is refused and nothing is saved.
    - It covers a new rate, a special below the regular rate, a newer special replacing an announced one, stacked changes, a dividend yield, and cancelling a raise.
    - It lives in the logged `add_rate` and `set_setting` wrappers. The committed originals are unchanged; their fingerprint tests still pass.
    - The message: "This would lower the savings rate on Oct 6, sooner than 7 days from today. A cut needs 7 days' notice so the girls have time to react: start it on Oct 12 or later. A raise can start right away."
    - The rate and yield editors show the rule up front: "A lower rate needs 7 days' notice so the girls can react: it can start on Oct 12 at the earliest. A higher rate can start today."
  - **Dividend yield notices:** when Dad saves a change (only if the number changes), and a "now live" notice on the day it starts if that's later (from the nightly run). Wording in MESSAGES §1, "Dividend rates".
  - **Cancel:**
    - A new append-only table `cancellations` points at the rate or setting row. Nothing is edited or deleted.
    - Every reader skips cancelled rows: `rate_on`, `setting_on`, `feature_enabled`, `current_rates` (her "next rate"), the nightly rate and yield notices, and the expiry rule's notice.
    - Kids who were told get one notice ("The savings rate change on Oct 13 is cancelled", saying what applies instead). That's rates, specials, the deposit limit and dividend yields. Kids who weren't told get nothing: inflation, feature switches, standard notes, and request expiry before its day.
    - Refused: a change that's already started, one already cancelled, and `launched_at`.
    - Logged as "Cancelled: Savings rate set to 1.0% from Oct 13."
    - On screen: every planned change has **Cancel change**, which shows a confirmation with an optional note, the log line and the girls' notice. The history keeps cancelled changes, marked "(cancelled)".
  - **Time machine:** the independent model now has the 7-day rule, dated dividend yields and cancellation, with 3 new known-answer tests. The scenario has 11 new steps:
    - a short-notice savings cut and a short-notice yield cut, both refused;
    - a savings cut announced, then cancelled (interest stays at 1.5%);
    - a 9-month GIC raise whose cancellation 3 days out is refused;
    - a TSX yield raise from today (January's dividend pays 3.5%);
    - a Dow yield cut, cancelled (April's dividend still pays 1.8%);
    - a cap cut to $500, cancelled (January's deposits still fit).
  - **PROGRESS, Stage 4:** Dad's rule about the pre-launch audit is recorded at the top of the stage log.
  - **Docs:** SPEC (admin settings, rate notice, Build decisions, data model), MESSAGES §1 (dividend rates; a planned change is cancelled).
- **Tests (all run locally on 2026-10-04):**
  - `npm run test:db` (pgTAP): **1062 of 1062**, from empty.
    - New **`notice_and_cancel_test.sql`** (68): Dad's case and every edge above, with exact wording; yield notices on save and on the day; cancellation for rates, specials, the cap and a yield (told), and for inflation, request expiry and a switch (not told); readers skipping cancelled rows; refusals; who may call; append-only.
    - **Updated:**
      - `engine_interest_gic_test.sql`: its same-day "rates fell" cut is now inserted directly, standing for a cut announced a week earlier, because Dad's path refuses it.
      - `clock_test.sql`: truncating `settings` is still refused, but now first by the `cancellations` link, so it checks for any refusal plus that every row is still there.
      - `schema_test.sql`: the new table.
      - Part A's "nothing skips the log" guard: allows `cancel_change`.
      - `settings_screen_test.sql`: scheduled changes now carry ids, and history rows carry "cancelled".
  - `npm test` (Vitest): **182 of 182** (3 new model known answers).
  - `npm run timemachine`: **PASS, 14 of 14**. 89 of 89 actions agreed with the model (11 new), and 23 of 23 planned outcomes. `docs/TIMEMACHINE-REPORT.md` is regenerated.
  - `npm run test:e2e` (Playwright): **67 of 67**. New in `settings.spec.ts`: Dad's case refused on screen with the rule shown, then saved with 7 days' notice, then cancelled (Sky's notice word for word as previewed; the rate row kept, the cancellation added); a TSX yield raise and Robin's notice word for word. `layout.spec.ts` adds the Cancel confirmation at all six sizes, normal and 130% text.
  - `npm run lint` is clean and `npm run build` succeeds.
- **Known issues and notes:**
  - The rule protects what the girls expect, so **a special can't be ended early** once it's inside the week, and an announced cut can't be pulled earlier.
  - Request expiry has no notice rule (not asked). Lowering the cap still takes nothing away.
- **Dad's second review (2026-10-04): fixes look good, plus one more.** A lower deposit cap gets the same 7-day rule (the girls are told, and a cut shrinks their room to deposit). Raises start right away. Known-answer tests first, a time machine run, then commit, push and confirm CI.
  - **Built:**
    - The `set_setting` wrapper and `cancel_change` check the cap day by day, like rates and yields. So a lower cap needs 7 days, and cancelling a promised cap raise inside the week is refused.
    - Refusal: "This would lower the deposit limit on Oct 6, sooner than 7 days from today. A cut needs 7 days' notice so the girls have time to react: start it on Oct 12 or later. A raise can start right away."
    - The cap editor shows the rule up front.
    - The model has the same rule.
  - **Tests:**
    - **11 new known answers** in `notice_and_cancel_test.sql`, written first and failing before the fix: tomorrow, today and 6 days out refused (the preview too), nothing left behind, exactly 7 days allowed with the girls told a week ahead, a raise today, and cancelling a promised raise refused.
    - **1 new model known answer.**
    - **Updated:**
      - `engine_requests_test.sql`: its same-day "lowering the cap never takes money away" test now inserts the cap directly (an announced cut), like the GIC test.
      - `settings_screen_test.sql`: its cap preview is now 7 days out.
      - **Time machine scenario:** the May cap cut (to $800 from May 1) is now announced on Apr 24, and a new step refuses a $700 cap with 2 days' notice.
  - **Results (all run locally on 2026-10-04):**
    - `npm run test:db`: **1073 of 1073**, from empty.
    - `npm test`: **183 of 183**.
    - `npm run timemachine`: **PASS, 14 of 14**. 90 of 90 actions agreed with the model, and 24 of 24 planned outcomes.
    - `npm run test:e2e`: **67 of 67**.
    - Lint is clean and the build succeeds.
- **B2 committed** after Dad's review (see git log).
- **B3, Fix a mistake: built, waiting for Dad's review (2026-10-04).** Not committed yet.
  - **Dad's rules** (the plan's addition 3, plus his three for B3):
    - savings only, in dollars, either direction;
    - a new linked entry, never an edit;
    - a note she can read is required;
    - rounds in her favour;
    - never more than her free savings;
    - an extra check for every reduction;
    - **typo guard:** an addition over the deposit cap or $100 (whichever is lower) gets the same extra check, with the amount in large type;
    - **View as stays read-only:** a line there has a "Fix a mistake" link to Dad's own screen for that line; the fix is never made inside View as;
    - the preview uses the preview flag.
- **Migration `20261015000000_fix_a_mistake.sql`** (new):
  - **Links on `transactions`:** `corrects_id` (the ledger line it fixes), `corrects_request_id` (a declined or expired request) and `question_id` (her question). Only a `correction` may carry them, and a trigger makes sure they point at the same kid and that the correction is in savings. They aren't `reverses_id`: the line being fixed still counts.
  - **`correct_savings(account, line, question, add/take, amount, note, check, key)`**, logged in `parent_actions` in the same transaction:
    - **Rounding in her favour:** Dad may type up to 4 decimal places. An addition rounds up to the cent and a reduction rounds down ($1.234 adds $1.24; $1.239 takes $1.23). Taking less than a cent is refused. At most $10,000.00.
    - **The database enforces the extra check:** for a reduction, or an addition over the line, the confirmed amount must equal the amount. Without it: "Taking money away needs the extra check: confirm $1.23 first." / "Adding more than $100.00 needs the extra check: confirm $150.00 first."
    - **Never more than free savings:** "That's more than Robin has free to use ($70.42: $100.42 in savings, $30.00 on hold for her requests). A correction can't take money she doesn't have free."
    - **Linked:** to a history line, a question, or both. A waiting request is refused ("approve or decline it instead"). A question about a request has no ledger line, so the fix links to the question.
    - **Nothing posts twice:** each correction carries a key from the screen (`correction:<key>`). A double tap gets "This correction is already saved."
    - **Her notice** (new type `correction`): "Dad fixed a mistake: $1.24 added to your savings" · "It fixes "Savings interest" on Oct 1. Dad said: "September interest was short"".
    - **Log line:** "Corrected Robin's savings: +$1.24, fixing "Savings interest" on Oct 1." The details keep what Dad typed before rounding.
    - Fixing doesn't answer her question: Dad still answers it on Approvals.
  - **`correction_preview(args)`:** the real correction with `in_preview()` on, always rolled back. It returns:
    - the line;
    - her savings, what's held and what's free;
    - the extra-check line;
    - the amount after rounding and her savings after;
    - the log line and her notice.
  - **`parent_corrections(account)`:** her corrections, newest first, with what each fixes, who and when.
  - **`my_activity`** gains one column, `fixes` ("Savings interest on Oct 1", or "your question from Oct 3"). Nothing else in it changed.
  - **`line_words`:** a history line in her history's words, matching `activityText.ts`.
- **Screens:**
  - **New `src/parent/fix/`**, at `/parent/fix/<her account>?line=…` or `?question=…`:
    1. the line (and question) being fixed, and her savings, what's on hold and what's free to use;
    2. **Add to her savings / Take from her savings**, the amount, and the note she'll read;
    3. **the preview:**
       - the rounding ("You typed $1.2340. It's rounded up to $1.24, in Robin's favour.");
       - her savings before → after;
       - the log line;
       - **Robin will see this right away:** with her notice;
    4. **the buttons:**
       - a small addition: **Yes, add $1.24 to Robin's savings**;
       - a reduction or a big addition: **Next: check the amount**, then a pink-bordered box with the amount in large type ("−$2.00"), why it gets a second look, and **Yes, take $2.00** or **Back**;
    5. "Done. … Recorded: Dad, Oct 4 at 7:30 pm.", and **Corrections so far**.
  - **View as:** opening a line (not a waiting request) shows a **Fix a mistake** link with "Opens your own parent screen for this line. Nothing changes here." There's nothing to type or press there.
  - **Approvals:** each question has **Fix a mistake** next to **Answer**. The fix screen links back so you can answer her.
  - **Her history:** a correction line opens to **What this fixes** ("This fixes: Savings interest on Oct 1.").
- **Docs:** MESSAGES §1 (the notice) and §7 (the correction line); SPEC (Corrections, Build decisions "Fix a mistake", data model).
- **Tests (all run locally on 2026-10-04):**
  - `npm run test:db` (pgTAP): **1146 of 1146**, from empty. New **`fix_a_mistake_test.sql` (73)**, written first and failing before the migration existed:
    - **Before typing:** the screen's figures ($100.42 savings, $30.00 held, $70.42 free; the check line is $100 with a $1,000 cap).
    - **Rounding:** $1.234 → 124 cents, $1.239 → −123, $0.0001 → 1. Refused: $0.004, 5 decimals, letters, a minus sign and zero.
    - **The extra check:**
      - none for $100.00; needed for $100.0001 and for any reduction;
      - refused without it, or with the wrong amount;
      - a $50 cap lowers the line to $50.
    - **Free savings:** $70.43 refused with the figures; $70.42 and $70.429 allowed.
    - **Links:**
      - refused: no link, an unknown line, her sister's line or question, a waiting request, a question with a different line;
      - allowed: a declined request, and a question about a request.
    - **The note:** required, at most 300 letters.
    - **The preview:** exact JSON, leaving nothing behind.
    - **Saved for real:**
      - the new line, with the interest line itself untouched;
      - her savings;
      - her notice and the log line, word for word what the preview showed;
      - a double tap posts once;
      - a reduction from a question, a fix to the declined request, and a test account.
    - **The rest:**
      - her history's `fixes`, and Dad's list;
      - who may call: a kid, a parent without the code, a signed-out visitor and the server role are refused, and the helpers are internal;
      - the preview flag is on in the dry run and off for the real correction;
      - link rules: only corrections, the same kid, savings only.
    - **Updated:** `schema_test.sql` (the new notice type), and Part A's "nothing skips the log" guard (it now allows `correct_savings`, which logs itself).
  - `npm test` (Vitest): **191 of 191**. 8 new: the Fix a mistake wording, "What this fixes", and 3 model known answers.
  - `npm run timemachine`: **PASS, 14 of 14**. 96 of 96 actions agreed with the model (6 new), and 27 of 27 planned outcomes.
    - The model has its own correction rule.
    - **New scenario steps on Feb 2, 2028:**
      - add $0.4567 to kid A (→ $0.46);
      - take $5.009 from kid B (→ $5.00): refused without the check, then made with it;
      - add $120.50 to kid A: refused without the check, then made with it;
      - taking more than kid B has free is refused.
    - February's interest then accrues on the corrected balances, to the cent.
    - Run on the final B3 code (run twice: once before and once after two late read-only additions, both PASS).
  - `npm run test:e2e` (Playwright): **72 of 72**. New **`fix.spec.ts`** (5 tests, in its own project, which runs last):
    - **View as stays read-only:** her line has no box or button for fixing, only the link. The link leads to Dad's screen for that line, the banner is gone, and nothing changed.
    - **$1.234 added from View as:** rounded to $1.24, linked to her interest line, **her notice word for word as previewed**, the log, and "Recorded: …".
    - **Taking $2:** the extra check in large type (at least 36 px). **Back** changes nothing; then it's saved.
    - **$150:** the typo guard's check. Taking one cent more than she has free is refused, and the button stays off.
    - **From a question on Approvals:** the question, its line, and the link back.
    - **`layout.spec.ts`:** the fix screen with a reduction previewed, and at its extra check, at all six sizes, normal and 130% text.
  - `npm run lint` is clean and `npm run build` succeeds.
- **ACCEPTANCE.md boxes:** none (no box covers corrections).
- **Known issues and notes:**
  - **How the graphs count a correction:** "Money in vs money earned" counts it as money earned, and "Growth by option" counts it as money moved into savings, not growth. That's right for most fixes, but a fix to a deposit shows as earned rather than as money in.
  - **Her history shows a correction on the day it's made,** not next to the line it fixes. The correction line says what it fixes.
- **Dad to do by hand:** nothing. To try it:
  1. Run `npm run demo`, then `npm run dev`.
  2. In an Incognito window go to **http://127.0.0.1:5173/Big-Bucks/parent/login** and sign in (password from the demo, code from `npm run demo:code`).
  3. On the **Dashboard**, tap **View as Robin** → **See all** → tap a **Savings interest** line → **Fix a mistake**.
  4. Try **Take from her savings**, $2 and a note (from a **Money in** line: since the review, a reduction can't be more than its line), then **Next: check the amount**. **Back** changes nothing.
- **Dad's B3 review (2026-10-04): two problems and six changes.** He added +$500 and +$1,000 corrections to a $0.56 interest line with one extra tap each, and her history showed "A correction" and his note but not what it fixed. Rounding as built is right. His changes:
  1. any addition over $100 needs the exact amount typed again, and the database refuses it without that;
  2. no single correction larger than the deposit cap, with a message pointing to a normal deposit;
  3. a reduction linked to a line can't be more than that line's amount (and never more than her free savings); additions may be more;
  4. a warning, not a block, when an addition is more than its line;
  5. her history line and notice name what the correction fixes;
  6. the graphs count a correction like the line it fixes.
- **Built (still uncommitted, so the uncommitted migration `20261015000000_fix_a_mistake.sql` was changed in place):**
  - **Typing the amount again:** `correct_savings` now takes `p_confirm`, the amount again as text, which must equal exactly what was typed before rounding.
    - A reduction: the screen sends it when Dad taps to confirm.
    - An addition over $100: Dad types it a second time.
    - Refusals: "Adding more than $100.00 needs the amount typed again to confirm ($500.00)." and "The amount typed again ($15.00) doesn't match $150.00. Please type it again."
    - The old "the lower of the cap and $100" line is now just $100, because the cap is now the ceiling.
  - **The ceiling:**
    - "A single correction can't be more than the deposit limit ($1,000.00). If this is new money, use a normal deposit instead."
    - For a reduction: "…If she's taking money out, use a normal withdrawal instead."
    - Exactly the cap is allowed. The old $10,000 limit is gone.
  - **Line limit:** "A fix can't take more than the line it fixes: "Savings interest" on Oct 1 was $0.42." Earlier reductions from the same line count too: "…was $0.42, and earlier fixes already took $0.30, so at most $0.12 is left." Additions may be more.
  - **Warning:** the preview returns "This is more than the line it fixes ($0.42). Is that right?" The screen shows it in a gold box; the button still works.
  - **What it fixes, in her words:**
    - The notice title is now the history title: "A correction · fixes Savings interest on Oct 1" (or "A correction · about your question from Oct 3").
    - The body is "Dad added $1.24 to your savings. Dad said: "…"" or "Dad took $2.00 out of your savings. …".
    - Her history line has the same title, with Dad's note under it. The separate "What this fixes" panel is gone.
  - **The graphs:** a new column, `transactions.counts_as`, is set when the correction is made.
    - `money`: a fix to a deposit or withdrawal line, or to a declined or expired deposit or withdrawal.
    - `earned`: a fix to anything else (interest, dividends, trades, GICs, penalties). A fix to a fix counts like the fix it corrects.
    - A fix with no line (a question about a request) is whichever Dad chooses on screen: "Earned (like interest)" (the default) or "Money in or out (like a deposit)".
    - Three graph reads changed only on the line marked "B3":
      - `daily_balances`: money corrections are money moved that day (the deposit dots, and "Money in vs money earned");
      - `money_in_vs_earned`: the same, for money in before the range shown;
      - `growth_by_option`: earned corrections are growth, not money moved.
    - The deposit cap's "money put in" is unchanged: a correction never uses up or frees deposit room.
  - **Screen:**
    - after the amount, the preview says how her graphs will count it, and shows any warning;
    - **Next: check the amount** for a reduction (a tap) or an addition over $100. The second step shows the amount in large type, plus **Type the amount again to confirm** for the addition; its button stays off until something like an amount is typed;
    - a refusal on that step keeps Dad there to type it again.
- **Docs:** MESSAGES §1 (the notice) and §7 (the history line); SPEC Build decisions ("Fix a mistake") and the data model.
- **Tests (all run locally on 2026-10-04):**
  - `npm run test:db` (pgTAP): **1167 of 1167**, from empty. `fix_a_mistake_test.sql` now has **94** tests, rewritten first and failing against the old rules:
    - the ceiling at $1,000 and $1,000.01, both ways, and at $50.00 and $50.01 with a $50 cap;
    - typing again: none at $100.00, needed at $100.0001; missing, $50 for $500, "yes", and $100.00 for $100.0001 all refused;
    - the line limit: $0.43 from a $0.42 line refused, $0.42 allowed, a $20 declined request, and two reductions together ($0.30, then $0.13 refused and $0.12 allowed);
    - warnings: shown for $500 on a $0.42 line; none at $0.42, on a reduction, or with no line;
    - how the graphs count it: a deposit and a declined deposit are money, interest is earned, the line decides over Dad's choice, a question-only fix defaults to earned or takes Dad's choice, anything else is refused;
    - the notice titles and bodies, and her history lines;
    - the graphs on a day with two money fixes (+$150.00, −$20.00) and two interest fixes (+$1.24, −$0.30):
      - money in that day is $130.00;
      - money in vs earned is $230.00 in and $1.36 earned;
      - savings growth is $0.94, with $130.00 of money moved;
    - only corrections may carry `counts_as`.
  - `npm test` (Vitest): **193 of 193**. The model has 2 new known answers (the ceiling, and the line limit taken together), and the history title tests are new.
  - `npm run timemachine`: **PASS, 14 of 14**. 99 of 99 actions agreed with the model and 29 of 29 planned outcomes.
    - The model has its own ceiling and line limit: it finds her latest line of that kind and tracks what earlier fixes took from it.
    - **The Feb 2, 2028 steps** (9 actions; each refusal was planned):
      - +$0.4567 to kid A's interest line, with no check needed;
      - −$5.009 from kid B's deposit line: refused without the tap, then made with it;
      - +$120.50 to kid A: refused without typing it again, then made;
      - +$1,500.01 refused (over the $1,500 cap);
      - $50 from kid B's interest line refused (more than the line);
      - $0.01 from the same line allowed;
      - $9,000 refused.
  - `npm run test:e2e` (Playwright): **73 of 73**. `fix.spec.ts` now has 6 tests:
    - a $1.234 fix: her notice word for word as previewed, and **her history line "A correction · fixes Savings interest on …"**;
    - the warning when an addition is more than its line;
    - a reduction over its line refused, then $2 from a Money in line: one tap (no box to type in), **Back** changes nothing, then saved;
    - over the cap refused; $150 needs typing again: $15 refused with the message, then $150.00 saved;
    - more than she has free refused;
    - from a question on Approvals.
    - `layout.spec.ts`: the fix screen now previews a reduction from a deposit line.
  - Lint is clean and the build succeeds.
- **Demo reloaded** after the tests (new logins in `.demo-logins.local`).
- **Known issues and notes:**
  - "Reductions from the same line" counts only reductions, so an addition to a line doesn't make room for a bigger reduction later.
  - A line with no amount (a fund split) can't have money taken through it; link the fix to another line or her question.
- **Dad to do by hand:** nothing. To try it:
  1. Run `npm run dev`. The demo is already loaded; the logins are in `.demo-logins.local`.
  2. Sign in as the parent in an Incognito window.
  3. Tap **View as Robin** → **See all** → a **Savings interest** line → **Fix a mistake**.
  4. Try **Add to her savings** with $500: a warning, then **Next: check the amount** asks you to type it again.
  5. Try **Take from her savings** with more than the line: refused.
- **Dad's retest (2026-10-04): B3 looks good.** He accepted both choices: GIC and penalty fixes count as earned, and corrections don't change deposit room. Committed and pushed (see git log).
- **B4, step 1: the kid wording, drafted for Dad's review (2026-10-04).** No screens yet (Dad's instruction). Everything is in **MESSAGES.md §11**:
  - **Welcome**, with the steps listed; steps for switched-off features are left out.
  - **The tour**, skippable: Home, the three options, Graphs, Buy / Sell, the Wish List and the bell.
  - **Make it yours** and **your first wish** (each only if that feature is on).
  - **The account agreement**:
    - 14 house rules in kid words, from SPEC's house rules and the money rules, including Dad's line "Mom and Dad can look at your Big Bucks screens any time, just like they can see your wish list";
    - Dad's promises;
    - her signature, Dad's countersignature and its notice, and the history line.
  - **The first decision**, after her first deposit lands.
  - **What's new**, for the Wish List, Make it yours and Badges, plus the pattern for later features.
  - **No fixed numbers:** a table lists each placeholder ({cap}, {expiry_days}, {cut_notice_days}, {savings_rate}, the GIC rate range, minimums and waiting periods) and where it's read from. Settings numbers come from the setting in force; fixed rules come from the database's own rule.
  - **Five questions for Dad**, at the end of §11: gifts and allowance; whether the signed copy keeps that day's wording; Dad signing on his own phone; reading fixed rules from the database; the crash example.
- **Next:** after Dad's review of the wording, a short plan for the B4 screens, then build them.
- **Dad's answers to the five questions (2026-10-05), now in MESSAGES §11:**
  1. Gifts and allowance: yes, within the cap, through a normal deposit request.
  2. The signed copy is frozen, and number changes come by notice. A new or reworded rule means a new version to sign; the old one stays in her history. Drafted: the "agreement has changed" notice, a Home banner, the new version with **New** and **Changed** marks, and the version number in the history line.
  3. Dad signs on his own phone.
  4. Fixed rules are read from the database.
  5. The crash example is Dad's wording: "A big drop can turn $100 into $80, and sometimes less, for a while. Markets have usually come back, but it can take a long time."
  - SPEC Build decisions now has "The account agreement".
  - Committed and pushed (docs only), waiting for Dad's review of the wording.
- **Dad's wording review (2026-10-05), applied in MESSAGES §11:**
  - Dad's promises no longer promise the rate notice (it's automatic) and say mistakes are fixed openly, with a note, rounding in her favour (a fix can take money back).
  - Rule 11: Big Bucks (not Dad) gives the notice for a cut; good news can start right away.
  - Rule 2 reworded (room comes back when money goes out). Rule 15, "Mom and Dad can see your account", has a bold heading.
  - The tour says stock funds have "usually" grown the most, and each option "has a good side and a catch".
  - **New rule 14:** "Your PIN is yours."
  - **First decision:** only choices she can afford with her free savings; under {min_invest}: "Once you have {min_invest}, you can try a GIC or a fund."
  - Committed and pushed (docs only). Next: the B4 screens plan, waiting for Dad's OK.
- **B4 screens: plan approved by Dad (2026-10-05).** His answers:
  1. She must sign before her first deposit, enforced by the database in `request_deposit`. She can look around before signing.
  2. The demo kids are already onboarded, plus one new demo kid (Wren) who starts at the welcome screen.
  3. A feature switched on after she onboarded reaches her through What's new; a girl who onboards after it's on gets its step in her onboarding instead.
- **B4: built, awaiting Dad's review (2026-10-05).** Committed locally as work in progress, not pushed; Dad reviews it on 2026-10-06. Version 1 of the agreement is Dad's reviewed wording from MESSAGES §11, word for word (including "Your PIN is yours" and "Big Bucks tells you"); a test checks every rule.
- **Migration `20261016000000_onboarding.sql`** (new):
  - **`house_rules()`:** every number in the kid wording.
    - From the settings in force: the cap, request expiry, and the savings rate and GIC range.
    - From the engine's fixed rules: the 7-day notice for a cut, the 24-hour wait, the $5 and $10 minimums, the 7-day GIC choice and the 7-day wish wait.
    - Tests prove the fixed values match the engine: a cut one day inside the notice is refused and one at the notice is allowed; a withdrawal is refused a minute before 24 hours and approved at 24 hours; the smallest deposit and GIC messages; and the GIC auto-move uses the same 7 days.
  - **The agreement:**
    - `agreement_versions`: the rules with placeholders, append-only. Version 1 is seeded.
    - `agreement_signatures`: append-only. Her row keeps a frozen copy, exactly as she read it, numbers included. Dad's row is the countersignature.
    - Kids read only their own signatures; parents read all; nobody writes directly.
    - Rule 15 drops "just like your wish list" when her Wish List is off.
    - **A new version** is added by its own migration, which calls `agreement_changed_notices()`. Each girl who signed an earlier version gets "Your Big Bucks agreement has changed" once. Rules are marked **New** or **Changed**. Her old versions stay in her history, and her signed older version still lets her make deposits until she signs the new one.
  - **She signs before her first deposit:** `request_deposit` is wrapped like Part A's functions.
    - The committed body is renamed `request_deposit_core`, byte for byte unchanged (fingerprint test). No role but the owner can call it.
    - The refusal: "Before you can put money in, sign your Big Bucks agreement with Dad." Buy / Sell's preview shows it too.
  - **Kid functions:**
    - `onboarding_state(account)`: her steps, the agreement with today's numbers, whether she and Dad have signed, her first deposit, and her free savings.
    - `sign_agreement(version)`: the latest version only, once.
    - `finish_onboarding()`: only after signing. It marks every feature already on for her as met, so What's new skips it.
    - `my_agreements(account)`.
    - `whats_new()` and `mark_whats_new_seen(feature)`. Each pending feature also goes to the bell, once.
  - **Dad's functions:**
    - `countersign_agreement(account, version)`: logged ("Signed Wren's Big Bucks agreement."), and she gets "Your agreement is signed!".
    - `agreement_preview(account, version)`: the real action with `in_preview()` on, rolled back, plus the copy she signed for Dad to read.
    - `parent_agreements()`.
  - **View as:** `parent_view` adds two reads, `onboarding_state` and `my_agreements`.
  - **What's new:** the wording for the Wish List, Make it yours and Badges is in `whats_new_features`, from MESSAGES §11.
- **Screens:**
  - **Kid: `/kid/welcome`**:
    - the welcome;
    - the tour, which she can skip; its rates come from the database;
    - the agreement (each rule with its icon, a **?** on "on hold", Dad's promises), her signature line, then "You signed it! Now it's Dad's turn.";
    - her first decision. Before her first deposit it tells her how to make one. After, it offers only the choices her free savings can cover, then "You made your first money decision. Nice thinking!".
    - "Make it yours" and "your first wish" are skipped until stages 9 and 10 build them.
  - **Home:**
    - the set-up banner, until onboarding is done: "Let's set up…" or "Let's finish setting up…". It becomes "Your Big Bucks agreement has changed" when there's a new version.
    - Her first visit opens the welcome screens by themselves, once per device.
    - What's new, with **Show me** and **Got it**.
    - Everything that needs her now stacks in one place.
  - **"See all":** a **Your Big Bucks agreement** section. Each signed version opens to the copy she signed.
  - **View as:** the same screens. Signing and choosing are switched off.
  - **Dad:**
    - **Approvals → Agreements to sign:** read the copy she signed, see her notice and the log line, then **Yes, sign Wren's agreement**.
    - **Dashboard → Needs you:** "Wren signed her agreement and is waiting for you. Sign it", and "Wren hasn't started setting up Big Bucks yet."
- **Also fixed, found by the tests (not B4):** Home's daily change showed "Up 0.9%" when the database's 0.90 lost its zero on the way to the app (JSON drops it). It now always shows 2 decimals, padded as text without rounding. This only happens on days the change lands on a round number.
- **Demo:** Robin and Sky signed, were countersigned and finished onboarding on day 0. **Wren** (a regular account, $0) hasn't started. Her login is in `.demo-logins.local`.
- **Docs:**
  - MESSAGES §2: the deposit refusal.
  - MESSAGES §11: a list of the small bits the screens needed that weren't in Dad's reviewed draft, marked as new for his review.
  - SPEC: the data model has the new tables.
- **Tests (all run locally on 2026-10-05):**
  - `npm run test:db` (pgTAP): **1251 of 1251**, from empty.
    - New **`onboarding_test.sql` (84):**
      - the house-rule numbers, and the fixed ones matching the engine;
      - version 1 word for word;
      - looking around before signing, and the deposit refusal (Buy / Sell's preview too, nothing left behind);
      - signing (the latest version only, once, never by Dad);
      - the frozen copy keeping the old cap and the old 7 days after both change, with no new signature needed;
      - Dad's countersignature: preview, nothing left behind, the log, her notice word for word, once, with the code only, never by a kid, preview flag on;
      - her history; Dad's list; View as matching her own reads;
      - finishing onboarding;
      - What's new: once each, in the bell once, numbers filled in, nothing before onboarding, a feature met in onboarding skipped;
      - a version 2: notices once, the New mark, her old version still counting, both versions in her history, Dad's log line naming the version;
      - who may call, append-only, no direct writes.
    - **Mutation check:** I removed the signature check from `request_deposit` in the local database. The two gate tests failed. Then I rebuilt the database from empty.
    - **Updated:**
      - the 18 test files whose kids make deposits: their kids now sign the agreement in the test helper;
      - `schema_test` (tables, the notice type);
      - `rls_test` (the two new account tables, seeded and checked);
      - Part A's "nothing skips the log" guard (allows `countersign_agreement`).
  - `npm test` (Vitest): **202 of 202**. New: the onboarding wording (filling numbers, which steps, where she starts, the tour, the choices she can afford, the history line), the model's signing known answer, and the 2-decimal percent.
  - `npm run timemachine`: **PASS, 14 of 14**. 103 of 103 actions agreed with the model and 31 of 31 planned outcomes.
    - The model has its own signing rule.
    - The scenario opens with a deposit refused before signing, both kids signing, and a second signature refused.
  - `npm run test:e2e` (Playwright): **79 of 79**.
    - New **`onboarding.spec.ts`** (6 tests, in its own project, which runs last), each step checked against the database:
      - View as Wren is read-only;
      - her first visit opens the welcome;
      - "Look around first";
      - a deposit refused on Buy / Sell before she signs;
      - the tour with the day's rates;
      - the agreement (15 rules, today's cap, expiry and notice numbers, "Your PIN is yours", Dad's promises) and her signature, with the copy saved exactly;
      - Dad from the dashboard to Approvals, where **Back** changes nothing, then countersigning: the log, "Recorded: …", and her notice;
      - her first deposit, then "Keep going" to her first decision, with 3 choices for $20, and onboarding done;
      - her history line and the copy she signed;
      - What's new for Badges, shown once.
    - **`layout.spec.ts`:** Wren's Home with the set-up banner, the welcome, a tour card and the whole agreement, at all six sizes with normal and 130% text.
    - **Updated:** `home.spec.ts` counts only her history list (the page now also has the agreement section).
  - Lint is clean and the build succeeds.
- **Things that happened during the run:**
  - **A separate `npm run demo`, started from another PowerShell window at 8:11 pm,** reset the database while the time machine was running, twice. The run was simply repeated.
  - **The local Edge Function container stopped** after those restarts, so every kid sign-in failed with "Something went wrong on our side". Restarting it fixed that. The local `vector` (logging) container keeps restarting; nothing uses it.
- **Known issues and notes:**
  - "Make it yours" and "your first wish" are skipped until stages 9 and 10 build those features. Their wording is ready.
  - The welcome screens open by themselves once per device (the browser remembers). Another device opens them once more, until she has signed.
- **Dad to do by hand:** nothing. To try it:
  1. Run `npm run dev`. The demo is loaded; Wren's PIN is in `.demo-logins.local`.
  2. In a normal Chrome window, sign in as **Wren**: the welcome opens. Try the tour, then sign.
  3. In an Incognito window, sign in as the parent: the **Dashboard** says Wren is waiting. Tap **Sign it**, read it, and sign.
  4. For her first decision, approve a deposit for Wren on **Approvals** (ask for it as Wren on Buy / Sell first), then on Wren's Home tap **Keep going**.
- **Dad's B4 review (2026-10-07): five changes.** These replace his earlier "she can explore before signing".
  1. No "Look around first": the welcome has one button, **Let's get started**. Onboarding must be finished before she uses the rest of the app.
  2. No "Skip the tour": the tour is required, with Back and Next.
  3. During onboarding the tabs and the bell stay visible but greyed out and can't be opened. A tap shows a short friendly line. A typed app address brings her back to her step.
  4. If she leaves partway, she resumes at the step she was on.
  5. A girl waiting for Dad's countersignature shows as a highlighted card at the very top of the Dashboard, and counts in the Approvals badge, until he signs.
- **Built, waiting for Dad's review (2026-10-07).** Not committed yet. The WIP commit `b0b8870` is still local only, and this round sits on top of it, uncommitted.
  - **New migration `20261017000000_onboarding_resume.sql`.** The committed B4 migration isn't edited.
    - `accounts.onboarding_step` and `onboarding_card` save her place.
    - `save_onboarding_step(step, card)` is for kids only. It accepts only her own steps (one whose feature is off is refused), only real tour cards, and not her first decision before she signs. Once she has signed, her place is always her first decision. It does nothing after onboarding.
    - `onboarding_state` adds `resume_step`, `resume_card` and `pending_deposit_cents`. Everything else is unchanged.
  - **Her first deposit is asked for inside her first decision.** Dad's lock closes Buy / Sell, but her first decision needs a first deposit, so the step has its own amount box ("How much would you like to put in?" · **Ask Dad**). It goes through the same `request_deposit` and every rule it checks. While Dad hasn't said yes, it shows "You asked to put in $20.00. Waiting for Dad." with **Check again**, and it also looks again every 15 seconds. **Decision for Dad to confirm.**
  - **The lock (kid shell):**
    - The tabs and the bell are greyed-out buttons. A tap shows "Finish setting up first, then all of Big Bucks is yours!" just above the tabs for 4 seconds.
    - Any other address (`/kid`, `/kid/trade`, `/kid/history`, `/kid/notices`, a GIC page…) goes back to `/kid/welcome`, at her saved place.
    - **Sign out** still works. "View as" isn't locked.
    - When she finishes, the shell unlocks before she leaves the last screen.
  - **Welcome:** one button, **Let's get started**. The tour has Next and Back only. Back from the agreement returns to the last tour card. The Home set-up banner and the first-visit auto-open are gone: she's always on her welcome screens until she's done. "View as" still shows Dad whether she has set up yet.
  - **Dad:**
    - Approvals now loads `parent_agreements()` with `parent_inbox()`. The badge, the Approvals section and the Dashboard card come from the same data, so they always agree.
    - The Dashboard opens with a gold card per waiting girl: "✍️ Wren signed her agreement — she's waiting for you · **Sign it now**". The button goes to Approvals, scrolled to the agreements.
    - The old "Needs you" agreement line is gone; "Wren hasn't started setting up Big Bucks yet." stays.
  - **Docs:** MESSAGES §11 (the lock and its line, one start button, the required tour, the deposit box wording, the "View as" banner) and SPEC Build decisions ("Onboarding comes first", "Dad's countersignature is prominent").
- **Tests (all run locally on 2026-10-07):**
  - `npm run test:db` (pgTAP): **1270 of 1270**, from empty.
    - New **`onboarding_resume_test.sql` (19):**
      - starting at the welcome, and saving the tour card and the agreement step;
      - refusals: an unknown step, a step whose feature is off, a bad card, and her first decision before signing;
      - after signing, always her first decision;
      - a deposit she asked for shows as waiting;
      - nothing to resume once she's done;
      - Dad can't move her place; who may call.
    - **Updated:** `onboarding_test.sql` sets aside the three new fields in its whole-state comparison.
  - `npm test` (Vitest): **202 of 202**. The "where she starts" tests now resume from her saved place.
  - `npm run test:e2e` (Playwright): **80 of 80**. `onboarding.spec.ts` now has 7 tests:
    - **the lock, at all six sizes:**
      - Home, Graphs, Buy / Sell and the bell are greyed out, and each tap shows the line without leaving;
      - six typed addresses bring her back;
      - layout checks with the line showing, normal and 130% text;
      - nothing changed;
    - **one start button** (no links) and **a required tour** (Next and Back only);
    - **resuming:** she's on card 3 of 5; the database says `tour 2`; a reload, and signing out and back in with her PIN, both bring her back to card 3;
    - **the agreement and her signature**, then her **$20 deposit asked inside her first decision** (the database has it waiting), and the lock still on;
    - **Dad:**
      - the gold card is above "Needs you", at all six sizes, normal and large text;
      - the Approvals badge is one more than requests plus questions;
      - **Sign it now**, **Back** changes nothing, then signing: the log, "Recorded: …", and her notice;
      - the badge goes back down and the card is gone;
    - **her first decision** after Dad approves, then the app unlocks (real tabs, Buy / Sell and history open), and her agreement in her history;
    - **What's new**, once.
    - The layout checker moved to `e2e/layoutCheck.ts`, shared by `layout.spec.ts` and the stage tests.
  - `npm run timemachine`: **not run locally.** No money logic changed: `request_deposit` and its rules are untouched, and the deposit box calls it as Buy / Sell does. CI runs it on push.
  - Lint is clean and the build succeeds.
- **Known issues and questions for Dad:**
  1. **The first deposit inside onboarding** (above): the lock closes Buy / Sell, so her first decision asks for it itself. OK, or should Buy / Sell open during her first decision instead?
  2. **The "Finish setting up first" line floats over the page** just above the tabs for 4 seconds. On a small phone with large text it covers the bottom of the **Let's get started** button while it shows. The layout checker doesn't flag it, because it isn't part of the page. If you'd rather it never covered anything, it could appear in the page instead, at the top of her current step.
- **Demo reloaded:** Wren hasn't started. Her PIN is in `.demo-logins.local`.
- **Dad to do by hand:** nothing. To try it:
  1. Run `npm run dev`.
  2. Sign in as **Wren**. Try the greyed tabs and bell, and type `/Big-Bucks/kid/trade` in the address bar.
  3. Leave partway through the tour, then come back: she's on the same card.
  4. Sign, ask for a deposit in her first decision, then as the parent see the gold Dashboard card and the Approvals badge, approve the deposit, and sign.
- **Dad's B4 round 2 review (2026-10-07): "Looks much better", plus three changes.**
  1. Keep the first deposit inside onboarding, but unlock the app as soon as her first deposit is approved and both signatures are done, so the first decision's GIC and fund choices open a working Buy / Sell. If Dad declines her first deposit, she asks again from the same step, with his reason shown.
  2. The "Finish setting up first" line goes at the top of her current step, so it never covers anything.
  3. **Approvals order:**
     - agreements to sign at the top, then deposits and withdrawals, then questions;
     - within each, strictly by when she asked, oldest first, the girls mixed by time;
     - test accounts in their own section after the real kids, in the same order;
     - "Asked {date, time}" on every card.
- **Built (2026-10-07), changing the still-uncommitted `20261017000000_onboarding_resume.sql`:**
  - **`onboarding_state` adds two fields:**
    - `unlocked`: done, or (she signed, Dad countersigned, and her first deposit is in);
    - `last_answer`: her latest deposit request if Dad declined it or it ran out of time, with Dad's reason, and nothing newer asked.
  - **`parent_agreements`** is ordered by when she signed: oldest first, real kids before test accounts, not signed yet last.
  - **The kid shell** locks until `unlocked`.
  - **The friendly line** is now in the page at the top of her step (the page scrolls to it), so it never covers anything.
  - **The first decision:**
    - **after a decline:** "Dad said not this time." · "Dad says: “{reason}”" · "You can ask again.", above the amount box;
    - **her deposit is in but Dad hasn't signed yet:** "Dad hasn't signed your agreement yet. Once he does, your first decision is next.";
    - **a GIC or a stock fund** goes straight to Buy / Sell; keeping it in savings shows "Nice thinking!";
    - **if she leaves once it's unlocked,** Home shows "👋 Let's finish setting up your Big Bucks. · **Keep going**".
  - **Approvals:**
    - **real kids:** Agreements to sign (each card "Asked {time}"), then Deposits and withdrawals, then Questions;
    - **then a "Test accounts" section** with the same three, in the same order;
    - **order:** each list is in the database's order (oldest first, names mixed).
  - **Docs:** MESSAGES §11 (unlocking, the line in the page, the decline and wait wordings, the Home banner) and SPEC Build decisions ("The app unlocks", "Approvals order").
- **Tests (all run locally on 2026-10-07):**
  - `npm run test:db`: **1278 of 1278**, from empty. `onboarding_resume_test.sql` now has 27 tests:
    - still locked while her deposit waits;
    - a declined first deposit comes back with Dad's reason, and is gone once she asks again;
    - still locked with her deposit in but before Dad signs;
    - unlocked once both have signed and the deposit is in, before she has chosen;
    - stays unlocked once done;
    - Dad's agreements oldest signature first, real kids before the test account (who signed first).
  - `npm test`: **202 of 202**.
  - `npm run test:e2e`: **82 of 82**. `onboarding.spec.ts` now has 9 tests:
    - **new:** Dad declines her $20 first deposit, and she sees "Dad says: “Let's start with $10”" and asks for $10 from the same step;
    - **new:** once both have signed and her $10 is in, signing in lands on Home (unlocked, no greyed tabs) with "Keep going"; all three choices; **Put some in a GIC** opens a working Buy / Sell (From and To), and onboarding is done;
    - **new, the Approvals order:**
      - four requests at known times (Robin 5 h ago, Wren 4 h, Robin 3 h; Sky, a test account, 6 h);
      - the headings come in order, and the test-account section starts below every real-kid section;
      - each list's "Asked …" times match the database's oldest-first order;
      - Robin, Wren, Robin are interleaved by time, and Sky is in her own section;
      - every card says "Asked".
    - **updated:** `approvals.spec.ts` counts real and test-account requests in their own sections.
  - `npm run timemachine`: not run locally for this round (no money logic changed). CI runs it on the push.
- **B4 approved by Dad and committed (2026-10-07):** the WIP commit plus rounds 2 and 3, pushed together. Committed as `b0b8870` and `967862c`; CI passed (test and timemachine, run 37715963005).

### Stage 7 — Kid screens: Home, Graphs, Buy / Sell, local only (finished 2026-10-03)

The whole stage in one place. The details, Dad's decisions and each review are in the part 1 and part 2 entries below, and the Alberta time fix made during the stage.

- **Built:**
  - **Home** (part 1): total worth, the "Things for you" banner (a matured GIC, the newest notice), savings with what's on hold and free to use, GICs with their locked rates and ready dates, her mix and all three funds with sparklines, and recent activity with **See all**.
  - **The GIC choice** (part 1): renew, a new term, or move to savings, with what each earns.
  - **Buy / Sell** (part 2a): the Buy / Sell toggle with From ➜ To, the amount checked after she pauses, the spec's warnings, a summary before **Yes, do it**, GICs as tappable cards, her waiting requests, and selling by typing the shown value.
  - **Transparency** (part 2b): the notices list with the database's dates, **How was this calculated?** on every line, **Something looks wrong?** with Dad's answers in her history, and the accessibility pass.
  - **Graphs** (part 2c): all six graphs, one at a time with tabs: total worth over time, growth by option (time-weighted), money in vs money earned, my mix today, the GIC ladder, and stock fund detail with her buys and sells and the market-move notes.
  - **Alberta time:** UTC−6 all year from Nov 1, 2026, pinned in the database.
- **Migrations added in stage 7** (all read functions except the time fix and the sell-all rule): `20261005000000_kid_home`, `20261006000000_alberta_time`, `20261007000000_buy_sell`, `20261008000000_notices_questions`, `20261009000000_sell_shown_value`, `20261009010000_option_colours`, `20261010000000_graphs`.
- **Tests (final run, 2026-10-03):**
  - `npm run test:db` (pgTAP): **769 of 769**, after `supabase db reset`.
  - `npm test` (Vitest): **162 of 162**.
  - `npm run test:e2e` (Playwright): **41 of 41**, including the layout and accessibility checks on every kid screen and all six graphs at six sizes, normal and 130% text.
  - `npm run timemachine`: **PASS, 14 of 14**.
  - `npm run lint` is clean and `npm run build` succeeds.
- **ACCEPTANCE.md boxes:** none can be ticked yet: every box in Phase 1 is proven live, and the "Before any real money" group needs stage 4 (backups) and stage 5. Stage 7 makes the kid side of these testable in the local copy, ready for the solo beta:
  - **Money in and out:** a deposit request holding money; a deposit over the cap refused with a clear message; a withdrawal showing when Dad can say yes (24 hours); cashing out of a GIC or fund only through savings (Buy / Sell only offers moves through savings); a declined request with Dad's reason in her history.
  - **Savings and GICs:** savings interest with its "How was this calculated?" working; the maturity banner and the choice screen; breaking a GIC early with the warning in dollars.
  - **Stock funds:** each trade's settle time ("Monday's 2:00 pm close"), 3:00 pm in winter; one trade per fund per day ("traded today"); a partial sell; **the standard note on a day a fund moves more than 2%** (on the fund graph).
  - **Rates and settings:** rate and cap notices in the bell.
  - **Safeguards:** "Something looks wrong?" from her side (Dad's side of answering is stage 8).
- **Known issues and limits:**
  - Dad's screens (approving, declining, answering questions, rates and settings) are stage 8; until then the demo and tests do Dad's part through the database functions.
  - "Cancel a waiting request" is on the version 2 list.
  - Savings growth steps once a month (interest posts on the 1st), as Dad decided; the graph says so.
  - The "Show as a table" view for "All" can be long (one row a day). Fine for a year or two; worth a look after a few years.
  - The demo's TSX dip and Nasdaq-100 jump are made-up prices, in the demo only.
  - Nothing is deployed: the app still runs only against the local database. Deploy and phone install come after stage 4.
- **Dad to do by hand:** nothing. To try it: `npm run demo`, open **http://127.0.0.1:5173/Big-Bucks/** in Chrome, and sign in as Robin or Sky with the PINs it prints.

### Stage 7, part 2 — Buy / Sell, transparency and the graphs: all reviewed (2026-10-03)

- **The plan Dad approved:**
  - **2a:** Buy / Sell, then stop for review.
  - **2b:** notices (with dates from the database), "How was this calculated?", "Something looks wrong?" and the accessibility pass, then stop.
  - **2c:** all six graphs from the spec, then stop.
- **Decisions Dad made:**
  1. A **Buy / Sell toggle plus From/To lists**:
     - **Buy:** Cash → Savings (a deposit), or Savings → a new GIC or a fund.
     - **Sell:** a GIC (broken whole) or a fund → Savings, or Savings → Cash (a withdrawal).
  2. **Her waiting requests** are shown on Buy / Sell, read-only. "Cancel a waiting request" was added to the SPEC version 2 list; it isn't built.
  3. **Debounce:** `move_preview` runs only after she pauses typing.
  4. **The amount box** refuses negatives, letters and more than 2 decimals, with a friendly message that goes in MESSAGES.md. It turns text into cents with BigInt, never floats.
- **Part 2a, Buy / Sell: built, waiting for Dad's review.**
- **Migration `supabase/migrations/20261007000000_buy_sell.sql`** (new). It only reads; no engine function or money rule changed.
  - **`fmt_close(close)`:** a close in words, from today's point of view.
    - Forms: "today's 2:00 pm close", "tomorrow's …", "yesterday's …", or "Monday's 3:00 pm close (Oct 5)".
    - It uses the pinned Alberta rule (`edmonton_local`). It's internal: the app can't call it directly.
  - **`trade_options(account)`:** everything the screen needs before she types:
    - free to use, and the room left under the deposit cap;
    - each fund: value, cost, gain, what she can sell (the same limit `request_trade` uses), whether she traded it today, and when a trade would settle;
    - each active GIC, with the interest she'd give up by breaking it today;
    - today's GIC rates;
    - her waiting requests: "Dad can say yes from …" on a withdrawal still inside its 24 hours, and when each trade settles;
    - the "Updating…" flag.

    A kid sees only her own account; a parent needs the authenticator code.
  - **`move_preview(kind, amount, fund, gic, term, sell_all)`:**
    - **How it checks:** it runs the real action function (`request_deposit`, `request_withdrawal`, `buy_gic`, `break_gic` or `request_trade`) in a sub-transaction, then always rolls it back. The preview and the real action therefore can never disagree about the rules.
    - **What it returns:**
      - the exact problem message, if any;
      - the warnings: early_break, fund_below_cost, deposit_wait, withdraw_wait and market_price;
      - when a trade settles;
      - for a GIC, what each term earns on her amount (the same `gic_interest_cents` maturity uses).
    - **Who can call it:** kids only.
    - **Trace it leaves:** skipped ID numbers on requests and GICs. No money, hold, notice or ledger line survives a preview, and a test proves it.
- **Screen `src/kid/trade/`:**
  - **`Trade.tsx`:**
    - Buy / Sell toggle, then From ➜ To lists that only offer allowed pairs.
    - The amount, with "free to use", deposit room, or "your fund is worth about …", plus **Sell all of it** for funds.
    - For a GIC: the six terms, with what her amount earns at each.
    - Warnings, then a summary with **Yes, do it**, then **Done** with **Back to Home** and **Make another move**.
    - Her waiting requests (read-only) beside the form, or under it on phones.
    - "Updating…" replaces the form while the nightly check is fixing something.
  - **`moves.ts`:**
    - The From/To rules (every move goes through savings).
    - Typed text → whole cents, using string and BigInt arithmetic only.
    - The friendly amount messages.
  - **The check runs only after she pauses typing** (500 ms). Picking a choice is checked straight away. A fund already traded today is labelled "(traded today, again tomorrow)" and gets a note instead of an amount box.
  - **`tradeText.ts`:** all the screen's words, listed in **`docs/MESSAGES.md` §8**.
  - **Labels:** every control has a proper label. Problems are announced to screen readers (`aria-live`). Controls are 48 px or more.
- **Found and fixed while trying it in the browser:**
  - A problem message showed below the six GIC terms, off-screen on a phone. Problems and warnings now sit right under the amount box.
  - Switching Buy / Sell now starts each side at its own first choices.
  - "6 months GIC" now reads "6-month GIC".
  - The Done message is worded before her holdings reload, so breaking a GIC can't lose the message.
- **SPEC:** "Cancel a waiting request" was added to the version 2 list.
- **Tests (all run locally on 2026-10-03):**
  - `npm run test:db` (pgTAP): **690 of 690 passed**, after `supabase db reset`. That's the 634 earlier tests plus 56 new ones in **`buy_sell_test.sql`**:
    - **`fmt_close`:** Friday evening → Monday; after the close → tomorrow; TSX Thanksgiving → Tuesday while the Dow trades Monday; 3:00 pm from Nov 2; the 12:00 pm early close on Nov 27; today's and yesterday's.
    - **`trade_options`:** balances, cap room, funds, the GIC's interest so far (a known answer: $0.06), rates and waiting requests.
    - **Preview problems match the real actions word for word:** deposit minimum and cap, withdrawal over what's free, GIC minimum and term, fund buy and sell limits, a fund she doesn't own, another kid's GIC, and the second trade in a day.
    - **Known answers:** the GIC quotes for $100 at every term (1 month $0.21, 9 months $3.38, 2 years $12.00), the early-break warning, and the fund-below-cost warning (worth $475.00, paid $500.00).
    - **Nothing left behind:** a preview leaves no request, hold, GIC, ledger line, notice or broken GIC.
    - **Who may call:** kid B, a parent without the code, signed-out visitors and grants.
  - `npm test` (Vitest): **150 of 150 passed**. The 12 new tests cover the From/To rules, and amounts typed every way (good and bad).
  - `npm run test:e2e` (Playwright): **31 of 31 passed**.
    - **New `trade.spec.ts`**, as Sky (the test account):
      - a deposit request;
      - bad amounts, and one check after a pause;
      - buying a GIC;
      - the early-break warning in dollars, then breaking it;
      - a fund trade with its settle time, then "traded today";
      - a withdrawal with its 24-hour time.

      Each is checked against the database.
    - **`layout.spec.ts`:** Buy / Sell (opening, a GIC with its terms, and the break warning) at all six sizes, normal and 130% text.
  - `npm run timemachine`: **PASS, 14 of 14**. `npm run lint` is clean and `npm run build` succeeds.
- **ACCEPTANCE.md boxes:** none can be ticked yet (they need the live app). Buy / Sell's warnings, cap room and one-trade-a-day are now testable locally.
- **Dad's review of 2a (2026-10-03): "tested and looks good", with four changes, all done:**
  1. **GICs are tappable cards, not dropdown lines:**
     - In the From list her GICs are one choice: "🔒 One of your GICs", or "🔒 Your GIC" when she has just one.
     - **Which GIC?** then shows a card for each GIC: amount, term, rate and ready date (or "Ready today").
     - The cards are a radio group, so screen readers announce them as choices, and two GICs of the same size are easy to tell apart.
     - This fixes the cut-off From line on small phones with large text.
     - `dropdownPlaces()` in `moves.ts` has its own test.
  2. **SPEC:** all six graphs are version 1 (the phase 1 list, with "Remaining graphs" removed from version 2). BUILD-PLAN stage 7 item 2 lists all six.
  3. **Demo:** Sky buys $60 of the TSX three market days before the end. The demo's last three TSX closes then ease down 1.5% a day, under the 2% market-move note, so her TSX is worth less than she paid ($57.30 against $60.00 on 2026-10-03) and Buy / Sell shows the warning. Robin's TSX dips the same way. They're made-up prices, in the demo only.
  4. **Try-it address:** **http://127.0.0.1:5173/Big-Bucks/** everywhere. The demo now prints it.
- **Also changed:** the line under the amount for a fund sale now reads "You can sell up to {amount}, or all of it."
  - Before, it read "worth about $57.29" while the warning said $57.30.
  - The limit is her units' value rounded down, the database's own limit. Values shown elsewhere round to the nearest cent.
- **Tests after the review:**
  - `npm run test:db`: **690 of 690**.
  - `npm test`: **151 of 151** (1 new).
  - `npm run test:e2e`: **32 of 32**. New: selling a fund worth less than she paid, with the warning and summary in dollars against the database; she then goes back without selling. The GIC-break test now taps a card.
  - Lint is clean and the build succeeds.

- **Part 2b: notices, "How was this calculated?", "Something looks wrong?" and accessibility. Built, waiting for Dad's review.** Not committed yet. Part 2a is commit `ab6f3fc`, and its CI passed.
- **Migration `20261008000000_notices_questions.sql`** (new; reads only):
  - **`my_notices(account, limit, before_id)`:** her notices, newest first, each with its Alberta date (`on_day`, from `edmonton_local`) and whether it's new.
  - **`my_questions(account)`:** her questions with Dad's answers, the line each is about, and the asked and answered dates.
  - **Who can call them:** a kid sees only her own; a parent needs the authenticator code.
- **The notices list (`src/kid/notices/`)** uses `my_notices`, which fixes the known issue: no dates are worked out in the browser any more.
  - Opening the list marks its notices read, and the bell count drops. The **New** tags stay until she leaves.
  - A "Dad answered" notice links to **See your questions**.
  - **`albertaDate()` is removed** (with its 8 tests). The SPEC "Time and dates" rule now says the browser never turns a time into a date, and the "if Alberta's rule changes" checklist no longer mentions the browser.
- **History lines open (Home and "See all"):** each line is a button (`aria-expanded`) with a panel under it.
  - **How was this calculated?** shows the working the database wrote on the line when it posted. That covers savings interest, GIC interest, dividends, fund buys and sales, a GIC broken early, and a penalty. Nothing is worked out in the browser. A penalty's note moved from the line itself into this panel.
  - **Her questions about the line**, with Dad's answers.
  - **Something looks wrong?** calls `ask_question` with the line's ledger id.
    - A request line (waiting, declined or expired) has no ledger entry yet, so the question begins with `About "{line}, {amount}" on {date}: ` instead.
    - An empty question is refused on screen.
  - **"Your questions" on the "See all" page:** the whole thread stays in her history. It shares one list with the lines, so a new question shows in both places at once (a bug the tests caught).
- **Accessibility pass:**
  - **New checks in `layout.spec.ts` on every kid screen,** at 6 sizes with normal and 130% text:
    1. Every control has a name a screen reader can say.
    2. Text contrast is measured on the real page: 4.5:1, or 3:1 for large text. A deliberately pale test line was caught at 4.08:1, so the check works.
    3. Tap targets now include dropdowns, text boxes and the cards and checkboxes she taps.
  - **Screens now checked:** the kid login, Home, history, a history line opened with the question box, the GIC choice, the notices list, and Buy / Sell (three states).
  - **Result:** no problems found on any of them.
  - **Colours that differ in lightness, not just hue:** measured, and **two pairs are too close.** GIC pink and Dow blue differ by 1.19:1, and savings gold and Nasdaq-100 orange by 1.34:1. A proposal is waiting for Dad's decision (below); nothing has changed yet.
- **Tests (all run locally on 2026-10-03):**
  - `npm run test:db`: **707 of 707** (17 new in `notices_questions_test.sql`). They include:
    - dates either side of midnight on Nov 1, 2026;
    - paging, and "new" clearing once read;
    - questions with answers and dates;
    - who may call them.
  - `npm test`: **143 of 143**. That's 151 before, minus the 8 `albertaDate()` tests.
  - `npm run test:e2e`: **36 of 36**. New `transparency.spec.ts` (4 tests):
    - the notices list, against the database's dates, with marking read;
    - "How was this calculated?" against the line's working;
    - "Something looks wrong?", with Dad's answer arriving as a notice and in her questions;
    - asking about a waiting request.
  - Lint is clean and the build succeeds.
  - **Time machine not re-run:** part 2b only adds reads and screens, with no money logic. Its last run this session passed, 14 of 14.
- **For Dad to decide: option colours spread by lightness.** Same hues, with the lightness spread so every pair differs by at least 1.44:1, up from 1.19:1:

  | Option | Now | Proposed |
  |---|---|---|
  | Savings (gold) | `#E0A400` | `#E0A400` (same) |
  | Nasdaq-100 (orange) | `#F76B15` | `#F06008` (a little deeper) |
  | Dow Jones (blue) | `#2F80ED` | `#146DE4` (a little deeper) |
  | GICs (pink) | `#D6336C` | `#A82250` (deeper raspberry) |
  | TSX (teal) | `#0B6E69` | `#074945` (deep teal) |

  - **If he agrees:** a new migration for the fund colours, then `theme.css`, `colours.ts`, and a new test that every pair differs by at least 1.4:1.
  - **Before the graphs either way:** in 2c, each option will be named on the graphs too, so colour is never the only clue.
- **Dad to do by hand:** nothing. To try it, open **http://127.0.0.1:5173/Big-Bucks/** in Chrome and sign in as Sky. Then:
  - open the bell;
  - tap a history line (Home or **See all**);
  - tap **Something looks wrong?**.
- **Dad's review of 2b (2026-10-03): approved, with two changes, both done.**
  1. **Option colours spread by lightness** (migration `20261009010000_option_colours.sql`, `theme.css`, `colours.ts`):

     | Option | Was | Now |
     |---|---|---|
     | Savings | `#E0A400` | `#E0A400` (same) |
     | Nasdaq-100 | `#F76B15` | `#F06008` |
     | Dow Jones | `#2F80ED` | `#146DE4` |
     | GICs (fill and text) | `#D6336C` / `#B8255A` | `#A82250` |
     | TSX | `#0B6E69` | `#074945` |

     - **New test:** every pair of options differs by at least 1.4:1 (it was 1.19:1).
     - **Only the savings gold** still needs its outline.
  2. **Selling by typing the shown value** (migration `20261009000000_sell_shown_value.sql`; money logic, so known-answer tests came first and the time machine ran).
     - **The problem:** her units' value is shown to the nearest cent ($57.30). The engine refused anything above the exact value ($57.2866…), and its message quoted the value rounded down ($57.29).
     - **The rule now** (`sell_amount_is_all`): the shown value sells all of her units, and so does anything up to the exact value when that's a fraction of a cent higher. More is refused, quoting the shown value.
       - `request_trade` records such a sale as "sell all", holding every unit.
       - The preview adds a `sells_all` note.
       - Buy / Sell shows "Your TSX is worth about $57.30", the same as Home.
     - **Sell all at the same price pays at least the shown value,** because it's units × close, rounded up. For example, $57.1845 shown as $57.18 pays $57.19.
     - **The honest limit:** a sale settles at the next close, so if the price falls first, selling all pays less than was shown. A test proves this too: $57.18 shown, a close of $38.00, $55.44 paid.
     - **The rule is a little narrower than "up to the exact value rounded up":** with that, typing $100.01 on a holding worth exactly $100.00008 would have sold all, and an existing engine test rightly refuses that.
     - **SPEC "Stock funds"** records the rule, and MESSAGES §2 and §8 are updated.
  - **The time machine caught a gap in its own model,** not the database. The model treated a day's close as known from 3:30 pm, but the database (like production) gets it with the 4:30 pm nightly run. Comparing a sale with its value made the gap matter, so the model now has `knownClose()`, with its own test. Re-run result: **PASS, 14 of 14**, and 75 of 75 actions agreed.
- **Tests after the 2b review:**
  - `npm run test:db`: **728 of 728**. New in `sell_shown_value_test.sql` (21):
    - the shown value at two prices;
    - a cent under (a sale by amount) and over (refused);
    - proceeds at the same price;
    - a fall before the close;
    - the rule itself.
  - `npm test`: **146 of 146**: the lightness test, and the model's known close and the shown-value sale.
  - `npm run test:e2e`: **36 of 36**. The fund-sale test now also types the shown value and gets "sells all of it" and "Sell all of your TSX?".
  - `npm run timemachine`: **PASS, 14 of 14**.
  - Lint is clean and the build succeeds.
- **Part 2c, the six graphs: plan approved by Dad on 2026-10-03, not built yet. Build it next session.**
  - **Dad's answers:**
    1. **Growth %:** time-weighted. Each day's change ignores money moved in or out, so a deposit is never growth. "Money in vs money earned" already gives the simple view.
    2. **Layout:** one graph at a time, picked with tabs at the top (Total worth · Growth · Money in · Mix · GICs · Funds), on every screen size.
    3. **The $ / % switch:** only on growth by option and fund detail.
  - **Database:** one new migration, reads only, with known-answer tests first.
    - **`growth_by_option(account, from, to)`:**
      - Each day's time-weighted % gain for savings, GICs and each fund, plus the dollars earned (for $ / %).
      - GICs step up when they mature.
    - **`money_in_vs_earned(account)`:** each day's net deposits (deposits − withdrawals) and total worth.
    - **`my_mix(account)`:** savings, GICs and each fund, in whole percents that add up to exactly 100 (largest remainder, like Home).
    - **`gic_ladder(account)`:** each GIC from start to ready date, for the next 24 months.
    - **`fund_chart(account, fund, from)`:** the fund's daily closes, plus her buys and sells (date, price, amount).
    - **`market_notes(from, to)`:** the market-move notes in a range.
    - **Total worth over time:** uses the existing `daily_balances`, including the dots for money in and out.
  - **Screen (Graphs tab):**
    - **Recharts** (in the approved stack, about 150 KB), loaded only when Graphs opens, so the other screens stay fast.
    - **The graphs:**

      | Graph | Ranges | $ / % | Extras |
      |---|---|---|---|
      | Total worth over time (stacked area) | 1M / 3M / 1Y / All | $ | dots for deposits and withdrawals |
      | Growth by option (a line each) | 1M / 3M / 1Y / All | ✓ | dots |
      | Money in vs money earned | All | $ | the gap is what she earned |
      | My mix today (donut) | Now | % | |
      | GIC ladder (bars to each ready date) | Next 24 months | $ | |
      | Stock fund detail (price, her buys and sells marked) | 1M / 3M / 6M / since first purchase | ✓ | market-move notes |

    - **Every graph has:**
      - lines named on the graph itself (never colour alone);
      - one sentence on what it shows;
      - a **?** for key words;
      - **Show as a table** (every number readable without seeing the graph);
      - keyboard and screen-reader support;
      - a layout that fits from 360 px to desktop with large text.
    - **Wording:** in MESSAGES.md §10.
  - **Tests:**
    - **pgTAP** known answers for each function: a deposit isn't growth, the mix adds to 100, GIC growth steps up at maturity, and buy and sell points match the trades.
    - **Vitest:** ranges and data shaping.
    - **Playwright:** each graph against the database (the last total-worth point equals Home's), the ranges, the $ / % switch, the table view and the notes; plus the layout and accessibility checks on Graphs.
    - **Time machine:** a run before stopping.
  - **Then stop for Dad's review.** That ends stage 7: the full stage 7 entry, with the ACCEPTANCE.md boxes.

- **Part 2c, the six graphs: built and reviewed (2026-10-03).** Dad's review and the changes are at the end of this entry.
- **Migration `20261010000000_graphs.sql`** (new; reads only, no money rule changed):
  - **`graph_ranges(account)`:** today, her first day, where each range starts (1M, 3M, 6M, 1Y, All), each fund's first purchase, and the GIC ladder's end (today + 24 months). Total worth and growth never start before her first day; a fund's price goes further back.
  - **`growth_by_option(account, from, to)`:** each day's time-weighted growth for savings, GICs and each fund, the dollars earned, and the money moved in or out (for the dots). The rule, now in SPEC "Graphs & dashboards":
    - growth is interest for savings and GICs (a penalty counts as a loss), and for a fund its change in value plus the dividends it paid;
    - money moved in or out is never growth (a deposit, a buy, a GIC bought from savings, a matured GIC moving back);
    - each day is measured against the end of the day before (interest and dividends post at the start of a day; trades settle at the close, after the day's move); on an option's first day, against the money that came in;
    - a range starts at 0%.
  - **`money_in_vs_earned(account)`:** each day since her first: net deposits, total worth, and the gap (what her money earned).
  - **`my_mix(account)`:** savings, GICs and each fund she holds, in whole percents adding to exactly 100 (largest remainder, ties in screen order).
  - **`gic_ladder(account)`:** her active GICs and any matured one waiting for her choice ("ready"), soonest first.
  - **`fund_chart(account, fund, from)`:** the fund's closes (each with its % change since the range's first close), her buys and sells (day, price, units, money), the fund's market-move notes, her growth in the range (the same measure as the growth graph) and what she holds now (Home's "since first purchase" figures).
  - **Glossary:** two new words, **Growth** and **Money earned** (in `docs/GLOSSARY.md` for review).
  - **Who can call them:** a kid sees only her own account; a parent needs the authenticator code; signed-out visitors can't.
  - **Changed from the plan:** the separate `market_notes(from, to)` became part of `fund_chart` (the notes are only shown there), and `graph_ranges` was added so the app never works out a range's start date itself.
- **Screen `src/kid/graphs/`** (the Graphs tab):
  - **`Graphs.tsx`:** six tabs at the top (three across on phones, six from 720 px; arrow keys, Home and End move between them). One graph at a time.

    | Graph | Ranges | $ / % | Drawn as |
    |---|---|---|---|
    | Total worth over time | 1M / 3M / 1Y / All (3M first) | $ | stacked areas, with dots on days money came in (filled) or went out (hollow) |
    | Growth by option | 1M / 3M / 1Y / All | ✓ (% first) | a line each, with the same dots on the line the money moved |
    | Money in vs money earned | All | $ | total worth over money in (a step line), with a sentence on what she's earned |
    | My mix today | Now | % | a donut, with each option's % and dollars |
    | GIC ladder | next 24 months | $ | a bar per GIC from today to its ready date (gold when ready now) |
    | Stock fund detail | 1M / 3M / 6M / since first buy | ✓ ($ first) | the unit price, ▲ her buys, ▼ her sells, ◆ big market days, her return, the trades and notes listed |

  - **Every graph has:** one sentence on what it shows; "Words to know" with each word beside its **?**; a key naming every colour with today's figure; a tooltip; **Show as a table** (newest day first; on narrow screens each row becomes a small card of "label: value" lines, so nothing scrolls sideways).
  - **Never colour alone:** names in the key and tooltips, line patterns (GICs dashed, TSX long-dashed), and the savings gold always has its dark outline (as a 2-tone line, an outlined area, or an outlined slice).
  - **Recharts** is loaded only when Graphs opens: its own 415 KB file (`Graphs-….js`); the other screens' file didn't grow.
  - **`graphData.ts`:** reshaping only (no money arithmetic or date working). Percents keep the database's two decimals ("+19.90%", not "+19.9%").
  - **`graphText.ts`:** all the words, in **`docs/MESSAGES.md` §10**.
- **Demo:** the Nasdaq-100 now jumps 3% about 15 market days before the end (and stays up), so a market-move note shows on the fund graph (Sep 14 in today's demo). Made-up prices, in the demo only.
- **Found and fixed while trying it in the browser:**
  - "+19.9%" now reads "+19.90%" (JSON drops the trailing zero).
  - A dotted Nasdaq-100 line looked fuzzy on a bumpy line; funds are solid now, with the TSX long-dashed.
  - Two **?** side by side didn't say which word each explained; each word now sits beside its **?**.
  - A screen reader read the mix key as "Savings49%"; there's a space now.
- **SPEC:** "Graphs & dashboards" records the growth rule.
- **Tests (all run locally on 2026-10-03):**
  - `npm run test:db` (pgTAP): **769 of 769**, after `supabase db reset`. That's 728 before plus 41 new in **`graphs_test.sql`**:
    - **A deposit isn't growth:** in a month with a deposit, a GIC, two fund buys, a dividend and a sale, savings grew 0.00%.
    - **The Dow, worked by hand:** +10%, a second buy (not growth), −10%, a $4.95 dividend, then a sale-day rise: 1.10 × 0.90 × 1.0111… × 1.0101… = **+1.11%**, while **−$15.05** was earned (the bigger second buy caught the drop). A range from Oct 7 starts at 0% and reads −10.00%, then −9.00%.
    - **GICs step up at maturity** (+$0.21, 0.21%), and moving the money to savings is a flow, not a loss. **Savings:** $0.89 of interest on $884.95 is +0.10%.
    - **The dots:** every flow in and out of savings and the Dow, on the right days.
    - **Money in vs earned:** known answers on four days, the last point equals `account_balances` (Home's total), and what she earned equals the growth graph's dollars added up.
    - **The mix:** 24.99%, 49.98% and 25.04% become 25, 50 and 25, adding to 100.
    - **The ladder:** a matured GIC shows as ready, then leaves once moved; two GICs soonest first, with $3.38 and $12.00 interest.
    - **The fund chart:** her three trades, closes with their %, the two market-move notes, her range growth (the growth graph's), what she holds, an unknown fund refused.
    - **Who may call:** kid B can't read kid A through any of the six; a parent needs the code; signed-out visitors can't.
    - `kid_home_test.sql`'s glossary count is now 54 (52 plus the two new words).
  - `npm test` (Vitest): **161 of 161** (15 new in `graphData.test.ts`: ranges, row shaping, the ladder bars, price and percent formats, and the wording).
  - `npm run test:e2e` (Playwright): **41 of 41**. New `graphs.spec.ts` (5 tests, as Robin, each against the database): total worth (the last point equals Home's total, the 1M and All ranges, the table and a money-in day); growth (each option's % and then $ against `growth_by_option`, and the table); money in vs earned, the mix (adds to 100) and the ladder; the Nasdaq-100 detail (her trades, the market-move note, % in the table, "since your first buy"); and the tabs from the keyboard. `layout.spec.ts` now checks all six graphs, the growth table open and a fund with its note, at all six sizes with normal and 130% text: no problems. The graphs tests only read, so they run first with the layout checks, before other tests change the demo.
  - `npm run timemachine`: **PASS, 14 of 14** (75 of 75 actions agreed; graph history matched every day). No money logic changed in 2c; it was run as planned.
  - `npm run lint` is clean and `npm run build` succeeds.
- **ACCEPTANCE.md boxes:** none can be ticked yet (they need the live app). Now visible locally: "The standard note appears on a day a fund moves more than 2%" shows on the fund graph.
- **For Dad to look at in the review:**
  1. **Two returns can point different ways.** In the hand-worked example, the Dow's growth is +1.11% while she lost $15.05: she put more in just before the drop. Time-weighted % (Dad's choice) measures the fund; dollars measure her timing. The fund graph shows both in one line ("Your Dow Jones in this time: −$15.05 (+1.11%)"). It's honest, and maybe a good talking point, but it could confuse. Options: keep it; show only the one matching the $ / % switch; or add a sentence when they differ.
  2. **Money in vs money earned starts at $0,** so a small gap (Robin's $21.64) is a thin sliver. Starting the scale higher would make the gap look bigger than it is, so I kept $0. Say if you'd rather zoom in.
  3. **The colour checker** (the chart skill's palette validator) passes the options for colour-blind separation, but flags the deep TSX teal as "reads grey" and too dark for its band. That's the colour you chose for lightness spread in 2b; the names, the long-dashed TSX line and the tables cover it. No change unless you want one.
  4. **Savings interest steps once a month** on the growth graph (it posts on the 1st), so savings isn't perfectly smooth. Showing daily accruals would make it smooth but would show interest that isn't hers yet.
- **Dad to do by hand:** nothing. To try it: `npm run demo`, then open **http://127.0.0.1:5173/Big-Bucks/** in Chrome, sign in as Robin or Sky, and tap **Graphs**. On **Funds**, pick **Nasdaq-100** to see a market-move note.
- **Dad's review of 2c (2026-10-03): approved, with these changes, all done:**
  1. **% and $ on the fund graph:** both kept, labelled apart: **The fund's change while you had it** (time-weighted %) and **Your money's change** (dollars). When they point opposite ways, one plain sentence explains it's timing (she had more money in on the down days, or the up days). "Since I bought" shows **Worth now**, **You paid** and **Your money's change**. The whole-fund line now reads "Over the whole time shown, the {fund} fund went up {percent}." Wording in MESSAGES §10.
  2. **Money in vs money earned:** the scale still starts at $0; **Money earned so far** and the amount (like **+$21.64**) now sit above the graph in big text, with a shorter sentence under it so the number isn't said twice.
  3. **TSX teal:** kept as `#074945` (Dad's choice).
  4. **Savings steps:** kept; the growth graph now says "Savings interest arrives on the 1st of each month, so the savings line steps up a little then." when she has savings.
  - **The made-up Nasdaq-100 jump is demo-only:** it's made in `scripts/local/demo.ts` at run time and written straight into the local database. No migration or seed file inserts any price (only the price job, stage 4, will write prices in production). The demo refuses to run unless the API is `http://127.0.0.1:54321`, the database is the local one (port 54322) and it says `is_local_dev = true`, a setting only the local seed file adds (`supabase db push` doesn't run seeds).
  - **Tests after the review:** Vitest has 16 graph tests (the labels, both "why" sentences, no sentence when they agree or one is zero, the whole-fund line and the new note). The Playwright graphs tests now check the big amount and its note, both fund labels against `fund_chart`, and "Since your first buy" showing what she paid. Final results are in the stage 7 entry above.

### Alberta time-zone fix, local only (2026-10-03)

- **Why:** Alberta stays on UTC−6 all year from November 1, 2026 (Official Time Act). The local Postgres still has the old rule and would turn Alberta to UTC−7 on Nov 1. Production's may do the same. Details are under stage 7 part 1 below.
- **Decisions Dad made:**
  1. The glossary and spec wording for the market close (below).
  2. The nightly run moves to **4:30 pm Alberta time, all year**. That's 90 minutes after the latest close (3:00 pm in winter).
  3. SPEC "Build decisions" now says: if Alberta's rule ever changes again, write a new migration to the pinned rule, then do a time machine run.
- **Built:**
  - **`20261006000000_alberta_time.sql`** (new; no committed migration was edited):
    - **The pinned rule:** `edmonton_local(moment)` and `edmonton_at(clock time)`. From 2026‑03‑08 09:00 UTC on, Alberta is UTC−6, worked out with plain arithmetic. Earlier moments use the server's history.
    - **Recreated functions:** `app_now`, `app_today`, `edmonton_start`, `fmt_moment`, `request_trade`, `send_rate_notices`, `run_daily`, `fund_return`, `reconcile_account` and `my_activity`, copied from their latest versions. Only the time-zone conversion changed.
    - **Closes stay in Toronto time:** 4:00 pm, or the early-close time. In Alberta a close is now **2:00 pm** (early: 11:00 am) from the second Sunday in March to the first Sunday in November, and **3:00 pm** (early: 12:00 pm) the rest of the year. Messages such as "settles Nov 2 at 3:00 pm" follow automatically.
    - **Glossary "Market close":** "The end of the stock market's day, at 4:00 pm in Toronto. In Alberta that's 2:00 pm from March to early November, and 3:00 pm the rest of the year. …"
    - **`check_time_rules()`:** the production check (see "Dad to do by hand"). It gives 20 known answers plus one information-only row about the server's own time-zone data. Only the database owner can run it.
  - **Browser:** the notices list no longer uses the phone's time-zone data. `albertaDate()` in `src/lib/format.ts` applies the same pinned rule.
  - **Time machine:**
    - **The reference model** now has its own Toronto clock-change rule and Alberta's UTC−6. Closes are the Toronto close converted, written separately from the database code.
    - **4:30 pm run:** the run happens at `NIGHTLY_RUN` = 4:30 pm. `jobs:local` and the demo now use 4:30 pm too.
    - **New scenario trades:** at 2:30 pm on the weekdays either side of Nov 7, 2027 and Mar 12, 2028.
    - **Early closes:** these settle at 12:00 pm in winter.
    - **Moved to 5:00 pm:** steps that must come after the nightly run.
  - **Docs:**
    - SPEC: nightly job, settlement, day-count and Build decisions (time and dates).
    - GLOSSARY.md.
    - BUILD-PLAN: stage 4's cron window, the new check step and the stage 7 wording.
    - ACCEPTANCE: two new boxes.
- **Tests:**
  - `supabase test db`: **634 of 634 passed**.
    - **New `alberta_time_test.sql`** (45):
      - the pinned rule either side of Nov 1, 2026 and the 2026 history;
      - the clock override across Nov 1;
      - closes on both sides of each Toronto clock change;
      - 2:30 pm settlement in summer and winter;
      - one trade per fund per Alberta day at midnight in winter;
      - activity dates at New Year;
      - `check_time_rules()`;
      - a guard that fails if any other function or view names `America/Edmonton`.
    - **Changed known answers:**
      - Winter noon is 18:00 UTC.
      - Winter closes are an hour later than before (3:00 pm, and 12:00 pm for early closes).
      - The early-close "after" request moved from 11:30 am to 12:30 pm.
      - Tests that run the nightly jobs now set the clock to 4:30 pm.
  - `npm test` (Vitest): **138 of 138 passed**. New tests cover the model's clock rules, its closes either side of each clock change, and `albertaDate()`.
  - `npm run test:e2e` (Playwright): **25 of 25 passed**.
  - `npm run timemachine`: **PASS, 14 of 14**. 75 of 75 actions agreed with the model, including the 4 new trades either side of the clock changes. 367 nightly reconciles found no problems. The report is regenerated in `docs/TIMEMACHINE-REPORT.md`.
  - `npm run lint` is clean and `npm run build` succeeds.
- **ACCEPTANCE.md boxes now testable:** none can be ticked yet (live). Two new boxes were added: settlement times in summer and winter, and `check_time_rules()` on production.
- **Known issues:**
  - The notices list still reads a timestamp from a table. Stage 7 part 2 should take its dates from the database, like Home does.
  - Toronto times still use the server's `America/Toronto` data. Its rules haven't changed since 2007, and `check_time_rules()` confirms them.
- **Dad to do by hand:**
  - Nothing now.
  - **At stage 4**, right after pushing migrations to production:
    1. In the Supabase Dashboard, open **SQL Editor**.
    2. Run `select * from public.check_time_rules();`.
    3. Every row should show ok = **true**, except the last, information-only row (ok is empty), which only says whether production's own time-zone data is up to date. Any **false** row means stop and tell Claude.

### Stage 7, part 1 — Kid Home and the GIC choice, local only (2026-10-03)

- **The plan Dad approved:** Stage 7 runs in two parts. Part 1 is Home, including the GIC choice flow and the full history page because Home links to both, and then a stop for Dad's review. Part 2 covers everything else.
- **New standing rule in CLAUDE.md** ("Screens and layout"):
  - Every screen, kid or parent, must work from 360 px phones to desktop, portrait and landscape, foldables included, with Android's large text on.
  - Nothing may be cut off or overlap.
  - Each stage tests at small phone, tablet and desktop sizes.
- **Decisions Dad made:**
  1. **Option colours:**
     - Savings is gold `#E0A400` and GICs are pink `#D6336C`. Gold is for fills and bars only, never text on white.
     - Every colour pair must meet contrast rules.
  2. **Funds on Home:** all three funds show, with "You don't own any yet" on the ones she doesn't hold.
  3. **Up and down days:**
     - ▲ or ▼ with words, in calm colours, never red.
     - A down day must be as clear as an up day.
     - The daily change gets a **?** saying markets go up and down and one day doesn't matter much.
  4. **The GIC choice screen** says plainly what happens if she doesn't choose by the date, in the maturity notice's own words.
  5. **After the review:** Home approved with no changes.
- **Built:**
  - **Migration `supabase/migrations/20261005000000_kid_home.sql`.** Read functions; a kid can only ask about her own account, and a parent needs the authenticator code.
    - **`fund_overview(account)`:** each fund's name and colour, her units, value, cost and gain, and the latest and previous closes.
      - **Daily change:** the fund's % change between its two latest closes up to today.
      - **Her mix:** whole percents, using the largest-remainder method, so they always add up to exactly 100.
      - **Sparkline:** the last 30 closes.
    - **`my_activity(account, limit, before)`:** her history, newest first, for Home and "See all".
      - **One line per event:** the two ledger rows of a move are grouped by their shared posting key.
      - **Requests included:** pending, declined (with Dad's reason) and expired requests are listed too.
      - **Dates and paging:** each line carries its Edmonton date (`on_day`), worked out by the database. Paging continues after a given line.
    - **`current_rates()`:** today's savings and GIC rates. A special wins inside its dates, and any announced change shows with its date.
    - **`mark_notices_read(ids)`:**
      - A kid marks only her own notices as read.
      - The first time she read one is kept.
      - Dad can't mark them, because his dashboard shows whether she has read them.
    - **The "Daily change" glossary text** is reworded as Dad asked. `docs/GLOSSARY.md` is updated to match.
  - **Home** (`src/kid/home/`):
    - **Order on the page:** total worth first, then the banner, then the savings, GICs and funds cards, then recent activity.
    - **Banner:** a "Your GIC grew!" card for a waiting GIC, plus the newest unread notice with **Got it**. GIC "ready" notices aren't repeated, because the waiting GIC has its own card.
    - **Savings card:** on hold and free to use (while a request is holding money), today's rate, and any announced change.
    - **GICs card:** each GIC with its locked rate, a progress bar, its ready date and what it earns by then. A matured one shows **Choose**.
    - **Funds card:** the mix bar and legend, and all three funds' last market day with ▲, ▼ or ● and a 30-day sparkline.
    - **Recent activity:** the last 5 lines and **See all**.
    - **"Updating…"** replaces every amount while the nightly check is fixing something.
    - **Layout:** one column on phones and two from 840 px, capped at 1100 px wide. Sizes are in rem so large text scales.
  - **GIC choice** (`/kid/gic/:id`):
    - She chooses **Keep it growing**, **Try a different length** or **Move it to savings**.
    - She sees the deadline and what happens without a choice.
    - A summary comes before **Yes, do it**, including what the new GIC will earn, worked out by the database's `gic_interest_cents`.
    - Then `choose_maturity` runs, and that GIC's maturity notice is marked read.
  - **History** (`/kid/history`): her whole history, 30 lines at a time, with **Show more**.
  - **Colours** (`src/lib/colours.ts`, with the tokens in `theme.css`):
    - Every text and shape pair is checked against WCAG 2.2 AA.
    - Gold and the existing Nasdaq-100 orange are too light to stand out on white (2.2 and 2.97 : 1), so every coloured shape gets a dark outline (`--bb-outline`).
    - GIC pink text uses `#B8255A`, because `#D6336C` falls just short on the page background.
    - Up `#15693D` and down `#6A4C9C` are equally strong, both about 6.7 : 1.
    - The total-worth panel's gradient fades to a deeper purple, so the gold tagline keeps its contrast.
  - **Display formats** (`src/lib/format.ts`):
    - Rates, dates and GIC terms match the database's own formats exactly: "2.5%", "Oct 7", "1-year".
    - The browser never converts times into dates; every date comes from the database.
  - **The ? on purple:** a light version (`<Explain light>`).
  - **Demo:**
    - The demo kids have read their notices from more than 3 days ago, so the banner looks realistic.
    - The second rate-cut note no longer repeats the engine's own tip.
  - **Tests:**
    - Test files are type-checked with Node's types (`tsconfig.test.json`); the app itself is not.
    - The end-to-end tests now run in two Playwright projects. The `layout` project runs first, while Robin's GIC is still waiting for her choice, and the rest run after it.
  - **Wording:** all new kid-facing wording is in **`docs/MESSAGES.md` §7**.
- **Tests (all run locally on 2026-10-03):**
  - `npm run test:db` (pgTAP): **589 of 589 passed**, in 15 files, after `supabase db reset`. That's the 547 earlier tests plus 42 new ones in `kid_home_test.sql`:
    - each fund's units, value, daily change, mix (57 / 32 / 11 from 56.47 / 32.40 / 11.13) and sparkline;
    - a kid with no funds still sees all three funds;
    - only closes up to today count;
    - history lines with their amounts, terms, rates, units and prices, and paging with nothing repeated or missed;
    - isolation: kid B and a parent without the code are refused;
    - rates with a special and an announced change;
    - marking notices read, own notices only;
    - grants;
    - the glossary text.
  - `npm test` (Vitest): **126 of 126 passed**. New: contrast for every colour pair, plus the stylesheet scan for gold text; display formats; history wording.
  - `npm run test:e2e` (Playwright): **25 of 25 passed**.
    - **New in `home.spec.ts`:**
      - Home matches the database to the cent;
      - **Got it** marks a notice read;
      - **See all**;
      - renewing Robin's GIC from start to finish, with the deadline wording, the summary and the database result.
    - **New in `layout.spec.ts`:** Home, history and the GIC choice are checked at 360×780, 412×915 (Galaxy A17), 673×841 (unfolded foldable), 800×1280 and 1280×800 (tablet), and 1440×900 (desktop), each with normal and 130% text.
      - It fails if the page scrolls sideways, anything sticks out or is cut off, side-by-side items overlap, or a button is under 44 px.
      - It saves 36 full-page screenshots to `test-results/layout/`.
  - `npm run timemachine`: **PASS, 14 of 14**. `npm run lint` is clean, and `npm run build` succeeds.
- **Next task, before part 2: the Alberta time-zone change.**
  - **What changed:** Alberta's Official Time Act (passed June 18, 2026) keeps the province on UTC−6 all year from **November 1, 2026**; clocks no longer go back. IANA time-zone data 2026c (July 8, 2026) changed `America/Edmonton` to match.
  - **Found by:** the new date tests. Node (tzdata 2026c) already shows Edmonton as UTC−6 in winter, but the local Postgres (17.11) still switches to UTC−7 on Nov 1, 2026. Production's Postgres may lag the same way.
  - **What would go wrong from Nov 1:**
    - `app_today()` and `app_now()` would start Edmonton's day an hour off.
    - The 4:00 pm Eastern market close is 3:00 pm Alberta time in winter, not 2:00 pm, which affects the "settles at the 2 pm close" wording and the nightly schedule (3:30 pm) for stage 4.
    - The time machine's independent model assumes the old clock changes.
    - The browser and the database could disagree about which day a time falls on.
  - **Already safe:** settlement times are worked out in Eastern time, so which close a trade settles at is still right. Home takes every date from the database.
  - **Recommended fix** (a short task of its own):
    1. Pin the app's own time rule in the database rather than trusting each server's time-zone data.
    2. Update the reference model and the clock tests, and add known-answer tests across Nov 1, 2026.
    3. Review every message that says "2 pm", and stage 4's cron window.
    4. Re-run the time machine.
- **Left for part 2:**
  1. **Graphs:** total worth over time (stacked area) and growth by option, with 1M / 3M / 1Y / All, a $ / % switch, dots for deposits and withdrawals, and the market-move notes. Recharts is added here.
  2. **Buy / Sell:**
     - from and to choices, always through savings;
     - the amount, with the available balance and cap room;
     - every spec warning: the early-break loss in dollars, a fund worth less than she paid, over the available balance, one trade per fund per day, and when it settles;
     - a confirmation summary.
  3. **Transparency:** "How was this calculated?" on interest, dividend and penalty lines (the working is already in each line's note), and "Something looks wrong?" on any line, starting a question thread.
  4. **The notices list:** reading marks them read.
  5. **Accessibility pass** across all kid screens.
  6. **Playwright tests:** a deposit request, buying a GIC, the early-break warning, a trade request and sending a question. The layout test gets extended to the new screens.
  7. **PROGRESS.md** with the full stage 7 entry and the ACCEPTANCE.md boxes.
- **Known issues and notes:**
  - **Full-page screenshots** show the fixed bottom tabs part-way down the page. That's how such captures work; on a device the tabs stay at the bottom.
  - **Fund names** for history lines are also listed in `activityText.ts` (`FUND_NAMES`). They match the `funds` table; if a fund is ever renamed, change both.
  - **The end-to-end tests reload the demo** (new PINs). Run `npm run demo` for a clean set afterwards.
- **Dad to do by hand:** nothing. Optional: review the new wording in **`docs/MESSAGES.md` §7**.

### Stage 6 — Logins, the installable app and the app shell, local only (2026-10-03)

- **Decisions Dad made:**
  1. **Build order is now screens first:** stages 6 → 7 → 8 run against the local database only, then 4 → 5, then the solo beta. Recorded in `docs/BUILD-PLAN.md` ("Build order") and the status above. Deploying, installing on the phone and creating real accounts all move to after stage 4.
  2. **Demo kids:** Robin is a regular account and Sky is a test account (`is_test`), like the time machine. So the parent dashboard shows both the liability total and the test-accounts list.
  3. **The end-to-end tests may reload the demo,** but Claude says so each time, because it signs you out and changes the demo PINs.
  4. **`npm run jobs:local`** was added: synthetic closes, then the nightly job and reconcile, for today.
  5. **The kid login remembers the last username on the device,** with a "Not you?" link to switch.
- **Built:**
  - **Migration `supabase/migrations/20261004000000_logins.sql`.** Four functions, all server only (service role). They're not callable from the app.
    - **`create_kid_account(user, username, display name, is_test)`:** creates her account and profile.
    - **`create_parent_profile(user, username, display name)`:** creates the parent's profile.
    - **`login_precheck(username)`:** says whether it's a kid, gives her hidden email, and reports any lock.
    - **`record_login_attempt(username, succeeded)`:** records the try and applies the lockout.
    - **The lockout:**
      - 5 wrong PINs in a row lock the username for 15 minutes.
      - A right PIN resets the count, and so does the end of a lock.
      - While locked, nothing is checked or recorded, even a right PIN.
      - Each lock raises one `lockout` alert. It fails the health check, so GitHub will email you once stage 4's check runs. A test account's alert is quiet.
      - Unknown usernames and the parent's username lock the same way. Usernames ignore capitals and spaces and are cut to 40 characters.
  - **`supabase/config.toml` (local settings):**
    - public sign-up is off;
    - authenticator-app MFA (TOTP) is on;
    - `kid-login` runs without a signed-in user;
    - the local sign-in rate limit is raised to 300 per 5 minutes, because every kid login shares the function's address.
    - The email provider must stay on: in Supabase, its "sign-up" switch also turns off email logins. Production gets the same settings in stage 4's runbook.
  - **Edge Function `supabase/functions/kid-login`:**
    1. Checks the username and lock (`login_precheck`).
    2. Tries the PIN as her Supabase password.
    3. Records the try (`record_login_attempt`).
    4. Returns a normal Supabase session.
    - A wrong PIN, an unknown username and the parent's username all get the same answer. An Auth outage isn't counted against her.
  - **The app** (one new dependency, `@supabase/supabase-js`):
    - **Kid login** (`src/pages/KidLogin.tsx`):
      - Asks for her username once, then shows a big PIN pad with 76 px keys. It submits by itself at the 6th digit.
      - Remembers her username and name on the device (never the PIN), so she sees "Hi, Robin!" and only enters her PIN. "Not you?" forgets it.
      - Kind messages; the wording is in `docs/MESSAGES.md` §6.
    - **Parent login:**
      - Email and password, then the authenticator code.
      - The first sign-in sets the authenticator up: a QR code, a typeable key, then a code to confirm.
    - **Route guards** (`src/App.tsx`):
      - Parent screens need a parent with the code done (aal2).
      - A kid session is always sent back to her Home, even from the parent login page.
      - A parent without the code is sent to the code step.
    - **Kid shell:**
      - Bottom tabs Home, Graphs and Buy / Sell, plus Wish List only when `feature:wishlist` is on for her. The demo turns it on for test accounts, so Sky sees it and Robin doesn't.
      - A notifications bell with the unread count, and a read-only notices list.
      - **Home** shows her total worth, with the **?** and "Updating…". The other screens are placeholders for stage 7.
    - **Shared pieces:**
      - **`<Explain term>`:** the **?** button and card, reading the glossary from the database.
      - **`<Updating>`:** the "Updating…" state.
      - **The "You're offline" screen:** shown whenever the phone is offline, and data is never cached.
      - **`formatCents()`:** in `src/lib/money.ts`, using whole-number maths only. It refuses fractions and unsafe numbers.
    - **Parent shell:** its own header and tabs. The Dashboard lists each kid's total worth, with test accounts marked. Settings is a placeholder for stage 8.
    - **PWA:** the manifest already had the name, theme colour #5B3FD1 and icons (maskable included). A test now checks it.
  - **Local-only scripts** (`scripts/local/`). All refuse anything but the local Supabase: the API must be `127.0.0.1:54321`, plus the time machine's database guard.
    - **`npm run demo`:**
      - Resets the local database.
      - Creates "Dad", Robin and Sky with real logins. The PINs and the password are random on every run.
      - Walks 92 days ending yesterday evening, with the time machine's price generator and clock. Every action goes through the real kid and parent functions, with `run_daily` and `reconcile` each day at 3:30 pm. It stops on any reconcile problem or alert.
      - Clears the clock override, sets up the parent's authenticator, writes `.env.local`, and prints the logins. They're also saved to `.demo-logins.local`, which is gitignored.
      - **The demo history includes:**
        - deposits approved, one declined with a reason, and a withdrawal approved after 24 hours;
        - a GIC renewed, then moved to savings;
        - a 1-month GIC that matured 2 days ago and is waiting for Robin's choice;
        - 6-month GICs;
        - buys in all three funds, a partial sale and a sell-all;
        - monthly interest, and dividends on Oct 1;
        - a savings-rate cut, plus another announced for next week;
        - a question Dad answered;
        - a pending deposit, and a pending withdrawal from last night with its 24-hour wait running.
    - **`npm run demo:code`:** prints the demo parent's current authenticator code.
    - **`npm run jobs:local`:** tonight's run by hand. It adds synthetic closes, then runs `run_daily` and reconcile, through today after 3:30 pm Edmonton time or through yesterday before then.
    - **`npm run setup-account`:** asks for the role, display name and username, then a hidden PIN typed twice (or email and password for a parent), and whether it's a test account. Nothing is written to the repo.
    - **`npm run env:local`:** points the app at the local Supabase.
    - The demo and `jobs:local` share the nightly step (`scripts/local/nightly.ts`). The time machine itself is unchanged.
- **Tests (all run locally on 2026-10-03):**
  - `npm run test:db` (pgTAP): **547 of 547 passed**, in 14 files, after `supabase db reset`. That's the 502 earlier tests plus 45 new ones in `logins_test.sql`:
    - who may call the four functions;
    - creating accounts, with duplicates and bad usernames refused;
    - the lookup;
    - the lockout to the minute: 4 failures don't lock; the 5th does; the right PIN is refused while locked and nothing is recorded; 15 minutes later it unlocks and the count starts again; a success resets the count;
    - the alert wording, and a quiet alert for a test kid;
    - unknown and parent usernames;
    - odd input.
  - **Mutation check:** I changed the lockout to 6 tries in the live local database. 12 tests failed. Then I rebuilt the database from empty.
  - `npm test` (Vitest): **58 of 58 passed**:
    - `formatCents` (22);
    - authenticator codes against the RFC 6238 test vectors (9);
    - the local-only guard and synthetic closes (10);
    - the 17 reference-model tests. The old placeholder-screen test went with the placeholder screen.
  - `npm run test:e2e` (Playwright, Pixel 7, production build against the local Supabase): **15 of 15 passed**, twice in a row:
    - **App:**
      - a signed-out visit starts at the kid login;
      - deep links work;
      - the offline screen appears and goes away;
      - the manifest is installable.
    - **Kids:**
      - Robin signs in and sees Home, the tabs, the bell and the **?**;
      - Sky sees the Wish List tab;
      - the remembered username, and "Not you?";
      - a wrong PIN gets a kind message;
      - **5 wrong PINs lock**, even for the right PIN;
      - **a kid can't reach `/parent`, `/parent/settings`, `/parent/mfa` or `/parent/login`**;
      - the PIN door refuses the parent's username;
      - signing out on one device leaves her other devices signed in.
    - **Parents:**
      - **a new parent's first-time authenticator setup** (a wrong code refused, then the dashboard);
      - the demo parent signs in with the code;
      - **a parent without the code is blocked on screen and in the database:** `liability_total` and `approve_request` are refused (403), and accounts and alerts come back empty.
  - `npm run timemachine`: **PASS, 14 of 14**.
  - `npm run lint` is clean, and `npm run build` succeeds.
  - **Safety:** `npm run demo` and `npm run jobs:local` pointed at a hosted Supabase address both refused before touching anything.
- **ACCEPTANCE.md boxes now testable:**
  - **Proven locally, and live once stage 4 sets up production:**
    - "Each girl logs in with her username and PIN".
    - "Five wrong PINs lock the login for 15 minutes and alert Dad". The alert is in `alerts` and fails `health_check()`. The email itself comes with stage 4's GitHub check.
    - "Dad's login requires the second factor".
  - **"Security tests pass…":** now also proven through real logins (the kid and no-code parent tests above).
- **Known issues and notes for later stages:**
  - **Stage 4 (production):**
    - **Auth settings, in the runbook:**
      - turn off "Allow new users to sign up";
      - keep the Email provider on;
      - turn on TOTP MFA;
      - deploy `kid-login` with `--no-verify-jwt`;
      - review the sign-in rate limit (300 is a local-only value).
    - **Then:** deploy to GitHub Pages with the production URL and anon key; widen `npm run setup-account`'s guard to production on purpose; install on your phone; create the real accounts.
  - **Stage 7:**
    - The notices list is read-only, so marking notices as read still needs its small kid function.
    - Home, Graphs and Buy / Sell are placeholders.
    - `useKidSummary` already loads total worth, "Updating…", the Wish List switch and the unread count.
  - **Stage 8:**
    - The dashboard placeholder lists each kid's total worth.
    - Lockout alerts (kind `lockout`) need to appear in the alert list with an Acknowledge button.
  - **The end-to-end tests add two throwaway logins:**
    - "Lockout Test", a test kid;
    - "New Parent", a parent with no data of its own.
    - Run `npm run demo` for a clean set.
  - **The database tests expect an empty database** (as in stage 3). After the demo, run `npm run db:reset` before `npm run test:db`.
  - **The parent and a kid share one sign-in per browser.** On one computer, use a normal Chrome window for a kid and an Incognito window for the parent. On the phones this won't matter: the kid uses Chrome and you use another browser, as planned.
  - **The guard's refusal message** says "the time machine only runs against the local database" even when it comes from the demo, because they share the guard.
- **After the first review (Dad's changes):**
  - **`npm run dev` listens on `127.0.0.1`**, port 5173, and `vite preview` on `127.0.0.1:4173` (`vite.config.ts`). On Dad's computer Chrome forces https for "localhost" (HSTS), so the app is opened at **http://127.0.0.1:5173/Big-Bucks/**. Playwright uses `127.0.0.1` too.
  - **The girls' devices** (now in the status at the top): a Samsung Galaxy A17 phone and Samsung Galaxy tablets.
    - **Stage 7 onwards:** each screen must be checked at phone size and at tablet size in both orientations.
    - **The Stage 6 shell:** it already stretches to any width. On a tablet, the bottom tabs span the full width and the cards fill the screen.
    - **Stage 7:** it should cap the content width (or use two columns) on tablets, and add tablet sizes to the Playwright projects.
  - **Sign-out now affects this device only.** The full test run found it: Supabase's sign-out ends every session by default, so a girl signing out on her tablet would also have been signed out on her phone. A new test covers it.
- **Dad to do by hand:** nothing required. Optional: review the new wording in **`docs/MESSAGES.md` §6**.
- **Try it in Chrome at phone size:**
  1. Make sure Docker Desktop is running. If the local Supabase isn't up, run `npm run db:start`.
  2. Run `npm run demo` if you need fresh logins. It prints them, and they're also saved in `.demo-logins.local`, which isn't committed.
  3. Run `npm run dev`, then open **http://127.0.0.1:5173/Big-Bucks/** in Chrome.
  4. Press **F12**, then **Ctrl+Shift+M** (device toolbar). In the **Dimensions** menu, choose **Pixel 7**, or add the Galaxy sizes with **Edit…**.
  5. **As a kid:** type `demo_robin`, tap **Next**, then tap her PIN. Try the **?** and the bell, then **Sign out**: next time it's "Hi, Robin!" with the PIN pad only.
  6. **As the test kid:** tap **Not you?** and sign in as `demo_sky`. She also has the **Wish List** tab.
  7. **As the parent:** open an Incognito window (**Ctrl+Shift+N**), turn on the device toolbar again, and go to **http://127.0.0.1:5173/Big-Bucks/parent/login**. Sign in with `parent@demo.example` and the demo password. For the code, run `npm run demo:code`.
  8. **Optional:** to try the first-time authenticator setup, run `npm run setup-account`, choose **parent**, then sign in with that email and scan the QR code with your phone.

### Stage 3 — Time machine and nightly reconciliation (2026-10-02)

- **Decisions Dad made:**
  1. **At the plan:**
     - Dividends are paid on the first trading day of each fund's own market. In Jan 2028 that's Jan 3 for the Dow and Nasdaq-100, and Jan 4 for the TSX.
     - `pg` (the standard Postgres client) is added as a dev dependency.
     - "Updating…" clears by itself once a later check finds the account clean. The alert stays open until Dad acknowledges it.
     - The time machine resets the local database.
  2. **After the first run:** a sale by dollar amount **rounds its units down** at 8 decimal places. She gets exactly what she asked for and keeps the sliver of a unit.
     - The spec didn't say how to round them. The independent model guessed "up" and disagreed with the database by 1 cent on 4 sales. That's exactly the kind of thing it's there to find.
     - The database already rounded down, so no migration was needed. The model now follows Dad's rule.
  3. **New rule in CLAUDE.md:** any change that touches money logic must also pass `npm run timemachine` before the stage is called done.
- **Built:**
  - **`supabase/migrations/20261003000000_reconcile.sql`:**
    - **`reconcile(date)`** (server only) re-checks every account from the raw ledger as of the end of that date. It records its run in `job_runs` (`reconcile`). Its checks:
      - Nothing is negative: savings, each GIC, each fund's units.
      - **Every ledger line is explained by its rule, with the right amount.** Each is worked out again here:
        - Deposits and withdrawals match approved requests.
        - Monthly interest = that month's accruals, rounded up.
        - GIC interest = principal × rate × term ÷ 12, rounded up, on the maturity date. A broken GIC posts none.
        - Dividends = units × close × yield ÷ 4, rounded up, on the right day.
        - Trades settle at their own close: buys get units rounded up at 8 places, and sales get proceeds rounded up.
        - Splits scale units by the split ratio.
        - GIC buys, breaks, moves to savings and renewals are balanced pairs carrying the right amount.
        - Penalties are flagged, because the engine never charges one.
      - **Total worth = deposits − withdrawals + interest + dividends + corrections − penalties + realised gains + unrealised gains.** Realised gains are worked out from each sale.
      - What the app shows matches a fresh count: `daily_balances` for that day, and for today also `account_balances`, `fund_positions` and `gic_positions`.
      - Held money ≤ savings; held units ≤ units; each pending request holds the right amount.
      - Every GIC has a purchase line for its principal, and today its balance matches its status. None is past maturity without maturing.
      - Every day's accrual exists and equals (end-of-day savings + waiting GIC money) × rate ÷ 365/366. Every finished month's interest was paid.
      - No posting key is used twice.
      - **Corrections:** a line reversed by a correction counts as never having happened in the accrual check. Otherwise a fix dated today would leave every day since the mistake flagged forever.
    - **Alerts:**
      - One alert (kind `mismatch`) per account per kind of problem, never repeated while it's open.
      - Test accounts' alerts are quiet (`is_quiet`).
      - Each message says what's wrong in plain words, with up to 3 examples in `details`.
    - **`figures_updating(account)`:** true while the latest check found a problem with that account, so the app shows "Updating…". A kid may ask only about herself, and an empty account id is refused.
    - **`acknowledge_alert(id)`:** parent with MFA only.
    - **`health_check()`** (server only) reports:
      - open alerts that aren't quiet;
      - any daily job not finished through yesterday (interest through the day before);
      - no reconcile for yesterday.
    - **Grants:** `reconcile` and `health_check` to the server; `figures_updating` to signed-in users; `acknowledge_alert` to signed-in users (the MFA check is inside). The helper functions get no grant.
  - **`scripts/timemachine/`** (`npm run timemachine`):
    - `db.ts`: the local connection. It **refuses** any address but `127.0.0.1:54322`, any hosted Supabase address, and any database whose `is_local_dev` isn't `true`. Each app call runs as the real role (kid, parent with MFA, or server) with the same sign-in claims Supabase Auth would give, so permissions are exercised too.
    - `prices.ts`: repeatable synthetic closes, whole-number arithmetic, on each market's real trading days. It includes:
      - the Nasdaq-100 falling about 25% from Feb 14 to Mar 6, 2028 (−4% on Feb 24), then recovering;
      - smaller drops for the Dow and TSX;
      - a 2-for-1 Nasdaq-100 split on Nov 15, 2027;
      - the Sep 14, 2027 Nasdaq-100 close arriving a day late.
    - `scenario.ts`: the scripted year, Jul 1, 2027 to Jul 1, 2028. Every step says why it's there; the full list is at the bottom of `docs/TIMEMACHINE-REPORT.md`.
    - `model/`: **the independent reference model**, in exact whole-number fractions (no floating point, no library).
      - It was written from SPEC.md and these decisions **before** I read the Stage 2 job code. It shares input data (closes, holidays, the script) but no logic.
      - It works out settlement times (holidays, early closes, real elapsed time across the clock changes), maturity dates, accruals, dividends and rounding itself.
      - It has its own Vitest known-answer tests from the spec.
    - `run.ts` walks the year:
      - Each day: the scripted actions, then at 3:30 pm the closes, `run_daily` and `reconcile`.
      - It compares everything with the model, injects the faults, writes the report, and resets the local database at the end. Add `-- --keep` to keep the simulated year in the database for inspection.
  - **`docs/TIMEMACHINE-REPORT.md`:** the plain-English summary of the latest run, regenerated each time.
  - **CI (Dad's request at commit time):** `.github/workflows/ci.yml` has a second job, `timemachine`.
    - It runs after the `test` job passes (lint, unit tests, build, pgTAP), on every push and pull request.
    - It starts a throwaway local Supabase in the runner and runs `npm run timemachine`.
    - It uploads `TIMEMACHINE-REPORT.md` as a run artifact, even when the run fails.
    - A money bug therefore fails CI, and deploy (which needs a green CI) won't go.
  - **Smaller changes:**
    - `tsconfig.scripts.json` type-checks the scripts (part of `npm run build`).
    - Vitest now also runs `scripts/**/*.test.ts`.
- **Tests (all run locally on 2026-10-02):**
  - `npm run test:db` (pgTAP): **502 of 502 passed**, in 13 files, after `supabase db reset`. That's the 450 earlier tests plus 52 new ones in `reconcile_test.sql`:
    - a clean month passes;
    - each kind of fault is caught;
    - test accounts are logged quietly and don't fail the health check;
    - "Updating…" turns on, then clears after a correction while the alert stays open;
    - acknowledging needs a parent with MFA;
    - no duplicate alerts;
    - the health check spots jobs falling behind;
    - who may call what.
  - `npm run timemachine`: **PASS, 14 of 14 checks**, in 92 seconds:
    - **Shown figures (nearest cent) every day:** 359 days × 2 kids. Savings, held, available, each GIC, each fund's units (to 8 places) and value, total worth, net deposits and cap room all match the model.
    - **Posted amounts (rounded up):** all 91 ledger events match the model exactly. That includes 24 savings interest, 7 GIC interest, 16 dividend, 13 buy, 5 sell, 3 renewal, 4 GIC-to-savings, 1 break and 2 split postings.
    - **Accruals and graphs:** 732 kid-days of accruals, each within one ten-billionth of a cent, with every 2028 day ÷366. 732 kid-days of graph history match.
    - **Actions:** all 71 were accepted or refused the same way by both, and all 9 planned outcomes happened:
      - refusals: a second same-day trade, a withdrawal under 24 hours old, a late approval, a GIC under $10, a deposit over the lowered cap;
      - two expiries, one of them across the November clock change;
      - the health check failing during the missed week and clear after the catch-up.
    - **Nightly checks:** 367 reconcile runs with no problems and no alerts. Only the late-close day had to wait.
    - **Deliberate faults**, each in a transaction that's undone (a throwaway copy):
      - an extra interest posting;
      - a trade with the wrong units;
      - a GIC with no purchase line.

      Each was caught, with "Updating…" on, and kid B's alert was quiet. The corrected fault cleared "Updating…" while its alert stayed open for Dad, and nothing was left behind afterwards.
    - **Final balances:**
      - Kid A: $1,296.41 from $1,270.00 put in. Savings interest $9.14, GIC interest $5.42, dividends $1.97, fund gains $9.88.
      - Kid B: $1,201.90 from $1,180.00 put in. Savings interest $8.59, GIC interest $0.13, dividends $5.70, fund gains $7.48.
  - **Safety guard:** `TIMEMACHINE_DB_URL` pointing at a hosted Supabase address, or at the wrong local port, is refused before connecting.
  - `npm test` (Vitest): **18 of 18 passed**: the placeholder test plus 17 reference-model tests. `npm run test:e2e` (Playwright): 2 of 2 passed. `npm run lint` is clean, and `npm run build` succeeds (type-checking the scripts too).
- **ACCEPTANCE.md boxes now testable:**
  - **Passing now:**
    - "The time machine runs a simulated year (rate changes, maturities, dividends, a crash, a missed week) with every balance correct".
    - "A quarterly dividend posts correctly", in the time machine.
  - **Ready for stage 4:** "30 nights in a row with zero reconciliation mismatches" (needs the nightly job in production).
- **Known issues and notes for later stages:**
  - **Stage 4:**
    - **Nightly order:** fetch prices → `run_daily(today)` → `reconcile(d)` for every date since the last reconcile, as the time machine does after the missed week.
    - The GitHub check calls `health_check()` with the service role key and fails when `ok` is false.
    - `run_daily` returning `waiting` or `failed` still needs its own alert (as noted in stage 2). Today it shows up only through `health_check`'s "behind" report the next morning.
  - **Stage 7:** the kid screens call `figures_updating(her account)` and show "Updating…" in place of her figures while it's true.
  - **Stage 8:**
    - The dashboard lists open `alerts`. Quiet ones go in a separate "test accounts" list. Each gets an Acknowledge button that calls `acknowledge_alert`.
    - **Corrections:** reconcile treats a correction with `reverses_id` as fully cancelling the line it reverses. If the engine ever posted a wrong line that interest was later accrued on, those accrual rows stay flagged even after the line is corrected, because accruals are append-only. Dad acknowledges the alert, but "Updating…" would stay on. If that ever happens, it needs a small follow-up: a way to mark a past accrual as corrected.
  - **Holds are checked only as they stand today:** requests change status, so a past day's holds can't be rebuilt.
  - **Fund cost (average cost) isn't compared with the model.** It isn't money owed: it only feeds "gain since first purchase". The model checks every amount that is money owed or shown as a balance.
  - **The time machine resets the local database at the start and the end**, so any local test data is wiped. Use `npm run timemachine -- --keep` to keep the simulated year for inspection, then `npm run db:reset` before running the database tests: the earlier tests expect an empty database.
  - **No new kid-facing wording:** "Updating…" itself is screen text for stage 7, and the alert messages are parent-only. So `docs/MESSAGES.md` is unchanged.
- **Dad to do by hand:** nothing for this stage. Optional: run `npm run timemachine` yourself (Docker Desktop must be running) and read `docs/TIMEMACHINE-REPORT.md`.

### Stage 2 — The money engine (2026-10-02)

- **Decisions Dad made at the plan:**
  1. A matured GIC waiting for her choice **earns the savings rate** until she chooses or the day-7 auto-move.
  2. A sell by dollar amount that needs more units than she has (the price fell) **sells all her units**, with a note.
  3. A withdrawal under $5 is allowed **only when it empties savings**.
  4. Requests expire **exactly 7 × 24 hours** after they're made.
  5. Dividend yields are **dated settings** (`dividend_yield:dow` …), so yield changes keep their history. The `funds.dividend_yield` column is gone.
  6. `.env.example` stays committable.
- **Built:** seven migrations, all applying cleanly to an empty database.
  - **`…070000_engine_schema.sql`:**
    - `transactions.effective_at`: when the money counts. `posted_at` stays the real time the row was written. They differ only for automatic postings: a trade written at 3:30 pm counts from the 2:00 pm close, and a catch-up run on Nov 10 for Nov 5 counts from Nov 5. So a late run gives exactly the on-time answer.
    - `interest_accruals.gic_waiting_cents`, for decision 1.
    - The `fund_splits` table.
    - `notes.auto_key` and `notifications.dedupe_key`, so automatic notes and notices are never written twice.
    - New job names and the `question` notice type.
    - Yields moved to settings.
    - The two standard market-move notes (rise and drop) as editable settings.
  - **`…080000_engine_core.sql`:**
    - Rounding (units to 8 places), GIC interest, and "interest earned so far" for the break warning.
    - Formatting ($1,234.56, 2.0%, "Nov 1").
    - `rate_on` (a special wins inside its dates) and `setting_on`.
    - Market days and closes from `market_holidays`, in Eastern time, so early closes are 11:00 am Edmonton.
    - Balance helpers and the notice writer.
  - **`…090000_kid_actions.sql`:** `request_deposit`, `request_withdrawal`, `buy_gic`, `break_gic`, `choose_maturity`, `request_trade` and `ask_question`. Each locks her account, checks the rules (minimums, available balance, the cap including pending deposits, one trade per fund per Edmonton day, every move through savings) and writes, in one transaction.
  - **`…100000_parent_actions.sql`:** `approve_request`, `decline_request`, `answer_question`, `add_rate` and `set_setting`, all aal2 only.
    - **`approve_request`:** withdrawals only after 24 hours, and nothing after the 7 days.
    - **`decline_request`:** a reason is required.
    - **`add_rate`:** the effective date defaults to 7 days out and can't be in the past. Specials have an end date. More than 3 decimal places is refused rather than silently rounded.
    - **`set_setting`:** an allowed-keys list. It always refuses `is_local_dev` and `clock_override`, and `launched_at` can be set only once.
  - **`…110000_daily_jobs.sql`:**
    - **The jobs, each idempotent:** `expire_requests`, `apply_split`, `settle_trades`, `mature_gics`, `auto_move_unclaimed_maturities`, `pay_quarterly_dividends`, `post_monthly_interest`, `write_market_move_notes`, `send_rate_notices` and `accrue_savings_interest`.
    - **`run_daily(date)`:** runs them in that order for every date not yet done, recording each in `job_runs`.
    - **A job that's waiting or fails stops the run at that date,** so nothing is processed out of order. The next run starts there. The market-move notes are the exception: they never hold anything up.
    - **A day's savings interest is accrued once that day is over,** in the next day's run. A 3:30 pm run can't know about an 8 pm GIC purchase.
  - **`…120000_reads.sql`:**
    - Views, run with the caller's permissions: `account_balances`, `fund_positions` and `gic_positions`.
    - Functions: `daily_balances(account, from, to)`, `fund_return(account, fund, from)` (Modified Dietz), `liability_total()` (parent or server only, test accounts excluded) and `next_settlement(fund)` for the Buy / Sell screen.
  - **`…130000_function_grants.sql`:** every function's permissions in one list. Postgres lets everyone run a new function by default, and Stage 1's per-schema default couldn't stop that, so this migration revokes everything and grants exactly:
    - kid actions and reads to signed-in users;
    - parent actions to signed-in users, with the aal2 check inside;
    - jobs to the service role only.
  - **`.gitignore`:** now also ignores `*.env`, `**/.env*`, and every `.txt` file outside `docs/`. `.env.example` stays allowed. Checked with sample files.
- **Tests (all run locally on 2026-10-02, after `supabase db reset` from empty):**
  - `npm run test:db` (pgTAP): **450 of 450 passed**, in 12 files. That's the 170 earlier tests plus 280 new ones:
    - `engine_interest_gic_test.sql` (51):
      - $250 at 2% for 30 days posts $0.42, with its working.
      - Old rate before a change, new rate from its effective date.
      - A day in 2028 accrues ÷366.
      - $100 at 5% for 1 year = $105.00, and $100 at 2.5% for 1 month = $0.21.
      - Locked rate after a cut.
      - Renewal carries principal + interest.
      - **Waiting GIC money earns the savings rate,** both when she renews and through the day-7 auto-move, with no gap and nothing counted twice.
      - A broken GIC pays $0 and returns the principal, and the warning shows $0.20.
      - Jan 31 + 1 month = Feb 28, 2027 and Feb 29, 2028.
    - `engine_trades_test.sql` (76):
      - Friday evening settles Monday. Good Friday. Exactly at the close waits.
      - **Early closes:**
        - NYSE, Nov 27, 2026: a 10:30 am request settles at the 11:00 am close; one at 11:30 am settles Mon Nov 30.
        - TSX, Christmas Eve: a 10:00 am request settles at 11:00 am; one at noon skips Dec 25 and 28 to Dec 29.
      - $100 at 420 = 0.23809524 units. Sale proceeds and dividends round up.
      - **Values shown round to the nearest cent:** the $100 buy shows $100.00 on her holding, total worth and graphs right after settling, and at a close of 430 it shows $102.38 while selling would pay $102.39.
      - One trade per fund per day. Held money isn't available.
      - A missing close waits and never uses another day's price.
      - A split keeps the value. Partial sells and average cost. The price-fall sell-all (decision 2).
      - Market-move notes over 2%.
    - `engine_requests_test.sql` (48):
      - The cap counts pending deposits.
      - Declines keep the reason.
      - Withdrawals can't be approved before 24 hours.
      - The $5 rule (decision 3).
      - Expiry to the minute, releasing the hold, with one notice each.
      - Dad can't approve after 7 days.
      - Questions and answers.
      - Lowering the cap takes nothing away.
    - `engine_rates_settings_test.sql` (41): rate and special notices on save, on the day and at the end; specials apply only between their dates; settings validation, including refusing `is_local_dev` and `clock_override`; cap-change notices.
    - `engine_jobs_test.sql` (26): the first run, a missed week caught up in one run, running again posts nothing, every job re-run for every date posts nothing, and a missing close holds the run without skipping ahead.
    - `engine_security_reads_test.sql` (38): kids can't call parent functions or jobs; a parent without MFA is refused; kid A can't touch kid B's GIC, ledger lines or balances; the views and functions return the right figures; the liability total leaves out test accounts; and the safety net covers every new view and function.
  - **Updated Stage 1 tests,** because the schema changed on purpose:
    - `schema_test`: `fund_splits` and the `question` notice type.
    - `reference_data_test`: yields are now settings, so there's 1 more test.
    - `rls_test`: the "account-scoped tables" check now looks at tables only, not views.
  - **Mutation check:** I broke three money rules in the live local database. The tests caught all three (16 failures), and then I rebuilt the database from empty:
    - GIC interest rounded to nearest instead of up;
    - early closes ignored;
    - waiting GIC money dropped from interest.
  - `npm test` (Vitest): 1 of 1 passed. `npm run test:e2e` (Playwright): 2 of 2 passed. `npm run lint` is clean, and `npm run build` succeeds.
- **ACCEPTANCE.md boxes now testable:**
  - **Passing now:** "All known-answer tests pass (interest, GIC maturity, broken GIC, trade units, rounding up)".
  - **Proven at the database level; the live check comes once the screens (stages 6–8) and the nightly jobs (stage 4) exist:**
    - A deposit request holds the money and Dad approves it.
    - A declined request shows the reason.
    - Expiry after 7 days releases the hold.
    - The cap blocks deposits with a clear message.
    - The 24-hour withdrawal wait.
    - Cashing out goes through savings.
    - Savings interest posts on the 1st, with its working.
    - A 1-month GIC matures right, and the money moves to savings after 7 days.
    - Breaking a GIC early.
    - Next-close settlement (Friday → Monday).
    - One trade per fund per day.
    - Partial sells.
    - The note for a move over 2%.
    - Quarterly dividends.
    - A rate change notice with the 7-day default.
    - Locked GIC rates.
    - A special switching back.
    - The cap-change notice.
    - A skipped night caught up with no duplicates.
    - A missing price makes trades wait.
    - A question and Dad's reply.
- **Known issues and notes for later stages:**
  - **How the ledger keeps fund cost:** a fund row's `amount_cents` is cost, not value. A buy adds what she paid, and a sale removes the average cost of the units sold. So the fund rows add up to the cost of the units she holds, and a sale's savings row (the proceeds) minus its fund row (the cost) is the realised gain.
    - **Stage 3 reconciliation invariant:** total worth = the sum of every ledger row + (fund value − fund cost).
    - Renewals move money GIC → GIC with no savings rows. That's two balanced rows linked by `renewed_from_id`.
  - **Two kinds of rounding (Dad's change after the first review):**
    - Money actually posted rounds up to the cent: sale proceeds, interest and dividends.
    - Values only shown round to the nearest cent: fund holding values, total worth, the graphs and the liability total (`fund_positions`, `account_balances`, `daily_balances`, `fund_value_at`). So a $100 buy shows $100.00 right after settling, not $100.01.
    - **Stage 3:** reconcile must use the same nearest-cent fund value as the screens, so a selling price that's a fraction of a cent higher isn't reported as a mismatch.
  - **Stage 3:** the time machine should call `run_daily`, which the clock override already drives.
    - A missing TSX close leaves that day's market-move notes "retrying", so each run starts from that date again. That's harmless, but the reconcile report shouldn't flag it.
  - **Stage 4:**
    - `fund_splits` and `fund_prices` have no write function yet. The price job needs one, run by the service role and added to the grants list.
    - Alert when `run_daily` returns `waiting` or `failed`. Its result lists the date, job and reason.
    - The first `run_daily` starts from the earliest account's opening date.
  - **Every later stage:** add each new function to a grants list like `…130000_function_grants.sql`. The safety-net tests fail otherwise.
  - **Stage 7:** marking notices as read needs a small kid function, which isn't built yet. `next_settlement(fund)` gives the "settles at Monday's 2 pm close" time.
  - **Stage 8:** "recent auto-approved moves" are the requests of type `move`.
  - **All kid-facing wording is a draft for you to review:** **`docs/MESSAGES.md`** lists every message the girls can see from the money engine, grouped by where it appears:
    - notices;
    - errors on Buy / Sell and requests;
    - "How was this calculated?" lines;
    - notes on history lines;
    - market-move notes.

    Changing parts are shown as `{placeholders}`. Like `docs/GLOSSARY.md`, it's a review copy, regenerated from the migrations after each change. Later stages add their messages to it.
- **Dad to do by hand:**
  1. Review the wording in **`docs/MESSAGES.md`**. **Your wording edits will come back as a new migration** that replaces the affected functions. The Stage 2 migrations stay as they are once committed, because other copies of the database will have run them. After that migration, `docs/MESSAGES.md` is regenerated so the two always match.

### Stage 1 — Database and security (2026-10-02)

- **Built:** six migrations in `supabase/migrations/`, all applying cleanly to an empty database.
  - **`20261002010000_core_tables.sql`:**
    - **Tables:** every table in the Data model plus the Build decisions additions (22 tables with `settings`), with enums, foreign keys, NOT NULL and check constraints. Money is `bigint` cents, units `numeric(20,8)`, accruals `numeric`. Rates and yields are percent per year (`5.000` = 5%).
    - **Signed ledger:** + adds to a vehicle, − takes away. Checks pin the sign per type: a deposit > 0, a withdrawal < 0, a `split_adjust` moves $0, a correction needs a note, and only a correction may set `reverses_id`.
    - **GIC maturity date:** a check enforces the rule (start + term months, moved back to the month's end).
    - **Requests:** checks enforce "every move goes through savings".
    - **Clock:** timestamps default to `app_now()` and dates to `app_today()`, so the time machine moves them.
  - **`…_append_only.sql`:** `transactions`, `rates` and `interest_accruals` reject UPDATE, DELETE and TRUNCATE for every role, the owner included. `interest_accruals` wasn't in the spec's list; it's protected because it's the working behind every interest line.
  - **`…_helpers.sql`:**
    - **`my_account_id()`:** the signed-in kid's account.
    - **`is_parent()`:** true only for a parent signed in **with MFA (aal2)**. A parent with a password alone sees only their own profile.
    - **`feature_enabled(feature, account_id)`:** `off` / `test` / `everyone`, using the newest `feature:<name>` row effective today. A missing or unknown value counts as off, and a kid may ask only about her own account.
  - **`…_rls.sql`:** RLS on every table, with read policies only. Write grants are revoked from `anon`, `authenticated` and `service_role`, and default privileges are changed so **future tables and functions start with no grants** (each later stage must grant on purpose).
    - Kids read only their own rows. They read the shared reference tables, notes with audience `kids`, and every setting except `is_local_dev` and `clock_override`.
    - Parent-only: `wishlist_parent_marks`, `alerts`, `login_attempts` and `job_runs`.
  - **`…_reference_data.sql`:** in a migration, not `seed.sql`, so production gets it too.
    - **Funds:** dow/DIA 1.8%, nasdaq100/QQQ 0.6% and tsx/XIC 2.8%, with colours #2F80ED blue, #F76B15 orange and #0B6E69 teal (TSX was red at first; changed because red reads as "losing money"). The teal differs from the other two in both hue and lightness.
    - **Rates:** the starting rates, effective 2026-01-01.
    - **Settings:** cap 100000 cents and inflation 2.0.
    - **Glossary:** 52 kid-friendly terms. **This wording is a draft for you to review.**
  - **`…_market_holidays.sql`:**
    - **NYSE 2026–2028:** from the official page, all confirmed. Nasdaq follows the same calendar.
    - **TSX 2026:** confirmed.
    - **TSX 2027 and 2028:** the TSX publishes only 2025–2026, so **both** years are calculated from the usual rules and marked `confirmed = false`. You asked for this treatment for 2028; 2027 turned out to be in the same position.
    - **Early closes:** included too (`kind = early_close`, `closes_at` 1:00 pm Eastern), because a trade can't settle at 2:00 pm Edmonton on those days.
    - Source URLs are in the migration's header comment.
  - **Spec details settled in the plan:**
    - `wishlist_items.parent_got_it` is replaced by `wishlist_parent_marks`.
    - Kids don't insert `requests` directly; Build decisions overrides the Data model here.
    - Added the `expired` request status, `requests.held_units` / `sell_all` / `gic_id`, `funds.market`, and `gic_holdings.renewed_from_id` / `rate_id`.
- **Tests (all run locally on 2026-10-02, after `supabase db reset` from empty):**
  - `npm run test:db` (pgTAP): **169 of 169 passed**, in 6 files:
    - `clock_test.sql`: 26 tests.
    - `schema_test.sql`: 44 tests. Tables, money types, no floats, ledger signs, posting-key duplicates refused, GIC maturity dates including Jan 31 → Feb 28 / Feb 29, and request shapes.
    - `append_only_test.sql`: 17 tests.
    - `helpers_test.sql`: 20 tests.
    - `rls_test.sql`: 45 tests.
      - Kid A sees none of kid B's rows in any table, and kid B, a test account, sees none of kid A's.
      - Kids, the parent, anonymous callers and the service role are each refused INSERT, UPDATE, DELETE and TRUNCATE on every table.
      - Kids can't see the parent-only tables.
      - The parent with MFA reads every row of every table.
      - **Safety-net checks on every table and function:** RLS is on, there are no write grants (including column grants), anonymous callers can't read or execute anything, every SECURITY DEFINER function has a fixed `search_path`, and every view runs with the caller's permissions.
    - `reference_data_test.sql`: 17 tests.
  - **Mutation check:** I injected a leaky policy, a stray write grant and a table with RLS off into a throwaway copy of the security test. It caught all three (7 failures).
  - `npm test` (Vitest): 1 of 1 passed. `npm run test:e2e` (Playwright): 2 of 2 passed. `npm run lint` is clean, and `npm run build` succeeds.
- **ACCEPTANCE.md boxes now testable:**
  - **"Security tests pass: one girl can't see or change the other's data, and no one can edit history":** testable at the database level, and passing. It's fully proven once stage 6 adds real logins.
  - **"Cashing out of a GIC or fund requires moving it to savings first":** partly. The schema refuses withdrawals from anything but savings, and refuses moves that skip savings. The screens come in stage 7.
- **Known issues and notes for later stages:**
  - **Stage 2:**
    - Every new function needs explicit `grant execute` (kids: kid functions only). Every new view needs `security_invoker = true`. The safety-net tests fail otherwise.
    - The parent's settings function must still refuse `is_local_dev` and `clock_override` (from stage 0).
    - `funds.dividend_yield` is an ordinary column, not dated history. If you want yield changes to keep their history like rates do, decide that in stage 2.
  - **Stage 4: the holiday warning must treat unconfirmed years as missing.** The parent-dashboard warning ("60 days before the table runs out") must count a market's year as covered only when its rows have `confirmed = true`. TSX 2027 and 2028 are unconfirmed now, so the warning should remind you to check them against https://www.tsx.com/en/trading/calendars-and-trading-hours/calendar once the TSX publishes them. Confirming a year means adding the published dates and marking them confirmed, in a new migration. Add a pgTAP test that an unconfirmed year triggers the warning.
  - **Stage 5:** the append-only triggers stop TRUNCATE for every role, so `prelaunch_reset()` will have to disable them briefly as the database owner, inside its own transaction.
  - **Stage 6:** public sign-up is still on in `supabase/config.toml` (`enable_signup = true`). Turn it off when logins are built.
- **Dad to do by hand:**
  1. Review the glossary wording in **`docs/GLOSSARY.md`**, a readable export of all 52 terms from the database. **Your wording edits will come back as a new migration** that updates the glossary. The Stage 1 migration stays as it is, because it's committed and other copies of the database have already run it. After that migration, `docs/GLOSSARY.md` is regenerated from the database so the two always match.
### Stage 0 — Foundations and price-data research (2026-10-02)

- **Built:**
  - **App:** React 19 + TypeScript + Vite 8 app with React Router, `vite-plugin-pwa` (manifest uses the icons in `public/icons/`), ESLint, Prettier, Vitest and Playwright. The placeholder home screen shows the icon, "Big Bucks" and "Watch your bucks grow." in Fredoka (bundled with `@fontsource/fredoka`) on brand purple.
  - **GitHub Pages setup:** the base path is `/Big-Bucks/`, set in `vite.config.ts`. It matches the repo name and is case-sensitive. Each build copies `index.html` to `404.html` so deep links work on GitHub Pages.
  - **Supabase:** the CLI is installed as a dev dependency (`npx supabase ...`, v2.119), and the project was set up with `supabase init` (`project_id = "big-bucks"`).
  - **First migration, `supabase/migrations/20261002000000_settings_and_clock.sql`:**
    - **`settings` table:** append-only. Triggers reject UPDATE, DELETE and TRUNCATE for every role. RLS is on with no policies yet. Direct writes are revoked from `anon`, `authenticated` and `service_role`.
    - **Default row:** the migration inserts `is_local_dev = 'false'`.
    - **`reject_append_only_change()`:** a trigger function that stage 1 can reuse on `transactions` and `rates`.
    - **`app_now()`:** honours `clock_override` only when the newest `is_local_dev` row is `'true'`. The override freezes the clock at an Edmonton date and time (`YYYY-MM-DD HH:MI`, or a date alone for midnight). An empty value clears it, and a malformed value raises an error.
    - **`app_today()`:** the Edmonton date of `app_now()`.
  - **`supabase/seed.sql`** (local only) sets `is_local_dev = 'true'`. Production never runs the seed, because `supabase db push` doesn't run seeds.
  - **npm scripts:** `dev`, `build`, `preview`, `test`, `test:db`, `test:e2e`, `lint` (ESLint + Prettier check), `format`, `db:start`, `db:stop`, `db:reset`.
  - **GitHub Actions:**
    - `.github/workflows/ci.yml` runs on every push and pull request: lint, unit tests, type-check and build, then `supabase db start` and the pgTAP tests in the runner.
    - `.github/workflows/deploy.yml` is **manual for now**. Even when started by hand, it deploys only from `main`, and only after checking that CI passed for that exact commit. See "Switching deploy to automatic" below.
- **Tests (all run locally on 2026-10-02):**
  - `npm test` (Vitest): 1 of 1 passed.
  - `npm run test:db` (pgTAP): 26 of 26 passed. The database was rebuilt from empty with `supabase db reset` first, and the CI steps were rehearsed locally (`supabase db start` from a clean stop, then the tests).
  - `npm run test:e2e` (Playwright, emulated Pixel 7 against the production build): 2 of 2 passed. This runs locally only for now, not in CI, as agreed.
  - `npm run lint` is clean, and `npm run build` succeeds.
  - **CI on GitHub:** run #1 passed on 2026-10-02 for commit `fde86ea`, every step green: https://github.com/JarrettWD/Big-Bucks/actions/runs/37092337236
- **What the clock tests prove:**
  - The migration's default is false, and the seed sets it to true.
  - With no override, the clock is real time.
  - An override freezes `app_now()` and sets `app_today()`.
  - Daylight saving is handled: noon in Edmonton is 18:00 UTC in July and 19:00 UTC in December.
  - At 11:30 pm on Dec 31, `app_today()` is still Dec 31 in Edmonton, even though it's Jan 1 in UTC.
  - The newest row wins regardless of `effective_date`.
  - A bad value raises an error, and an empty value clears the override.
  - With `is_local_dev` false, the override is ignored.
  - UPDATE, DELETE and TRUNCATE are rejected.
  - Signed-in and anonymous callers can't insert directly.
- **ACCEPTANCE.md boxes now testable:** none fully yet. This stage is groundwork for the time machine (line 12).
- **Known issues:**
  - The `effective_date` default on `settings` is `app_today()`, which in local dev follows the time machine. That's intended.
  - The Playwright browser (Chromium) must be installed once on any new computer: `npx playwright install chromium`.
- **Notes for stage 1:**
  - `is_local_dev` and `clock_override` always use the **newest row** (highest `id`), whatever its `effective_date`. Every other key uses the normal rule: the newest row effective on or before the date.
  - The parent's settings function **must refuse to change `is_local_dev` or `clock_override`**, so the time machine can never be switched on in production through the app. Add a pgTAP test for that refusal.
  - Stage 1 adds RLS read policies on `settings` (no kid needs the environment keys) and the reusable trigger on `transactions` and `rates`.

#### Switching deploy to automatic

Do this once you've decided between a public repo and GitHub Pro, and Pages is turned on.

1. Open `.github/workflows/deploy.yml`.
2. Under `on:`, delete the `#` at the start of the four `workflow_run` lines, so the block reads:
   ```yaml
   on:
     workflow_dispatch:
     workflow_run:
       workflows: [CI]
       types: [completed]
       branches: [main]
   ```
3. Commit and push. From then on, every push to `main` runs CI first. Deploy starts only when CI finishes **successfully** for that commit, and it deploys exactly that commit. Keep `workflow_dispatch` if you want to redeploy by hand.

#### Price-data research (checked 2026-10-02 on each provider's own pages; nothing signed up for)

What we need:
- One raw daily close a day for DIA, QQQ and XIC, where XIC is listed on the TSX.
- Split events, for the `split_adjust` entries.
- At least a year of history for the backfill.
- Terms that allow a private, non-commercial family app to show the prices to the girls.

| Provider | Free-tier limits | XIC (TSX) on free plan? | Daily history on free plan | Splits on free plan | Terms for our use |
|---|---|---|---|---|---|
| **Alpha Vantage** | 25 requests/day | **Yes.** TSX is documented as `SYMBOL.TRT`, so XIC would be `XIC.TRT` (not yet confirmed with a real key) | **Only the latest 100 days** (`outputsize=full` is premium). Weekly closes have 25+ years and are free | Yes: the `SPLITS` endpoint isn't marked premium. (Split-adjusted daily data is premium, but we want raw closes plus split events anyway) | Personal, non-commercial use allowed. "Commercial" means business use or a commercial activity giving others access, so a private family app looks fine |
| **EODHD** | 20 calls/day (+500 one-time bonus) | **Yes:** the free plan's end-of-day prices cover stocks and ETFs globally | 1 year | 1 year, but only "activated on request via support" | **Problem:** the personal terms forbid "displaying" the data to anyone else or sharing access, which the kids' screens would do |
| **Finnhub** | 60 calls/min | **No:** international (TSX) data is paid only | **None:** OHLC history is paid only (the All-In-One plan, US$3,500/mo) | — | Personal use |
| **Twelve Data** | 8 credits/min, 800/day | **No:** the free Basic plan covers only US equities and ETFs, forex and crypto. TSX needs a paid plan (US$29–99/mo) | Not stated | Yes (reference data) | Personal, non-commercial use allowed |
| **Tiingo** | 50 requests/hr, 1,000/day, 500 symbols/mo | **No:** its ticker list (checked) has DIA and QQQ but no TSX listings | 30+ years | Yes (`splitFactor` in each daily row) | Personal use only, "without displaying or sharing data with others" |
| **Stooq** | — | **No:** its symbol search says XIC.CA doesn't exist, and TSX isn't among its exchanges | — | — | Unusable for automation: the CSV download now sits behind a browser check meant to block scripts, and we won't get around that |

Yahoo Finance wasn't evaluated: it has no official API.

**Recommendation**

| Need | Recommended | Why |
|---|---|---|
| Nightly closes for DIA, QQQ, XIC | **Alpha Vantage, free key** | The only free plan that covers XIC and whose terms fit a private family app. We need about 3–6 calls a day, well under 25, which leaves room for retries |
| Split events | **Alpha Vantage `SPLITS`** (one call per fund, e.g. weekly) | Free. Raw closes plus split events match the spec's `split_adjust` design |
| Backfill (a year or two) | **Decide at stage 4.** My recommendation is option A | The free daily series stops at 100 days. See the options below |

Backfill options, for your decision at stage 4:
- **A. Free (recommended):** the last 100 days from the daily series, plus older history from the free weekly series (25+ years), marked as weekly. Graphs and what-ifs look right, and no trade ever settles on a backfilled price. The open question is whether the data model needs a column marking those rows as weekly.
- **B. One month of Alpha Vantage premium** (US$49.99, then cancel). It gives full daily history in one go.
- **C. EODHD free** (1 year daily). This isn't recommended because its terms forbid showing the data to others.

Caveats:
- XIC's coverage and data quality on Alpha Vantage can't be confirmed without a key. The first thing to check at stage 4 is one `TIME_SERIES_DAILY` call for `XIC.TRT`.
- Free plans change. Recheck the limits when you sign up.

- **Dad to do by hand:** see the numbered list at the end of this stage's chat summary. It's repeated here:
  1. **Decide public repo vs GitHub Pro.** Pages from a private repo needs a paid plan.
  2. **Turn on GitHub Pages:** on GitHub, open the repo **JarrettWD/Big-Bucks** → **Settings** → **Pages**. Under **Build and deployment** → **Source**, choose **GitHub Actions**. No branch to pick.
  3. **First deploy (manual):** go to **Actions** → **Deploy to GitHub Pages** → **Run workflow** → branch **main** → **Run workflow**. It refuses if CI hasn't passed for that commit yet. The site will be at `https://jarrettwd.github.io/Big-Bucks/`.
  4. **When ready, switch deploy to automatic** (steps above).
  5. **Price data:** create a free Alpha Vantage key at alphavantage.co → **Get Free API Key**. Don't paste it into the chat or the repo. At stage 4 you'll store it as a Supabase secret.

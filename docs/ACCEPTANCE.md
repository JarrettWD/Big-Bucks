# Big Bucks — Acceptance checklist

Version 1 is done when every box passes. The "Before any real money" group runs in the local copy; the rest runs live during Dad's solo beta with test-kid accounts. Claude Code: when you finish a stage, say which boxes your work makes testable.

Tick each box as it’s proven. Some features only run on the calendar (monthly interest, maturities, rate notices, dividends), so a few test transactions aren’t enough.

**How long:** run the solo beta for at least 6 weeks (two monthly interest postings, a matured 1-month GIC, a rate change and 30 clean nights), and version 1 in full for about 2–3 months before starting version 2.

**Before any real money (in the test copy)**

- [x] All known-answer tests pass (interest, GIC maturity, broken GIC, trade units, rounding up) (2026-10-14: CI run #47, `bdfe365`, pgTAP Files=38, Tests=1816, Result: PASS; green on every push since)
- [x] The time machine runs a simulated year (rate changes, maturities, dividends, a crash, a missed week) with every balance correct (2026-10-14: PASS 14 of 14, compared to the cent with the reference model; CI's timemachine job green on run #47 and every push since)
- [x] Security tests pass: one girl can’t see or change the other’s data, and no one can edit history (2026-10-14: the RLS, grants and append-only checks are part of CI run #47's 1816 pgTAP checks, all passing)
- [x] One backup has been restored into the local copy of Supabase, with balances matching (2026-10-10: production backup `2cc0fd4`, 39 of 39 tables, every balance; RUNBOOK "Restore drill")

**Phase 1, live: accounts and logins**

- [ ] Each girl logs in with her username and PIN
- [x] Five wrong PINs lock the login for 15 minutes and alert Dad (2026-12-02, on production on the test kid's phone (Dad): five wrong PINs from one device at 7:58:27, 7:58:34, 7:58:40, 7:58:48 and 7:59:18 pm; the fifth set a device lock until 8:14:18 pm (15 minutes). The right PIN tried once during the lock was refused and, by design, not recorded. Signed in at 8:18:36 pm. The lockout alert (#11, quiet because it's a test account) was raised at 7:59:18 pm: "locked for 15 minutes on one device after 5 wrong PINs in a row"; Dad acknowledged it at 8:19:33 pm, logged as parent action #116. Read-only check Dec 3)
- [x] Dad’s login requires the second factor (2026-11-24: the authenticator code at every parent sign-in since Oct 10 (Dad); every parent function starts with `require_parent()`, which refuses without the second step, and production's parent log has rows through 94, including the 23 Fix a close actions 69–91 on Nov 21; read-only, PROGRESS Nov 24, the ACCEPTANCE review)
- [ ] Both girls completed onboarding and signed the account agreement

**Phase 1, live: money in and out**

- [x] A deposit request holds the money, Dad approves it, and it lands in savings (2026-11-24, from production read-only: request #9, a $100.00 deposit asked Oct 15 at 12:21 pm, waited for Dad, approved at 12:22 pm ("Approve test"), ledger `request:9` +$100.00 into savings at the same moment; also #1, $100.00, Oct 10)
- [x] A declined request shows her Dad’s reason (2026-12-01, on production as the test kid (Dad): See all → Oct 15, "Dad said not this time (money in)", $50.00, with Dad says: "Decline test". Checked read-only: request #11 `declined`, its reason "Decline test", the $50.00 never posted)
- [x] An unanswered request expires after 7 days and releases the held money (2026-12-04, from production read-only: withdrawal B, request #40, $5.00, asked Nov 27 at 8:24:25 am with expiry Dec 4 at 8:24:25 am (7 days), held $5.00 and left unanswered. The Dec 4 run (4:30 pm) expired it (`expire` for Dec 4: ok, 1 expired): status `expired`, its time recorded as the expiry moment. Her held money went from $5.00 to $0.00, so all $95.25 of savings is free to use again; no ledger line was written (last still #70). Her notice #129 (`expired:40`), 4:30:05 pm, "Your request ran out of time": "Your request to take out $5.00 waited 7 days without an answer, so it was cancelled. The money is free to use again, and you can ask again any time.")
- [x] A deposit over the cap is blocked with a clear message (2026-11-29, on production as the test kid (Dad): the limit $1,000.00 less $190.00 put in, net, leaves $810.00, and the screen said "You can put in up to $810.00 more."; $810.01 showed "That's over your deposit limit. You can put in up to $810.00 more." straight away, with Next greyed out. Checked read-only afterwards: no new request (the last is still #42), no new ledger line (the last is still #57), no pending deposit, savings $85.18 and held $5.00 unchanged)
- [x] A withdrawal waits 24 hours before Dad can approve it (2026-11-29, from production read-only: request #42, a $10.00 withdrawal asked Nov 27 at 8:24 am, held $10.00 while it waited, approved Nov 28 at 8:25 am (24 hours and 1 minute later), one ledger line `request:42` −$10.00 from savings at that moment ($95.18 → $85.18), her notice "Your $10.00 withdrawal is approved", parent log #98. On Nov 27 Dad saw Approve greyed out on both waiting withdrawals (#40 and #42), with "24-hour wait: you can approve from Nov 28 at 8:24 am (in 24 h)" (Dad's screenshot). A refused Approve writes nothing, so the database can't show it. The refusal itself and its words ("Withdrawals wait 24 hours before they can be approved. This one can be approved from …") are proven in `parent_approvals_test.sql`. Withdrawal #40 ($5.00) still waits for its Dec 4 expiry.)
- [x] Cashing out of a GIC or fund requires moving it to savings first (2026-11-29, on production as the test kid (Dad): on Sell, from GIC #2 or #6 or any of the three funds, To offered only Savings; from Savings, To offered only "Cash to you". Nothing was submitted; checked read-only afterwards: no new request or ledger line. The database agrees: `request_withdrawal` takes money only from savings, and `break_gic` and a fund sale pay only into savings)

**Phase 1, live: savings and GICs**

- [x] Savings interest posts on the 1st and matches “How was this calculated?” (checked by hand once) (2026-11-01: October's interest, 11¢, posted Nov 1 (`interest:2026-10:…`), its note "October: 22 days of interest added up to $0.1005, rounded up to $0.11"; the daily rows add up to 10.054795¢ (Oct 10–25 at 2.0%: 8.630138¢; Oct 26–31 at 1.0%: 1.424658¢); Dad's hand check matches; PROGRESS Nov 1)
- [x] A 1-month GIC matures on the right day with the right interest, rounded up (2026-11-22: the test kid's GIC #4, $30.00 at 2.5% opened Oct 15, matured Nov 15 at the 4:30 pm run with $0.07 = $30.00 × 2.5% × 1/12 = $0.0625 rounded up, posting `gic_interest:4`; checked read-only)
- [x] The maturity banner appears; with no choice for 7 days, the money moves to savings (2026-11-22: Home showed "Choose what happens next by Nov 21" from Nov 15 (Dad); no choice made; the Nov 22 4:30 pm run on nightly v5 moved the $30.07 to savings, `gic_release:4` and `gic_release:4:savings` dated Nov 22, one "Your GIC money is in savings" notice, reconcile ok; the waiting $30.07 earned the savings rate from Nov 15; checked read-only)
- [x] Breaking a GIC early shows the warning, returns the principal and pays no interest (2026-11-30, on production as the test kid (Dad), 7:23 pm: GIC #6, $10.00 for 6 months at 4.00% from Oct 17. The warning read "Moving money out of this GIC before it's ready means you lose all $0.05 of interest earned so far. If you wait until Apr 17, 2027, it earns $0.20."; the summary "Take your 6-month GIC out early?" with "You give up the $0.05 of interest it has earned so far."; then "Done. Your $10.00 is in savings." Checked read-only afterwards: GIC #6 `broken`, #2 still active; move request #47 settled; exactly two ledger lines, #64 GIC −$10.00 (`gic_break:6:gic`) and #65 savings +$10.00 (`gic_break:6:savings`), each noted "Broke a 6-month GIC early: your $10.00 came back, and the $0.05 of interest earned so far was given up."; no interest line for #6; savings $85.18 → $95.18; withdrawal #40 still waiting with its $5.00 hold)

**Phase 1, live: stock funds**

- [x] A buy in each fund settles at the next market close (a Friday-evening request settles Monday) (2026-11-09: TSX fund #26, placed Nov 2 at 2:22 pm, settled at that day's 3:00 pm close; Nasdaq-100 fund #35, placed Nov 4 at 5:45 pm after the cutoff, at Nov 5's close; Dow Jones fund #37, placed Fri Nov 6 at 3:02 pm after Friday's close, at Monday Nov 9's close. The day was right each time; #35's and #37's stored closes were a few cents off the official ones and are on the price fix's correction list; PROGRESS Nov 2–9)
- [x] Only one trade per fund per day is allowed (2026-11-04: Dad, as the test kid on production, Nov 3 about 9:00 pm: after that morning's TSX fund sale (request #32), a second TSX fund trade was refused with "already traded today", and no request was created; PROGRESS Nov 3–4)
- [x] Settlement times read 2:00 pm in Alberta in summer and 3:00 pm in winter (4:00 pm Toronto), and a 2:30 pm winter request settles the same day (2026-11-03: in October request #22 settled at the 2:00 pm close (Oct 27); from Nov 1 Alberta stays at UTC−6, so the 💡 line reads 3:00 pm (Dad, Nov 1), and request #26, a TSX buy placed at 2:22 pm Nov 2, between the old and new cutoffs, settled the same day at the 3:00 pm close, $57.23, 0.17473354 units; PROGRESS Nov 2)
- [x] A partial sell works, and proceeds land in savings (2026-11-03: request #32, $10.00 of the TSX fund sold at 9:24 am, settled at the Nov 3 close: 0.17621145 units × $56.75, $10.00 into savings; PROGRESS Nov 3)
- [x] Each fund’s value tracks its ETF (DIA, QQQ, XIC) to the cent (2026-11-24: a fund's price is its ETF's close, and value = units × close. After the price fix every stored close Oct 19 – Nov 20 matches Yahoo's Close to the cent (75 fund-days, checked Nov 21), and the first confirmed closes, Nov 23 (DIA $495.80, QQQ $651.03, XIC $54.50), matched Yahoo (Dad, Nov 24); XIC matched every day throughout; PROGRESS Nov 21–24)
- [x] The standard note appears on a day a fund moves more than 2% (2026-11-24, production `notes`, read-only: 21 automatic notes Oct 16 – Nov 23, each with the standard words, for example Nasdaq-100 Nov 20, −5.67% (645.04 → 608.45), "Big drop today. This happens a few times a year. Long-term, markets have recovered." and Nov 23, +7.0%, "Big jump today…". Every official move over 2% in that time has its note; one note too many, the Dow on Nov 20, written from the old wrong close (−2.02%; the official move is −1.98%); PROGRESS Nov 24, the ACCEPTANCE review)
- [ ] A quarterly dividend posts correctly (live, or in the time machine if no quarter falls in the solo beta)

**Phase 1, live: rates and settings**

- [x] A savings rate change sends the notice, with the 7-day default, and applies on its effective date (2026-10-29: Dad saved 2.0% → 1.0% on Oct 19, effective Oct 26, 7 days ahead; the kid had the notice that evening and "The new savings rate is now 1.0%" on Oct 26; backup `37e9784` shows Oct 25 at 2.000% and Oct 26 and Oct 27 at 1.000% (rate 12), each day once; PROGRESS Oct 26–29)
- [x] Existing GICs keep their locked-in rate after a GIC rate change (2026-11-22: the 1-month GIC rate went to 5.0% for the special Oct 26 – Nov 1 (rate 20) and back to 2.5% on Nov 2; GIC #4, a 1-month GIC bought Oct 15 at 2.5%, kept 2.5% through both changes and matured Nov 15 with $0.07 ($30.00 × 2.5% × 1/12 = $0.0625, rounded up); read-only, PROGRESS Nov 22)
- [x] A special switches back to the regular rate on its end date (2026-11-03: the 1-month GIC special at 5.0%, Oct 26 to Nov 1; the rate is 2.5% from Nov 2, "The 1-month GIC special has ended" arrived Nov 2 at 4:30 pm, and Buy / Sell shows 2.5% with no Special tag; PROGRESS Nov 2)
- [ ] A deposit-cap change reaches both girls with a notice

**Phase 1, live: safeguards and backups**

- [x] `select * from public.check_time_rules();` on production shows no ok = false rows (2026-10-10, RUNBOOK production setup step 6)
- [x] 30 nights in a row with zero reconciliation mismatches (2026-11-08: Oct 10 to Nov 8, one reconcile run a night, each ok with no problems and no new alerts, and no mismatch alert ever raised (read-only from production). The two deliberate test nights behaved as designed: Oct 27, the skipped night, reconciled in the Oct 28 catch-up; Oct 29, the missing-close test, reconciled at 9:30 pm, its missing-price alerts 5–7 being the test itself; PROGRESS)
- [x] A deliberately skipped night is caught up the next run, with no duplicate postings (2026-10-29: the nightly timer off Oct 26–28, so Oct 27 never ran; Oct 28's 7:30 pm run caught up one day at a time: Oct 26's interest, then Oct 27's jobs and Oct 28's, each once and ok (job_runs 312–335), reconcile ok; the $10 test buy (request #22) settled at Oct 27's close, XIC $57.76, not Oct 28's; no posting key, interest day or job-day twice; interest right across the rate change: Oct 25 at 2.000%, Oct 26 and 27 at 1.000% (backup `37e9784`); PROGRESS Oct 26–28)
- [x] A simulated price-service outage makes trades wait rather than settle on an old price (2026-10-29: the time machine's late closes, compared to the cent with the reference model on every push: the Nasdaq-100's Sep 14, 2027 close a day late with a $100 buy waiting (`tB4`), and the Dow's Dec 31 close five days late with a sale waiting through the Jan 1–4 runs (`tA_late`), each settling at its own day's close (`scripts/timemachine/prices.ts` `LATE_CLOSE`, `LATE_CLOSE_2`); the local end-to-end test "a price-service outage" (`e2e/nightly.spec.ts`): the made-up source down for a night, the buy waits with nothing posted, the other jobs run, then it settles at its own day's close with nothing twice; and production on Oct 28–29: request #22 waited two days without a close and settled at Oct 27's, and Oct 29's missing closes raised alerts 5–7 before the run stored them; PROGRESS)
- [x] A test alert reaches Dad’s dashboard and email (2026-10-10: Send test alert, email arrived, Dashboard alert acknowledged)
- [x] Production has a few nights of real closes for DIA, QQQ and XIC, and about two years of history for the graphs (DIA and QQQ Oct 12–14, XIC Oct 13–14, 2026, the TSX closed for Thanksgiving on Oct 12; backfill: 100 daily closes and weekly closes back to Oct 11, 2024)
- [x] A close still missing at 10:00 pm Alberta time alerts Dad, and the alert clears itself when the close arrives (2026-11-24, re-tested on nightly v5: the nightly timer off from Nov 23 at 9:53 pm until Nov 24 at 9:48 pm; the 10:00 pm check raised `missing_price` alerts 8, 9 and 10 for the Dow Jones, Nasdaq-100 and TSX Nov 24 closes at 10:00:00, and each cleared itself as its close was stored: 10:00:07, 10:00:19, 10:00:32; no close fetched before 10:00 pm; reconcile ok, "Nightly done?" true, no alert open; PROGRESS Nov 24. Reworded by the price fix: 9:00 pm → 10:00 pm, after the 9:00 and 9:30 pm tries. Before: ticked 2026-10-29 at 9:00 pm: the nightly timer off until 9:13 pm; the 9:30 pm check raised `missing_price` alerts 5, 6 and 7 for the Dow Jones, Nasdaq-100 and TSX Oct 29 closes at 9:30:00, and each cleared itself as its close was stored: 9:30:03, 9:30:15, 9:30:28; PROGRESS Oct 29)
- [x] The morning health check is green on a normal day, and fails (emailing Dad) when anything is open (green Oct 13 and 14, 2026; red with GitHub's email on Oct 12, when a `backup_failed` alert was open)
- [x] The daily backup commits to GitHub every day, and the copy on Dad’s computer updates (2026-11-24: big-bucks-backups has a backup commit on every Alberta day from Oct 10 to Nov 24, 46 of 46, none missing; OneDrive `Big Bucks backup\last-sync.txt`: "Synced 2026-11-24 21:52. Newest backup: … Backup 2026-11-25 …", the newest commit; the Task Scheduler task "Big Bucks backup copy": daily 9:30 am, last result 0, no missed runs; PROGRESS Nov 24, the ACCEPTANCE review)
- [x] The Download backup button produces a complete zip (2026-10-10, on Dad's phone: csv and json folders, manifest.json, README.txt)
- [ ] The project has never paused
- [x] “Something looks wrong?” sends Dad a question, and his reply shows in her history (2026-12-01, on production, test kid and Dad: she asked on her "Broke a GIC early" line at 6:07 pm; the Dashboard showed "2 things waiting"; Dad answered from Approvals at 6:09 pm; she saw "Dad answered your question", the answer on the line, and the question under "Your questions". Checked read-only: question #1 on ledger line #64, `answered`; her notice #128 (`question:1`), read at 6:10 pm; Dad's log #115 "Answered Test Kid's question."; no money moved, and withdrawal #40 still waiting for the Dec 4 expiry)

**Phase 2**

- [x] Wish list items can be added and reordered, and become goals only after 7 days (2026-10-25: Dad on production as the test kid: the day-7 "Still want this?" made a goal, shown on Home with its progress bar; the second wish showed "Can be your goal from …"; Move up kept its order after reopening the app, the goal unchanged, and moving back worked; PROGRESS Stage 9)
- [ ] Theme colours and avatars save and show everywhere
- [ ] Badges unlock at the right moments, with their accessories
- [ ] Inflation view numbers match a hand check
- [ ] Monthly statements match the ledger
- [x] What-if, compare the markets and the reflection prompt work (2026-11-03: what-if and compare the markets on Dad's Oct 24 phone test (Stage 11 step 9); the reflection prompt on Nov 3: after request #32's sell, "Why did you sell?" with "Mom and Dad can see this. You can skip this.", saved, and the row is stored with the sale, read by her history and View as; PROGRESS Nov 3)

**Ready for the girls’ launch when**

- [ ] Every box above is ticked in the solo beta
- [ ] A try-it session was held with each girl, and what confused her is fixed
- [ ] The database is reset to a clean start, with no test history
- [ ] Backups, alerts and the nightly checks all run on the clean project

**Ready for version 2 when**

- [ ] Every box above is ticked
- [ ] No open bugs affect money
- [ ] At least two monthly money meetings have been held
- [ ] Each girl can explain the three options and why she chose her mix
- [ ] The girls are asking for more

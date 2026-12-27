# Production session 2: Sat Jan 2, 2027 (block 2)

Written 2026-12-26 on `block-2`, after a full dry run on a local copy of production (results at the end). The wider plan is `stage-12-plan.md`, section 3. **Each step waits for Dad's OK before the next.**

**The window:** nothing changes production before **11:45 am**, and everything is finished before **4:00 pm** (Alberta time). If step 5 (the push) hasn't started by **2:30 pm**, stop and do the session on Sun Jan 3 instead, same hours. Monday's dividend must run on code that has had at least one clean evening, or on the old code.

## What ships

| Part | Change |
|---|---|
| Database | 26 migrations, listed in step 4. The last one adds `mark_launched()`, which does nothing until Dad runs it on Jan 9 |
| App (GitHub Pages) | The new graphs, What if? as its own tab, Total worth, Cancel this trade, Unlock, Fix a close typed twice, recent alerts |
| Edge Function `nightly` | v5 → **v6**: one day per database call, and a warning when a call passes 4 seconds |
| Edge Function `kid-login` | v2 → **v3**: same behaviour, its logic moved to a tested file |
| Edge Functions `health`, `download-backup` | **Not deployed.** `health` shares a file that gained new code, but uses none of it. They must still say v6 and v1 afterwards. |

## Before the day (by Thu Dec 31)

- [ ] `block-2` reviewed and merged into `main`; the release candidate passes everything (full suites, end-to-end twice, time machine, `rollback:check`), and CI is green on that exact commit. (Dec 26: every check passed on `6efacc8`, and it is merged. Tick this once CI is green on main's commit.)
- [x] **Nightly v5 tested against the new database** (Dec 26): `npm run rollback:check` now puts v5's code (`cc39128`) in front of block 2's database: 13 of 13.
- [x] **The restore gap fixed** (Dec 26, see "The last resort" below): a restore into a new Supabase project no longer leaves anything open, and the restore drill fails if it does.
- [ ] Moose is available on Jan 2 to review the dry run.

## Morning (read-only, any time)

1. **`main`:** clean, equal to GitHub, CI green. Write down the commit: `________`.
2. **Friday's run (Jan 1):** December's savings interest posted once (9¢ expected for the test kid if nothing else changes), no closes (both markets closed), no missing-price alert, reconcile ok, no open alerts.
3. **The rollback record.** Run this and fill in the table:

   ```powershell
   npx supabase functions list
   ```

   | Function | Expected now | sha256 starts | Full sha256 on the day | Code to go back to |
   |---|---|---|---|---|
   | nightly | v5 | `2579c797` | | `main` before block 2: `cc39128` |
   | kid-login | v2 | `804f992e` | | `cc39128` |
   | health | v6 | `309a7394` | | not deployed |
   | download-backup | v1 | `adbfabff` | | not deployed |

   If a version or sha256 differs, stop: something was deployed that isn't in the notes.
4. **The Pages record:** the last deploy should be run **#11** (`7166090`). Write down its number and commit: `________`.

## After 11:45 am

### Step 1. Backup by hand
The `big-bucks-backups` repo → **Actions** → **Backup** → **Run workflow** → **Run workflow**. Wait for green. Write down the commit and its row counts: `________`.

Do this even if there's already a backup today. On several December days the day's backup ran at about 2 am, so "today's backup" can be 10 hours old.

### Step 2. Check the folder
In `C:\Dev\Big-Bucks`, on `main`, at the commit from the morning:

```powershell
git status -sb
```

### Step 3. Dry run
```powershell
npx supabase db push --linked --dry-run
```

### Step 4. Moose reviews the list ✋
It must show **exactly these 26, in this order, and nothing else**:

1. `20261201000000_big_market_days.sql`
2. `20261201010000_why_cards.sql`
3. `20261202000000_recent_alerts.sql`
4. `20261202010000_selling_lines.sql`
5. `20261203000000_matured_notice.sql`
6. `20261203010000_late_decline.sql`
7. `20261203020000_mom_or_dad_refusals.sql`
8. `20261203030000_agreement_title.sql`
9. `20261203040000_nightly_timing.sql`
10. `20261203050000_house_rules_refusal.sql`
11. `20261204000000_reconcile_linear.sql`
12. `20261209000000_trade_failed_kind.sql`
13. `20261209000100_stuck_trades.sql`
14. `20261209000200_dashboard_stuck_trade.sql`
15. `20261209000300_job_failed_alerts.sql`
16. `20261209000400_login_unlock.sql`
17. `20261209000500_hidden_columns.sql`
18. `20261209000600_reconcile_label.sql`
19. `20261211000100_ceil_div_guard.sql`
20. `20261211000200_close_fix_twice.sql`
21. `20261211000300_close_fix_revisions.sql`
22. `20261211000400_sale_fixed_flag.sql`
23. `20261212000100_close_fix_dividend_parts.sql`
24. `20261212000200_stuck_trade_fixes.sql`
25. `20261218000000_fund_paid.sql`
26. `20261226000000_mark_launched.sql`

Any migration added after Dec 26 joins this list, and the dry run on a production copy is repeated. **Wait for Moose's OK and Dad's OK.**

### Step 5. Push
From here until step 6 is finished, **don't use Fix a close**: the old app calls a function that no longer exists.

```powershell
npx supabase db push --linked
```

Two lines to look for:
- `close_fix_lines: 3 fixes made before revisions filled in as revision 1, all matching the ledger.`
- `close_fix_dividend_parts: 0 dividend amounts from earlier fixes filled in.`

Then check that all 26 show on both sides (94 in all):

```powershell
npx supabase migration list --linked
```

### Step 6. Pages, straight after
GitHub → **Big-Bucks** → **Actions** → **Deploy to GitHub Pages** → **Run workflow** on `main`. When it's green, Buck checks that the live app is the new one. Write down the run number: `________`.

### Step 7. The two Edge Functions
```powershell
npx supabase functions deploy nightly kid-login
```

```powershell
npx supabase functions list
```

Expected: **nightly v6** and **kid-login v3**, both ACTIVE; health still v6 and download-backup still v1, with the same sha256 as this morning. Write down the two new sha256 values: `________`, `________`.

**Straight away, sign out and in again as the test kid** with the right PIN. This is the check that kid-login v3 works.

### Step 8. Read-only checks (Buck)
- Ledger row count and last row, and the test kid's balances: the same as step 1's backup.
- `close_fix_lines` has 3 rows (requests 17, 35 and 37); `close_fix_dividend_parts` has 0.
- Reconcile is clean, with no new alerts.
- Anonymous visitors can run only `ping`, and can read no table. `ops/restore/check-permissions.sql` only reads: run it in the SQL Editor, and it must finish without an error.
- `launched_at` isn't set. **Don't run `mark_launched()` today.** It would refuse anyway, because there's been no reset.

### Step 9. Phone checks (Dad)
Close and reopen the app first, so it loads the new version. At phone, tablet and desktop sizes.

**As the test kid:**

| Look at | It should show |
|---|---|
| **Bottom tabs** | Home, Graphs, What if?, Buy / Sell, Wish List: all five fit, nothing cut off |
| **Graphs: tabs** | One row: Total worth, Mix, GICs, Funds |
| **Total worth** | Two lines, what she's worth and "You put in", with the gap between them; "Worth now", "You put in", "Your money earned". Tap **Earned**: one line that doesn't jump on deposit days |
| **How each option grew** (lower on Total worth) | The time buttons (1M, 3M, 6M, 1Y, All) move both cards |
| **Funds** | A dashed line "You paid $… a unit" at each fund; buys and sells marked; the "price fixed" labels on #17, #35, #37; Compare the markets at the bottom |
| **Tap a chart** | The figures for that day, and no black outline |
| **What if?** | Four amounts: What you have, All in savings, All in 1-year GICs, All in the Nasdaq-100 fund. Then "Different choices do better at different times. Nobody can know ahead of time." |
| **Large text** | Turn Android's large text on, and look again at the tabs, Home and Graphs |

**As Dad:**

| Look at | It should show |
|---|---|
| **Dashboard** | "No alerts in the last 24 hours." (or the ones you expect) |
| **Fix a close** | Two boxes for the close. The button stays grey until both are filled. **Don't press yes.** |
| **Cancel this trade** | **It won't be there, and that's right.** It shows only on an alert for a trade that couldn't go through, and production has none. Don't try to cause one. Look at it on the local demo instead (`e2e/stuckTrade.spec.ts` makes one): "Cancel …'s trade?", a reason box, "Yes, cancel the trade". |
| **Unlock** | It shows only while a kid is locked out, so do the test below. |

**The Unlock test (5 minutes, test kid only):**
1. Sign the test kid out, and enter a wrong PIN 5 times. She sees "Too many tries in a row, so this login is taking a break. Try again in 15 minutes, or ask Mom or Dad for help."
2. As Dad: **Settings** → **Logins** → "Locked out after too many wrong PINs." → **Unlock** → **Yes, unlock**. It says "Done. … can sign in again with her own PIN."
3. As the test kid: her **usual PIN** works straight away.
4. As Dad: the lockout alert (in the Dashboard's **Test accounts** fold) has settled by itself.

### Step 10. Finish before 4:00 pm
1. **Backup** by hand again, green. Its ledger count equals step 1's.
2. **Health check** → **Run workflow** (leave **Send test alert** unticked), green.

## That evening, and Sunday (read-only)

- **After 5:00 pm on Saturday** (no closes on a weekend, so the run finishes early): every job ok once, reconcile clean, `slowest_call_ms` well under 4,000, no open alerts.
- **Sun Jan 3, 7:15 am:** the backup and health check are green. **Sunday evening:** the same checks as Saturday.
- **Mon Jan 4:** the dividend. The check is on **Tue Jan 5** (`stage-12-plan.md`, section 6).

## If a step fails

**The rule:** stop at that step, change nothing else, and tell Buck. Don't run a command a second time to see if it works.

| What failed | What it means | What to do |
|---|---|---|
| **1. Backup** | Nothing has changed | RUNBOOK, "A backup failed". No green backup, no session. |
| **3–4. The list is different** | Nothing has changed | Stop. Something extra, or missing, means `main` or production isn't what we think. |
| **5. The push stops part-way** | Each migration is all or nothing. The ones before it are in; that one and later ones aren't | Run `migration list --linked` (read-only) to see where it stopped, and copy the error. The old app and nightly v5 are expected to keep working on a part-pushed database, except Fix a close from #20 on. **Never** use `migration repair`. The fix is a new, reviewed migration. If it can't be ready by 3:00 pm, leave it, deploy nothing, and carry on Sunday. |
| **5. It stops at #21 or #23, "backfill: … doesn't match"** | A past fix doesn't match the ledger, so the migration refused, as designed | Stop. No money moved. Buck and Moose compare the parent log with the ledger. This passed on the Dec 26 copy, so something has changed since. |
| **6. Pages fails** | The database is new and the app is old. Everything works except Fix a close | Run the deploy once more. If it fails again, leave it and fix it Sunday. **Don't use Fix a close until it's deployed.** |
| **6. The new app is broken** | | Re-run the previous deploy: **Actions** → **Deploy to GitHub Pages** → run **#11** → **Re-run all jobs**. The old app then runs on the new database (without Fix a close). |
| **7. nightly deploy fails, or v6 misbehaves** | v5 runs the same jobs | Go back to v5 (below), **before 4:00 pm**. |
| **7. The test kid can't sign in** | kid-login v3 is broken | Go back to v2 (below) straight away. |
| **8. A balance changed, or reconcile isn't clean** | Serious | Stop everything. Don't deploy, don't fix. Buck and Moose look at it read-only. |
| **9. A screen looks wrong** | Usually only looks | Note it with a screenshot. A wrong **number** counts as step 8. A wrong **look** waits for a later fix. |
| **That evening: a job failed, or reconcile found something** | | Decide on Sunday between noon and 3:00 pm, so Monday's dividend runs on known-good code. |

### Going back to the old Edge Functions

```powershell
git worktree add ../bb-rollback cc39128
```

```powershell
Set-Location C:\Dev\bb-rollback
```

Then deploy only the one that failed. The project has to be named, because the new folder isn't linked:

```powershell
npx supabase functions deploy nightly --project-ref qcjplrvbpqdvmoundipw
```

```powershell
npx supabase functions deploy kid-login --project-ref qcjplrvbpqdvmoundipw
```

The version number goes **up** (nightly v7), not back to 5. What matters is that the code is the old code.

### Going back to the old reconcile check
Only if the new check (#11) is the problem. `supabase/rollback/reconcile_previous.sql` swaps the old one back. It becomes a new migration, reviewed and pushed like any other. No money moves.

### The migrations themselves
They stay. Nothing is un-migrated: a problem is fixed with a new migration.

### The last resort: rebuilding from step 1's backup
RUNBOOK, "Rebuilding production from a backup". On Dec 26 a restored copy came back with every balance right but **open to anyone**: a new Supabase project gives anonymous visitors access by default, and a backup can't carry the fact that production switched that off. Fixed the same day: every restore now starts with `ops/restore/prelude.sql`, which switches it off, and ends with `ops/restore/check-permissions.sql`, which cancels the whole restore if anything is open. The restore drill does both, and compares every permission with the backup's.

Production itself was never affected: anonymous visitors can run only `ping`.

## The dry run on Dec 26 (local, from backup `e53928a`)

- **Restore:** 43 of 43 tables and all 10 balances match.
- **The 26 migrations:** all applied, in order (run again that evening, once `mark_launched()` was added). The ledger, balances, accruals, requests, prices, GICs and parent log were identical before and after.
- **Fill-ins:** `close_fix_lines` 3 of 3, matching ledger rows 47, 48 and 49. `close_fix_dividend_parts` 0, which is right because production has never paid a dividend. So **the second fill-in had nothing real to work on**; only its tests exercise it.
- **Schema:** the upgraded copy is identical to a database built from all 94 migrations, all 755 permission lines included.
- **Permissions check:** PASS after the restore, after the migrations, and after the launch rehearsal.
- **Launch rehearsal on the same copy:** `mark_launched()` refused before the reset; the reset cleared 504 rows from 22 tables; it refused again after a sign-in by the test kid; then it launched once, and refused a second time. The reset was then off for good.
- **Old and new reconcile:** identical on all 74 days from Oct 13 to Dec 25, with no problems.
- **Database suite** (before `mark_launched()` was added): 2,950 of 2,950 (one is Fable's to-do) on the upgraded schema with starting rows. It can't pass with production's own rows in place, because the tests expect an empty database (42 of 76 files stop or miscount).
- **Run forward to Jan 12 on production's rows, with made-up closes:** 18 nights, all reconciled clean. December's interest 9¢, GIC #2's interest 15¢, and three dividends on Jan 4.

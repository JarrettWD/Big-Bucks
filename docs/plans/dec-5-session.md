# Production session 1: Sat Dec 5 (block 1)

Written 2026-11-30 from the freeze candidate (main at the merge of block-1). The full plan is `docs/plans/stage-12-plan.md`, section 3. **Each step waits for Dad's OK before the next.** Nothing changes production before 11:45 am, and everything is finished before 4:00 pm.

## What ships

**Six migrations** (production has everything up to `20261114000000`, checked read-only on Nov 30):

| Migration | What it does | Money? |
|---|---|---|
| `20261128000000_agreement_v2.sql` | Adds agreement version 2 ("matures", "Mom or Dad"), tells the test kid her agreement changed, and gives `save_onboarding_step` the "Mom or Dad" wording. | No |
| `20261128010000_tsx_2027_new_year_confirmed.sql` | Marks TSX's Jan 1, 2027 holiday confirmed (one row). Trading days don't change. | No |
| `20261128020000_inflation_total.sql` | `kid_inflation` and `kid_rate_help`, read-only (the inflation switch). | No |
| `20261128030000_passed_deadlines.sql` | `expire_ran_today` (new, read-only), `parent_inbox`, `trade_options` and the `gic_positions` view (the greyed deadline cards). | No |
| `20261128040000_fund_chart_fixed_trades.sql` | `fund_chart` (read-only) and one glossary entry (the fixed-trade labels). | No |
| `20261129000000_closure_preview.sql` | `parent_change_preview` gains the closure preview (rolled back, never writes). | No |

**No Edge Function changes.** Production should still show nightly v5, health v6, kid-login v2 and download-backup v1, the same as Nov 30.

**The front end** goes to GitHub Pages from main.

**The backups repo** gets the Alberta-date label (`ops/backup-repo/scripts/backup.ts` and its test). `sync-backup.ps1` is unchanged, so there's no review-and-install.

## Morning (read-only, any time)

1. **main:** clean, equal to GitHub, and CI green on that exact commit.
2. **Rollback record:**
   - `functions list`, expected: nightly v5 `2579c797…`, health v6 `309a7394…`, kid-login v2 `804f992e…`, download-backup v1 `adbfabff…`;
   - the current Pages run number and its commit.
3. **Withdrawal B (#40):** Dec 4's run expired it and released its $5.00 hold. That ticks the "expires after 7 days" box.
4. **Fri Dec 4's run** was clean: reconcile ok, no open alerts.
5. **GitHub token:** saved as expiring **Oct 13, 2027**, read from Vault on Nov 30. That's well after Jan 31, so nothing to do; the check confirms it hasn't changed.

## After 11:45 am

1. **Backup by hand:** big-bucks-backups → **Actions** → **Backup** → **Run workflow**. Record its row counts.
2. **Dry run:** `npx supabase db push --linked --dry-run`. It must list exactly the six migrations above, in that order, and nothing else. Dad reviews.
3. **Push:** `npx supabase db push --linked`, then `npx supabase migration list --linked` shows all six on both sides.
4. **Pages:** GitHub → Big-Bucks → **Actions** → **Deploy to GitHub Pages** → **Run workflow** on main. Confirm the live bundle's name matches the build.
5. **Backups repo:** copy `ops/backup-repo/scripts/backup.ts` and `backup.test.ts` into `C:\BigBucksBackup\big-bucks-backups\scripts\`. Commit as Dad and push. Claude shows the diff first.
6. **Read-only checks:**
   - agreement version 2 is the current one, and the test kid has "Your Big Bucks agreement has changed";
   - TSX Jan 1 is confirmed;
   - reconcile is clean, and there are no new alerts.
7. **Phone checks (Dad), at phone, tablet and desktop sizes:**
   - the inflation switch;
   - **Fix a close** keeps focus while you type a price (**don't press yes**);
   - the Graphs fixed-trade labels on the test kid's Dow and Nasdaq-100 (#17, #35, #37);
   - **Record a market closure** opens and its preview works (**don't record**);
   - the test kid's Home asks her to sign version 2.
8. **Backup by hand again; the health check is green.** Done before 4:00 pm.
9. **That evening, after 9:30 pm (read-only):** the nightly run is clean.
10. **Sun Dec 6, 7:00 am:** the first backup labelled by the Alberta date, `Backup 2026-12-06`.

## Rollback

- **Pages:** re-run the previous deploy (its run number is in the morning record).
- **Migrations:** they are additive, read-only functions and data, and safe to leave. A bad one is fixed by a new migration on Sun Dec 6 before 4:00 pm, never during the freeze.
- **Backup label:** revert the commit in big-bucks-backups.

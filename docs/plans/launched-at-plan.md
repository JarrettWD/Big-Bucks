# Plan: setting `launched_at` on launch day

Written 2026-12-26 for Dad and Moose. **Decided the same day: `mark_launched()`** (the last section), built as `20261226000000_mark_launched.sql` for the Jan 2 session. The one-off migration below wasn't built; it's kept as the record of what was considered. The Jan 9 steps are in `jan-9-launch-script.md`.

## Why

`launched_at` marks the launch. Once it's set, `prelaunch_reset` can never run again, so nobody can clear the girls' real history. Today there's no good way to set it: no screen offers it, `set_setting` needs a parent sign-in that the SQL Editor doesn't have, and a direct insert would skip the parent log.

## The migration Dad asked for

One file, `20270109000000_launched_at.sql`. It's a single block that does all of this or none of it:

1. **Not production** (no `is_production` mark): it does nothing and says so. Local copies, CI, the demo and the time machine all run every migration, and they must stay resettable.
2. **`launched_at` already set:** it refuses. "Big Bucks has already launched; the launch time can't change."
3. **No pre-launch reset in the last 2 hours:** it refuses. This is what keeps it in its place, right after the reset.
4. **Anything in the ledger, any request, or any account that isn't a test account:** it refuses. The reset must be the last thing that happened.
5. **Not exactly one parent login:** it refuses, because the parent log needs to say who did it.
6. **Then it writes two rows:** the `launched_at` setting (the time in Alberta, effective today) and a parent log entry, "Launch time set to 2027-01-09 12:40."

It moves no money. It can't run twice, for two separate reasons: Supabase records it as applied, and the block itself refuses.

### The trap: when the file may reach `main`

A migration on `main` goes out with the **next** push, whatever its date says. If it were on `main` on Jan 2, that push would try to run it a week early. Rule 3 would refuse it, but the session would end in an error.

So it lives on its own branch, `launch-day`, cut from `main` **after** the Jan 2 session. It merges into `main` on the **morning of Jan 9**, and CI must be green before 11:45 am.

### Tests first

Each on a copy that rolls back:

| Case | Expected |
|---|---|
| Not marked as production | Nothing written, no error |
| Production, reset 5 minutes ago | One setting, one parent log row, with the right time and parent |
| Run a second time | Refused, still one of each |
| No reset, or one from 3 hours ago | Refused, nothing written |
| A ledger row, a request or a girl's account exists | Refused, nothing written |
| Two parents, or none | Refused, nothing written |
| Afterwards | `prelaunch_reset` refuses, and `set_setting('launched_at', …)` refuses |

Plus the full suites, because every database runs the file.

## Where it fits on Jan 9

| | Step | Who |
|---|---|---|
| Morning | Merge `launch-day` into `main`, push, CI green | Buck, on Dad's OK |
| After 11:45 | 1. Backup by hand, green | Dad |
| | 2. `prelaunch_reset('clear the test history')` in the SQL Editor | Dad |
| | 3. Read-only: cleared tables empty, kept ones unchanged | Buck |
| | **4. `db push --dry-run`: exactly one migration, `20270109000000_launched_at.sql`** | Buck; Moose checks |
| | **5. `db push`** | Buck, on Dad's OK |
| | **6. Read-only: one `launched_at`, one parent log row. Then `prelaunch_reset` again: it must refuse** | Buck, then Dad |
| | 7. The girls' accounts, then Part 1 of the launch script | Dad |

**If step 5 refuses or fails,** nothing was written. Don't make the girls' accounts. Read the message:
- "no reset in the last 2 hours": take a new backup, reset again, push again;
- anything else: stop and ask.

Until `launched_at` is set, a reset is still possible, so **no girl signs in before step 6 passes**.

## The rehearsal, Jan 5–8 (local only)

1. Restore the newest backup into the drill copy and keep it: `npm run restore:drill -- <backup folder> --keep`. It must PASS, permissions included. The copy carries production's `is_production` mark, so it behaves like production.
2. **Fill in the list of applied migrations on the copy.** A backup doesn't hold that list, so without this a push would try to run all of them. This is local only, by hand, from `main`'s file names.
3. Record a hand backup on the copy, the way the Backup workflow does, so the reset's 2-hour rule passes.
4. Push **before** the reset: it must refuse.
5. Run the reset, then the dry run (exactly one migration), then the push, all against `127.0.0.1:55322`, **never** `--linked`.
6. Check both rows, then the reset (refuses), then the push again (nothing to do), then the file run directly (refuses).
7. Carry on with the launch script on the copy: two made-up accounts, the nine switches, the 18, 18, 2 check.
8. Write down how long each step took, and delete the copy.

## A simpler way to consider (Buck's recommendation)

Put the same rules in a function, `public.mark_launched()`, owner only, and ship it in the **Jan 2** push as a 26th migration. On Jan 9 Dad runs one line in the SQL Editor, right after the reset, in the same window:

```sql
select public.mark_launched();
```

| | One-off migration | `mark_launched()` |
|---|---|---|
| On launch day | Merge, CI, dry run, Moose's check, push | One line, beside the reset |
| Reaching production too early | Has to be kept off `main` until Jan 9 | Can't happen: it does nothing until it's called |
| Tests | A special script, since a migration can't be called again | Ordinary database tests, in CI on every push |
| Cost | None on Jan 2 | Jan 2's list becomes 26, so the dry run on a production copy is repeated |

It follows the pattern already used for `mark_production()` and `prelaunch_reset()`. The rules, the parent log row and the rehearsal stay the same.

## As built

- The same rules, plus two kinds of activity the plan didn't name: an account whose setup has begun, and any parent action since the reset.
- It doesn't need the production mark, so it can be rehearsed on a local copy.
- Rehearsed on a restored production copy on Dec 26. The full launch-day rehearsal, girls' accounts included, is still to do on Jan 5–8.

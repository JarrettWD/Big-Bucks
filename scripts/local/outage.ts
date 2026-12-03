// `npm run outage`: block 2, M1's large-data outage test (Dad, 2026-11-28 and 11-30), on the LOCAL
// database only (made-up data; production is never touched).
//
// 1. Resets the local database and builds about two years of history for three made-up kids:
//    deposits and withdrawals through the real kid and parent functions, GICs (bought, matured,
//    moved to savings), fund buys and sales, daily interest, monthly interest on every 1st,
//    quarterly dividends and splits as the real jobs post them (run_daily, one day per call).
//    To build two years in minutes, each history day's reconcile is recorded without being run,
//    except once a quarter, when it really runs (and must be clean): that shows how its time grows.
// 2. Then an outage: nothing runs for two weeks, across a 1st (interest) and a quarter's first
//    business day (dividends). Then the real nightly Edge Function is called the way the timer
//    calls it, until the night is done. It now does one day per database call.
// 3. Checks: every day's jobs ran exactly once, every outage day was reconciled against the
//    whole history and was clean, nothing posted twice, the month's interest and the quarter's
//    dividends are there, and the slowest database call stayed under 4 seconds (more is a
//    failure to investigate, never a flaky retry: Dad, 2026-11-30).
// 4. Writes the result to test-results/outage-report.md and resets the local database again
//    (add `-- --keep` to keep it).

import { execSync } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';
import { addDays, at, daysFrom, type Day } from '../timemachine/model/calendar.ts';
import { buildHistory, KIDS } from './history.ts';
import { connectLocal } from './local.ts';

const HISTORY_FROM: Day = '2026-03-23';
// `-- --until=YYYY-MM-DD --history-only --keep` builds a shorter history and stops there, for
// profiling one day's reconcile (Dad, 2026-12-02). The outage then isn't run.
const UNTIL = process.argv.find((a) => a.startsWith('--until='))?.slice('--until='.length);
const HISTORY_TO: Day = UNTIL ?? '2028-03-20';
const HISTORY_ONLY = process.argv.includes('--history-only');
const OUTAGE_TO: Day = '2028-04-04'; // Apr 1 (interest), Apr 3 (Q2 dividends): both inside
const LIMIT_MS = 4000;
const URL = 'http://127.0.0.1:44321/functions/v1/nightly';
const KEY = 'local-nightly-key-for-this-computer-only'; // supabase/config.toml, this computer only

async function main(): Promise<void> {
  const keep = process.argv.includes('--keep');
  const first = await connectLocal();
  await first.db.close();
  console.log('Resetting the local database (this wipes local data, never production)…');
  execSync('npx supabase db reset', { stdio: 'ignore' });
  const { db } = await connectLocal();
  const report: string[] = [];
  const failures: string[] = [];
  const check = (ok: boolean, line: string) => {
    report.push(`- ${ok ? 'PASS' : 'FAIL'}: ${line}`);
    if (!ok) failures.push(line);
  };
  try {
    // About two years of made-up history (seed 0: the fixed schedule), with one day's reconcile
    // really run once a quarter and on the last day, timed.
    const built = await buildHistory(db, {
      from: HISTORY_FROM,
      to: HISTORY_TO,
      seed: 0,
      realReconcile: (i, day) => i % 91 === 0 || day === HISTORY_TO,
      log: true,
    });
    const { days, growth, refused } = built;
    const builtMin = built.builtMin;
    const [size] = await db.q<{ tx: string; acc: string; days: string }>(
      `select (select count(*) from public.transactions)::text as tx,
              (select count(*) from public.interest_accruals)::text as acc,
              (select count(distinct run_for_date) from public.job_runs)::text as days`,
    );

    if (HISTORY_ONLY) {
      console.log(
        `History built: ${HISTORY_FROM} to ${HISTORY_TO}, ${size.tx} ledger lines, ${size.acc} daily interest rows, in ${builtMin.toFixed(1)} min. Kept for profiling.`,
      );
      return;
    }

    // The outage, then the nightly as the timer calls it ------------------------------------------
    await db.setClock(at(OUTAGE_TO, '21:30'));
    const runs: Record<string, unknown>[] = [];
    for (let n = 0; n < 10; n++) {
      const r = await fetch(URL, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'x-nightly-key': KEY },
        body: JSON.stringify({ mode: 'nightly' }),
      });
      const body = (await r.json()) as Record<string, unknown>;
      if (r.status !== 200) {
        check(
          false,
          `nightly call ${n + 1} replied ${r.status}: ${JSON.stringify(body).slice(0, 300)}`,
        );
        // How long one outage day's reconcile really takes, with no time limit (as postgres).
        const [{ d }] = await db.q<{ d: string }>(
          `select (coalesce(max(run_for_date), $1::date) + 1)::text as d from public.job_runs where job = 'reconcile'`,
          [HISTORY_TO],
        );
        const s = performance.now();
        await db.q('select public.reconcile($1)', [d]);
        const ms = Math.round(performance.now() - s);
        growth.push({ day: `${d} (outage, no limit)`, ms });
        console.log(`  one outage day's reconcile (${d}), with no time limit: ${ms} ms`);
        break;
      }
      runs.push(body);
      if (body.done === true) break;
    }
    const outage = [...daysFrom(addDays(HISTORY_TO, 1), OUTAGE_TO)];
    const slowest = Math.max(...runs.map((r) => Number(r.slowest_call_ms ?? 0)));
    const calls = runs.reduce(
      (n, r) =>
        n +
        ((r.jobs as { calls?: number })?.calls ?? 0) +
        ((r.reconciled as { calls?: number })?.calls ?? 0),
      0,
    );

    check(runs.at(-1)?.done === true, `the night finished in ${runs.length} nightly call(s)`);
    const jobsPerDay = await db.q<{ d: string; job: string; n: number }>(
      `select g::date::text as d, j.job::text as job,
              (select count(*)::int from public.job_runs jr
                where jr.job = j.job and jr.run_for_date = g::date and jr.status = 'ok') as n
         from generate_series($1::date, $2::date, interval '1 day') g
         cross join (select distinct job from public.job_runs where run_for_date = $3::date and status = 'ok') j`,
      [outage[0], OUTAGE_TO, HISTORY_TO],
    );
    // A day's interest is worked out once the day is over, so tonight's (the last outage day) waits
    // for tomorrow evening's run, by design ("the day isn't over yet"); every earlier day must have it.
    const wrong = jobsPerDay.filter(
      (x) => x.n !== (x.job === 'interest' && x.d === OUTAGE_TO ? 0 : 1),
    );
    check(
      wrong.length === 0,
      `every outage day's jobs ran exactly once (${outage.length} days × ${new Set(jobsPerDay.map((x) => x.job)).size} jobs)` +
        (wrong.length ? `; wrong: ${JSON.stringify(wrong.slice(0, 5))}` : ''),
    );
    const [rc] = await db.q<{ ok: number; bad: number }>(
      `select count(*) filter (where status = 'ok')::int as ok, count(*) filter (where status <> 'ok')::int as bad
         from public.job_runs where job = 'reconcile' and run_for_date between $1 and $2`,
      [outage[0], OUTAGE_TO],
    );
    check(
      rc.ok === outage.length && rc.bad === 0,
      `every outage day reconciled against the whole history, clean (${rc.ok} of ${outage.length})`,
    );
    const [dup] = await db.q<{ n: number }>(
      `select count(*)::int as n from (select posting_key from public.transactions where posting_key is not null
         group by posting_key having count(*) > 1) x`,
    );
    check(dup.n === 0, 'nothing posted twice (every posting key once)');
    const [interest] = await db.q<{ n: number }>(
      `select count(distinct account_id)::int as n from public.transactions where posting_key like 'interest:2028-03%'`,
    );
    check(
      interest.n === KIDS.length,
      `March's interest posted on Apr 1 for all ${KIDS.length} kids (${interest.n})`,
    );
    const [div] = await db.q<{ n: number }>(
      `select count(*)::int as n from public.transactions where type = 'dividend' and effective_at >= public.edmonton_start('2028-04-01')`,
    );
    check(div.n > 0, `the quarter's dividends posted (${div.n} lines)`);
    check(
      slowest <= LIMIT_MS,
      `the slowest database call took ${slowest} ms (limit ${LIMIT_MS} ms; one day per call)`,
    );
    const [slowAlert] = await db.q<{ n: number }>(
      `select count(*)::int as n from public.alerts where kind::text = 'nightly_slow'`,
    );
    check(slowAlert.n === 0, 'no "nightly_slow" alert');

    report.unshift(
      `# Outage test (block 2, M1), ${new Date().toISOString().slice(0, 16)}Z`,
      '',
      `History: ${HISTORY_FROM} to ${HISTORY_TO} (${days.length} days), 3 made-up kids; built in ${builtMin.toFixed(1)} min.`,
      `Ledger lines: ${size.tx}; daily interest rows: ${size.acc}; ${refused} kid actions refused by the rules (expected: not enough money or units).`,
      `Outage: ${outage[0]} to ${OUTAGE_TO} (${outage.length} days), caught up by ${runs.length} nightly call(s), ${calls} database calls.`,
      `Slowest database call in the catch-up: **${slowest} ms** (one day per call).`,
      `One day's reconcile, real, as history grew: ${growth.map((g) => `${g.day} ${g.ms} ms`).join(' · ')}.`,
      '',
    );
    report.push(
      '',
      failures.length ? `**OUTAGE TEST: FAIL (${failures.length})**` : '**OUTAGE TEST: PASS**',
    );
    mkdirSync('test-results', { recursive: true });
    writeFileSync('test-results/outage-report.md', report.join('\n') + '\n');
    console.log(report.join('\n'));
  } finally {
    await db.setClock('');
    await db.close();
    // Kept after a failure, to look at.
    if (!keep && failures.length === 0) execSync('npx supabase db reset', { stdio: 'ignore' });
  }
  if (failures.length) process.exit(1);
}

await main();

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
import { performance } from 'node:perf_hooks';
import type { LocalDb, Who } from '../timemachine/db.ts';
import { addDays, at, daysFrom, type Day } from '../timemachine/model/calendar.ts';
import type { Holiday } from '../timemachine/model/model.ts';
import { generateCloses } from '../timemachine/prices.ts';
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
const SERVER: Who = { role: 'service_role' };
const PARENT = '00000000-0000-0000-0000-0000000000f1';
const KIDS = [
  {
    user: '00000000-0000-0000-0000-0000000000e1',
    account: '00000000-0000-0000-0000-0000000000d1',
    name: 'Outage A',
    test: false,
  },
  {
    user: '00000000-0000-0000-0000-0000000000e2',
    account: '00000000-0000-0000-0000-0000000000d2',
    name: 'Outage B',
    test: false,
  },
  {
    user: '00000000-0000-0000-0000-0000000000e3',
    account: '00000000-0000-0000-0000-0000000000d3',
    name: 'Outage C',
    test: true,
  },
];
const FUNDS = ['dow', 'nasdaq100', 'tsx'];

const kidWho = (i: number): Who => ({ role: 'authenticated', sub: KIDS[i].user, aal: 'aal1' });
const dadWho: Who = { role: 'authenticated', sub: PARENT, aal: 'aal2' };

async function must(db: LocalDb, who: Who, sql: string, params: unknown[], why: string) {
  const r = await db.call(who, sql, params);
  if (!r.ok) throw new Error(`${why}: ${r.error}`);
  return r.value;
}

/** run_daily through a day, one day per call, until it says there's no more. */
async function runDaily(db: LocalDb, day: Day): Promise<void> {
  for (let n = 0; ; n++) {
    if (n > 50) throw new Error(`run_daily(${day}, 1) never finished`);
    const v = (await must(
      db,
      SERVER,
      'select public.run_daily($1, 1)',
      [day],
      `run_daily(${day})`,
    )) as {
      more: boolean;
    };
    if (!v.more) return;
  }
}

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
    // People (made-up), straight into the local tables, as the database tests do.
    await db.setClock(at(HISTORY_FROM, '08:00'));
    await db.q(`insert into auth.users (id, email) values ($1, 'outage-parent@test.invalid')`, [
      PARENT,
    ]);
    await db.q(
      `insert into public.profiles (user_id, role, username, display_name) values ($1, 'parent', 'outage_parent', 'Parent')`,
      [PARENT],
    );
    for (const k of KIDS) {
      await db.q(`insert into auth.users (id, email) values ($1, $2)`, [
        k.user,
        `${k.user}@test.invalid`,
      ]);
      await db.q(`insert into public.accounts (id, name, is_test) values ($1, $2, $3)`, [
        k.account,
        k.name,
        k.test,
      ]);
      await db.q(
        `insert into public.profiles (user_id, role, account_id, username, display_name)
         values ($1, 'investor', $2, $3, $4)`,
        [k.user, k.account, `outage_${k.name.slice(-1).toLowerCase()}`, k.name],
      );
      await db.q(
        `insert into public.agreement_signatures (account_id, version, signer, signed_by, copy)
         values ($1, (select max(version) from public.agreement_versions), 'kid', $2, '{}'::jsonb),
                ($1, (select max(version) from public.agreement_versions), 'parent', $3, null)`,
        [k.account, k.user, PARENT],
      );
    }

    // Made-up closes for the history (the outage's come from the nightly's made-up source).
    const holidays: Holiday[] = (
      await db.q<{
        market: 'nyse' | 'tsx';
        d: string;
        kind: 'closed' | 'early_close';
        closes_at: string | null;
      }>(
        `select market::text, holiday_date::text as d, kind::text, to_char(closes_at, 'HH24:MI') as closes_at
           from public.market_holidays`,
      )
    ).map((h) => ({ market: h.market, date: h.d, kind: h.kind, closesAt: h.closes_at }));
    const closes = generateCloses(holidays, addDays(HISTORY_FROM, -10), HISTORY_TO);
    const byDay = new Map<Day, typeof closes>();
    for (const c of closes) byDay.set(c.day, [...(byDay.get(c.day) ?? []), c]);
    for (const c of closes.filter((x) => x.day < HISTORY_FROM))
      await db.q(
        `insert into public.fund_prices (fund_id, price_date, close) values ($1, $2, $3)`,
        [c.fund, c.day, c.close],
      );

    // The history ------------------------------------------------------------------------------
    const t0 = performance.now();
    const days = [...daysFrom(HISTORY_FROM, HISTORY_TO)];
    const pendingWithdrawals: { id: number; from: Day }[] = [];
    const growth: { day: Day; ms: number }[] = [];
    let refused = 0;
    for (const [i, day] of days.entries()) {
      await db.setClock(at(day, '10:00'));
      for (let k = 0; k < KIDS.length; k++) {
        const kid = kidWho(k);
        const ask = async (sql: string, params: unknown[]) => {
          const r = await db.call(kid, sql, params);
          if (!r.ok) refused++;
          return r.ok ? Number(r.value) : null;
        };
        if (i === 0 || (i + 10 * k) % 30 === 15) {
          const id = await ask('select public.request_deposit($1)', [i === 0 ? 50000 : 4000]);
          if (id !== null)
            await must(db, dadWho, 'select public.approve_request($1)', [id], 'approve deposit');
        }
        if ((i + 7 * k) % 45 === 5) await ask('select public.buy_gic($1, 3)', [5000]);
        if ((i + 3 * k) % 14 === 3)
          await ask(`select public.request_trade($1, 'buy', $2, false)`, [
            FUNDS[(i + k) % 3],
            2000,
          ]);
        if ((i + 5 * k) % 60 === 40)
          await ask(`select public.request_trade($1, 'sell', $2, false)`, [
            FUNDS[(i + k + 1) % 3],
            1000,
          ]);
        if ((i + 11 * k) % 90 === 50) {
          const id = await ask('select public.request_withdrawal($1)', [1500]);
          if (id !== null) pendingWithdrawals.push({ id, from: day });
        }
      }
      // Withdrawals asked yesterday: Dad approves after their 24 hours.
      await db.setClock(at(day, '11:00'));
      for (const w of pendingWithdrawals.filter((x) => x.from < day).splice(0)) {
        await must(db, dadWho, 'select public.approve_request($1)', [w.id], 'approve withdrawal');
        pendingWithdrawals.splice(pendingWithdrawals.indexOf(w), 1);
      }

      await db.setClock(at(day, '16:30'));
      await runDaily(db, day);
      await db.setClock(at(day, '21:30'));
      for (const c of byDay.get(day) ?? [])
        await db.q(
          `insert into public.fund_prices (fund_id, price_date, close) values ($1, $2, $3)`,
          [c.fund, c.day, c.close],
        );
      await runDaily(db, day);

      // Reconcile: really, once a quarter and on the last history day (timed); otherwise recorded.
      if (i % 91 === 0 || day === HISTORY_TO) {
        const s = performance.now();
        const v = (await must(
          db,
          SERVER,
          'select public.reconcile($1)',
          [day],
          `reconcile(${day})`,
        )) as {
          status: string;
          problems: unknown;
        };
        growth.push({ day, ms: Math.round(performance.now() - s) });
        console.log(`  one day's reconcile on ${day}: ${growth.at(-1)!.ms} ms`);
        if (v.status !== 'ok')
          throw new Error(
            `reconcile(${day}) found a problem: ${JSON.stringify(v.problems).slice(0, 600)}`,
          );
      } else {
        await db.q(
          `insert into public.job_runs (job, run_for_date, status, started_at, finished_at)
           values ('reconcile', $1, 'ok', public.app_now(), public.app_now())`,
          [day],
        );
      }
      if (i % 60 === 0) console.log(`  ${day}…`);
    }
    const builtMin = (performance.now() - t0) / 60000;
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
    const wrong = jobsPerDay.filter((x) => x.n !== 1);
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

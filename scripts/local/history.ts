// Made-up history for three kids on the LOCAL database (block 2, M1): deposits and withdrawals through
// the real kid and parent functions, GICs (bought, matured, moved to savings), fund buys and sales,
// and every evening's real jobs (run_daily, one day per call), so interest, dividends and settlements
// are posted exactly as production posts them. Used by `npm run outage` (seed 0, the fixed schedule)
// and `npm run reconcile:equivalence` (seeds 1+, each a different but repeatable pattern, some with a
// "Fix a close").
//
// Each history day's reconcile is recorded without being run (it's what's being measured or
// compared), except on the days in `realReconcile`, where it really runs and must be clean.

import { performance } from 'node:perf_hooks';
import type { LocalDb, Who } from '../timemachine/db.ts';
import { addDays, at, daysFrom, type Day } from '../timemachine/model/calendar.ts';
import type { Holiday } from '../timemachine/model/model.ts';
import { generateCloses } from '../timemachine/prices.ts';

export const SERVER: Who = { role: 'service_role' };
export const PARENT = '00000000-0000-0000-0000-0000000000f1';
export const KIDS = [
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

export async function must(db: LocalDb, who: Who, sql: string, params: unknown[], why: string) {
  const r = await db.call(who, sql, params);
  if (!r.ok) throw new Error(`${why}: ${r.error}`);
  return r.value;
}

/** run_daily through a day, one day per call, until it says there's no more. */
export async function runDaily(db: LocalDb, day: Day): Promise<void> {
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

/** A small repeatable random number generator (mulberry32). */
function rng(seed: number): () => number {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

interface Pattern {
  depositEvery: number;
  depositCents: number;
  gicEvery: number;
  gicCents: number;
  gicTerm: number;
  buyEvery: number;
  buyCents: number;
  sellEvery: number;
  sellCents: number;
  withdrawEvery: number;
  withdrawCents: number;
  fixCloseOn: number | null; // day index of a "Fix a close", or none
}

/** Seed 0: the outage test's fixed schedule. Other seeds: repeatable variations. */
function pattern(seed: number): Pattern {
  if (seed === 0)
    return {
      depositEvery: 30,
      depositCents: 4000,
      gicEvery: 45,
      gicCents: 5000,
      gicTerm: 3,
      buyEvery: 14,
      buyCents: 2000,
      sellEvery: 60,
      sellCents: 1000,
      withdrawEvery: 90,
      withdrawCents: 1500,
      fixCloseOn: null,
    };
  const r = rng(seed * 7919);
  const pick = (lo: number, hi: number) => lo + Math.floor(r() * (hi - lo + 1));
  return {
    depositEvery: pick(15, 40),
    depositCents: pick(10, 80) * 100,
    gicEvery: pick(25, 70),
    gicCents: pick(10, 60) * 100,
    gicTerm: [1, 3, 6][pick(0, 2)],
    buyEvery: pick(5, 25),
    buyCents: pick(10, 40) * 100,
    sellEvery: pick(20, 70),
    sellCents: pick(5, 25) * 100,
    withdrawEvery: pick(40, 120),
    withdrawCents: pick(5, 30) * 100,
    fixCloseOn: seed % 2 === 1 ? pick(40, 90) : null,
  };
}

export interface Built {
  days: Day[];
  refused: number;
  growth: { day: Day; ms: number }[];
  builtMin: number;
  fixes: number;
}

export async function buildHistory(
  db: LocalDb,
  opts: {
    from: Day;
    to: Day;
    seed: number;
    realReconcile?: (i: number, day: Day) => boolean;
    log?: boolean;
  },
): Promise<Built> {
  const p = pattern(opts.seed);
  // People (made-up), straight into the local tables, as the database tests do.
  await db.setClock(at(opts.from, '08:00'));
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
      `insert into public.profiles (user_id, role, account_id, username, display_name) values ($1, 'investor', $2, $3, $4)`,
      [k.user, k.account, `outage_${k.name.slice(-1).toLowerCase()}`, k.name],
    );
    await db.q(
      `insert into public.agreement_signatures (account_id, version, signer, signed_by, copy)
       values ($1, (select max(version) from public.agreement_versions), 'kid', $2, '{}'::jsonb),
              ($1, (select max(version) from public.agreement_versions), 'parent', $3, null)`,
      [k.account, k.user, PARENT],
    );
  }

  // Made-up closes (the time machine's generator).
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
  const closes = generateCloses(holidays, addDays(opts.from, -10), opts.to);
  const byDay = new Map<Day, typeof closes>();
  for (const c of closes) byDay.set(c.day, [...(byDay.get(c.day) ?? []), c]);
  for (const c of closes.filter((x) => x.day < opts.from))
    await db.q(`insert into public.fund_prices (fund_id, price_date, close) values ($1, $2, $3)`, [
      c.fund,
      c.day,
      c.close,
    ]);

  const t0 = performance.now();
  const days = [...daysFrom(opts.from, opts.to)];
  const pendingWithdrawals: { id: number; from: Day }[] = [];
  const growth: { day: Day; ms: number }[] = [];
  let refused = 0;
  let fixes = 0;
  for (const [i, day] of days.entries()) {
    await db.setClock(at(day, '10:00'));
    for (let k = 0; k < KIDS.length; k++) {
      const kid = kidWho(k);
      const ask = async (sql: string, params: unknown[]) => {
        const r = await db.call(kid, sql, params);
        if (!r.ok) refused++;
        return r.ok ? Number(r.value) : null;
      };
      if (i === 0 || (i + 10 * k) % p.depositEvery === Math.floor(p.depositEvery / 2)) {
        const id = await ask('select public.request_deposit($1)', [
          i === 0 ? 50000 : p.depositCents,
        ]);
        if (id !== null)
          await must(db, dadWho, 'select public.approve_request($1)', [id], 'approve deposit');
      }
      if ((i + 7 * k) % p.gicEvery === 5)
        await ask('select public.buy_gic($1, $2)', [p.gicCents, p.gicTerm]);
      if ((i + 3 * k) % p.buyEvery === 3)
        await ask(`select public.request_trade($1, 'buy', $2, false)`, [
          FUNDS[(i + k) % 3],
          p.buyCents,
        ]);
      if ((i + 5 * k) % p.sellEvery === Math.floor((p.sellEvery * 2) / 3))
        await ask(`select public.request_trade($1, 'sell', $2, false)`, [
          FUNDS[(i + k + 1) % 3],
          p.sellCents,
        ]);
      if ((i + 11 * k) % p.withdrawEvery === Math.floor((p.withdrawEvery * 5) / 9)) {
        const id = await ask('select public.request_withdrawal($1)', [p.withdrawCents]);
        if (id !== null) pendingWithdrawals.push({ id, from: day });
      }
    }
    // Withdrawals asked yesterday: Dad approves after their 24 hours.
    await db.setClock(at(day, '11:00'));
    for (const w of pendingWithdrawals.filter((x) => x.from < day)) {
      await must(db, dadWho, 'select public.approve_request($1)', [w.id], 'approve withdrawal');
      pendingWithdrawals.splice(pendingWithdrawals.indexOf(w), 1);
    }
    // Some seeds: Dad fixes yesterday's TSX close (a few cents off), as "Fix a close" does on
    // production: correction lines for the trades and dividends that used it.
    if (p.fixCloseOn !== null && i === p.fixCloseOn) {
      const [prev] = await db.q<{ d: string; c: string }>(
        `select price_date::text as d, close::text as c from public.fund_prices
          where fund_id = 'tsx' and price_date < $1 order by price_date desc limit 1`,
        [day],
      );
      const fixed = (Number(prev.c) + 0.07).toFixed(2);
      await db.setClock(at(day, '12:00'));
      const r = await db.call(
        dadWho,
        `select public.correct_fund_price('tsx', $1::date, $2::numeric, $2::numeric, 'Official close (test)')`,
        [prev.d, fixed],
      );
      if (r.ok) fixes++;
      else if (opts.log) console.log(`  (the close fix on ${prev.d} was refused: ${r.error})`);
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

    if (opts.realReconcile?.(i, day)) {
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
      if (opts.log) console.log(`  one day's reconcile on ${day}: ${growth.at(-1)!.ms} ms`);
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
    if (opts.log && i % 60 === 0) console.log(`  ${day}…`);
  }
  return { days, refused, growth, builtMin: (performance.now() - t0) / 60000, fixes };
}

// `npm run reconcile:equivalence`: block 2, M1 (d), Dad's condition 2 (2026-12-02), on the LOCAL
// database only. The new reconcile (reconcile_account_core, with dividend_unit_days_check) and the
// kept old one (reconcile_account_core_previous) run side by side and must give identical answers:
//
// 1. On many seeded histories (`--seeds=N`, default 8; `--months=M`, default 8): every account, on
//    every 10th day and the last, clean, both must report exactly the same (nothing).
// 2. The check's own unit-days copy against the posting calculation, for every quarter of every
//    account and fund, at the end of the history and at each dividend's own posting time.
// 3. One planted mistake of every kind the check detects, each in a transaction that is rolled back:
//    both must report identical problems, and the kind it targets must be among them.
// 4. With `--two-years`, the same on the outage test's two-year history (fewer days: the old check
//    takes about 45 s a day there).
//
// Exits 1 on any difference, and writes test-results/reconcile-equivalence.md.

import { execSync } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';
import { LocalDb } from '../timemachine/db.ts';
import { addDays, at, type Day } from '../timemachine/model/calendar.ts';
import { buildHistory, KIDS } from './history.ts';

const arg = (name: string, d: number) =>
  Number(process.argv.find((a) => a.startsWith(`--${name}=`))?.split('=')[1] ?? d);
const SEEDS = arg('seeds', 8);
const MONTHS = arg('months', 8);
const TWO_YEARS = process.argv.includes('--two-years');

const report: string[] = [];
const failures: string[] = [];
const check = (ok: boolean, line: string) => {
  report.push(`- ${ok ? 'PASS' : 'FAIL'}: ${line}`);
  if (!ok) failures.push(line);
  console.log(`  ${ok ? 'PASS' : 'FAIL'}: ${line}`);
};

// The arguments reconcile() passes to the core, worked out the same way.
const ARGS = `(select min(d) from (select coalesce(max(jr.run_for_date) filter (where jr.status = 'ok'), date '-infinity') as d
                 from unnest(array['expire', 'gic_maturity', 'auto_move', 'monthly', 'rate_notices']) j(name)
                 left join public.job_runs jr on jr.job::text = j.name group by j.name) x),
              (select coalesce(max(jr.run_for_date), date '-infinity') from public.job_runs jr
                where jr.job = 'interest' and jr.status = 'ok')`;

/** Both checks for every account on a day: [differing accounts, total problems (new)]. */
async function compare(
  db: LocalDb,
  day: Day,
): Promise<{ differ: number; problems: number; codes: string[] }> {
  const [r] = await db.q<{ differ: number; problems: number; codes: string[] | null }>(
    `with a as (select id from public.accounts),
     r as (select a.id,
                  public.reconcile_account_core(a.id, $1::date, ${ARGS}) as new_r,
                  public.reconcile_account_core_previous(a.id, $1::date, ${ARGS}) as old_r
             from a)
     select count(*) filter (where new_r is distinct from old_r)::int as differ,
            coalesce(sum(jsonb_array_length(new_r)), 0)::int as problems,
            (select array_agg(distinct p ->> 'code') from r, jsonb_array_elements(r.new_r) p) as codes
       from r`,
    [day],
  );
  return { differ: r.differ, problems: r.problems, codes: r.codes ?? [] };
}

/** The check's unit-days copy against the posting calculation: every quarter, account and fund. */
async function compareUnitDays(
  db: LocalDb,
  from: Day,
  to: Day,
): Promise<{ cases: number; differ: number }> {
  const [r] = await db.q<{ cases: number; differ: number }>(
    `with q as (select g::date as qstart from generate_series(date_trunc('quarter', $1::date), $2::date, interval '3 months') g),
     c as (
       select a.id as acct, f.id as fund, q.qstart, (q.qstart + interval '3 months' - interval '1 day')::date as qend,
              (q.qstart + interval '3 months' + interval '3 days')::date as last, at.as_of
         from public.accounts a cross join public.funds f cross join q
         cross join lateral (
           select public.app_now() as as_of
           union all
           select t.posted_at from public.transactions t
            where t.account_id = a.id and t.fund_id = f.id and t.type = 'dividend'
              and t.effective_at >= public.edmonton_start((q.qstart + interval '3 months')::date)
              and t.effective_at < public.edmonton_start((q.qstart + interval '6 months')::date)) at)
     select count(*)::int as cases,
            count(*) filter (where
              (select row(x.unit_days_x_den, x.den, x.days_held) from public.dividend_unit_days(c.acct, c.fund, c.qstart, c.qend, c.last, c.as_of, 0, null) x)
              is distinct from
              (select row(y.unit_days_x_den, y.den, y.days_held) from public.dividend_unit_days_check(c.acct, c.fund, c.qstart, c.qend, c.last, c.as_of, 0, null) y)
              or
              (select row(x.unit_days_x_den, x.den, x.days_held) from public.dividend_unit_days(c.acct, c.fund, c.qstart, c.qend, c.last, c.as_of, 0.01, (c.qstart + 40)) x)
              is distinct from
              (select row(y.unit_days_x_den, y.den, y.days_held) from public.dividend_unit_days_check(c.acct, c.fund, c.qstart, c.qend, c.last, c.as_of, 0.01, (c.qstart + 40)) y)
            )::int as differ
       from c`,
    [from, to],
  );
  return r;
}

/** Each planted mistake: the kind it should be reported as, and the SQL that plants it. */
const FAULTS: { kind: string; what: string; sql: string; today?: boolean }[] = [
  {
    kind: 'accrual',
    what: "a wrong balance on one day's interest row",
    sql: `update public.interest_accruals set balance_cents = balance_cents + 1
           where (account_id, accrual_date) = (select account_id, accrual_date from public.interest_accruals where balance_cents > 0 order by accrual_date limit 1 offset 40)`,
  },
  {
    kind: 'accrual',
    what: 'a missing day of interest',
    sql: `delete from public.interest_accruals
           where (account_id, accrual_date) = (select account_id, accrual_date from public.interest_accruals where balance_cents > 0 order by accrual_date desc limit 1 offset 20)`,
  },
  {
    kind: 'accrual',
    what: 'a wrong waiting-GIC amount',
    sql: `update public.interest_accruals set gic_waiting_cents = gic_waiting_cents + 5
           where (account_id, accrual_date) = (select account_id, accrual_date from public.interest_accruals where gic_waiting_cents > 0 order by accrual_date limit 1)`,
  },
  {
    kind: 'accrual',
    what: 'a wrong rate on one day',
    sql: `update public.interest_accruals set rate = rate + 0.5
           where (account_id, accrual_date) = (select account_id, accrual_date from public.interest_accruals where balance_cents > 0 order by accrual_date limit 1 offset 10)`,
  },
  {
    kind: 'accrual',
    what: 'a wrong exact amount accrued',
    sql: `update public.interest_accruals set accrued = accrued + 0.001
           where (account_id, accrual_date) = (select account_id, accrual_date from public.interest_accruals where balance_cents > 0 order by accrual_date limit 1 offset 15)`,
  },
  {
    kind: 'posting',
    what: 'a monthly interest line a cent high',
    sql: `update public.transactions set amount_cents = amount_cents + 1
           where id = (select id from public.transactions where type = 'interest' and vehicle = 'savings' and posting_key like 'interest:%' order by id limit 1)`,
  },
  {
    kind: 'posting',
    what: 'a dividend a cent high',
    sql: `update public.transactions set amount_cents = amount_cents + 1
           where id = (select id from public.transactions where type = 'dividend' order by id limit 1)`,
  },
  {
    kind: 'posting',
    what: 'a fund buy at the wrong price',
    sql: `update public.transactions set unit_price = unit_price + 0.01
           where id = (select id from public.transactions where vehicle = 'stock' and type = 'transfer_in' and posting_key like 'trade:%' order by id limit 1)`,
  },
  {
    kind: 'posting',
    what: 'a GIC purchase a cent off on the GIC side',
    sql: `update public.transactions set amount_cents = amount_cents + 1
           where id = (select id from public.transactions where posting_key like 'gic_buy:%:gic' order by id limit 1)`,
  },
  {
    kind: 'negative',
    what: 'savings below zero',
    sql: `insert into public.transactions (account_id, vehicle, type, amount_cents, posting_key, effective_at, note)
          values ('${KIDS[0].account}', 'savings', 'withdraw', -100000000, 'fault:negative', public.app_now() - interval '2 days', 'fault')`,
  },
  {
    kind: 'fund_cost',
    what: 'a fund with no units that still has a cost',
    sql: `insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, units, posting_key, effective_at, note)
          select t.account_id, 'stock', t.fund_id, 'correction', 0, -sum(t.units), 'fault:cost', public.app_now() - interval '2 days', 'fault'
            from public.transactions t
           where t.account_id = '${KIDS[1].account}' and t.vehicle = 'stock'
           group by t.account_id, t.fund_id having sum(t.units) > 0
           order by sum(t.units) desc limit 1`,
  },
  {
    kind: 'held',
    what: 'more money held than savings has (checked for today)',
    today: true,
    sql: `insert into public.requests (account_id, type, from_vehicle, amount_cents, held_cents, status, created_at)
          values ('${KIDS[2].account}', 'withdraw', 'savings', 100000000, 100000000, 'pending', public.app_now() - interval '1 hour')`,
  },
  {
    kind: 'held',
    what: 'a pending request that holds the wrong amount (checked for today)',
    today: true,
    sql: `insert into public.requests (account_id, type, from_vehicle, amount_cents, held_cents, status, created_at)
          values ('${KIDS[0].account}', 'withdraw', 'savings', 500, 900, 'pending', public.app_now() - interval '1 hour')`,
  },
  {
    kind: 'app_figures',
    what: 'the balances shown a cent off the ledger (a stand-in view; checked for today)',
    today: true,
    sql: `do $f$
          declare cols text;
          begin
            alter view public.account_balances rename to account_balances_real;
            select string_agg(case when column_name = 'savings_cents' then 'savings_cents + 1 as savings_cents'
                                   else quote_ident(column_name) end, ', ' order by ordinal_position)
              into cols from information_schema.columns
             where table_schema = 'public' and table_name = 'account_balances_real';
            execute format('create view public.account_balances as select %s from public.account_balances_real', cols);
          end $f$`,
  },
  {
    kind: 'gic',
    what: 'a GIC with no purchase line',
    sql: `delete from public.transactions where id = (select id from public.transactions where posting_key like 'gic_buy:%:gic' order by id desc limit 1)`,
  },
  {
    kind: 'missed',
    what: 'a GIC past its maturity date still active',
    sql: `update public.gic_holdings set status = 'active', choice_ends = null, maturity_choice = null
           where id = (select id from public.gic_holdings where status <> 'active' and maturity_date < public.app_today() - 10 order by id limit 1)`,
  },
  {
    kind: 'missed',
    what: "a month's interest never paid",
    sql: `delete from public.transactions where id = (select id from public.transactions where posting_key like 'interest:%' and type = 'interest' and vehicle = 'savings' order by id desc limit 1 offset 1)`,
  },
  {
    kind: 'duplicate',
    what: 'something posted twice',
    sql: `alter table public.transactions drop constraint transactions_posting_key_key;
          insert into public.transactions (account_id, vehicle, type, amount_cents, posting_key, effective_at, note)
          select account_id, vehicle, type, amount_cents, posting_key, effective_at, note from public.transactions
           where type = 'deposit' order by id limit 1`,
  },
  {
    kind: 'expiry',
    what: 'a request approved after it ran out of time',
    sql: `update public.requests set decided_at = expires_at + interval '1 hour'
           where id = (select id from public.requests where type = 'deposit' and status = 'approved' order by id limit 1)`,
  },
];

/** Plants each mistake in a rolled-back transaction and compares both checks. */
async function plantAll(db: LocalDb, day: Day, today: Day, label: string): Promise<Set<string>> {
  const seen = new Set<string>();
  for (const f of FAULTS) {
    await db.q('begin');
    try {
      await db.q('alter table public.transactions disable trigger user');
      await db.q('alter table public.interest_accruals disable trigger user');
      await db.q(f.sql);
      await db.q('alter table public.transactions enable trigger user');
      await db.q('alter table public.interest_accruals enable trigger user');
      // The wrapper's own check (expiry) is the same for both; compare the full answer per account.
      const [r] = await db.q<{ differ: number; codes: string[] | null }>(
        `with r as (select a.id,
                           public.reconcile_account_core(a.id, $1::date, ${ARGS}) as new_r,
                           public.reconcile_account_core_previous(a.id, $1::date, ${ARGS}) as old_r,
                           public.reconcile_account(a.id, $1::date, ${ARGS}) as wrapped
                      from public.accounts a)
         select count(*) filter (where new_r is distinct from old_r)::int as differ,
                (select array_agg(distinct p ->> 'code') from r, jsonb_array_elements(r.wrapped) p) as codes
           from r`,
        [f.today ? today : day],
      );
      const codes = r.codes ?? [];
      codes.forEach((c) => seen.add(c));
      check(
        r.differ === 0 && codes.includes(f.kind),
        `${label}: ${f.what}: both report the same (${codes.join(', ') || 'nothing'}; expected ${f.kind})`,
      );
    } catch (e) {
      check(
        false,
        `${label}: ${f.what}: could not plant it (${(e as Error).message.slice(0, 160)})`,
      );
    } finally {
      await db.q('rollback');
    }
  }
  return seen;
}

async function fresh(): Promise<LocalDb> {
  execSync('npx supabase db reset', { stdio: 'ignore' });
  return LocalDb.connect(); // the time machine's guards: 127.0.0.1:44322 and is_local_dev = true
}

async function main(): Promise<void> {
  (await LocalDb.connect()).close(); // guards: local only (as the time machine: CI starts only the database)
  const kinds = new Set<string>();
  let totalDays = 0;
  let totalUnitCases = 0;
  for (let seed = 1; seed <= SEEDS; seed++) {
    const db = await fresh();
    try {
      const from: Day = addDays('2026-06-01', seed * 9);
      const to: Day = addDays(from, Math.round(MONTHS * 30.4));
      const built = await buildHistory(db, { from, to, seed });
      await db.setClock(at(addDays(to, 1), '09:00'));
      let differ = 0;
      let problems = 0;
      const sample = built.days.filter((_, i) => i % 10 === 9).concat([to]);
      for (const d of sample) {
        const c = await compare(db, d);
        differ += c.differ;
        problems += c.problems;
      }
      totalDays += sample.length;
      check(
        differ === 0 && problems === 0,
        `seed ${seed} (${from} to ${to}, ${built.fixes} close fix${built.fixes === 1 ? '' : 'es'}): ${sample.length} days × 3 accounts, both clean and identical`,
      );
      const u = await compareUnitDays(db, from, to);
      totalUnitCases += u.cases;
      check(
        u.differ === 0,
        `seed ${seed}: the check's unit-days copy equals the posting calculation (${u.cases} cases)`,
      );
      if (seed <= 2)
        (await plantAll(db, to, addDays(to, 1), `seed ${seed}`)).forEach((k) => kinds.add(k));
    } finally {
      await db.setClock('');
      await db.close();
    }
  }

  if (TWO_YEARS) {
    const db = await fresh();
    try {
      const built = await buildHistory(db, { from: '2026-03-23', to: '2028-03-20', seed: 0 });
      await db.setClock(at('2028-03-21', '09:00'));
      let differ = 0;
      for (const d of ['2026-09-30', '2027-06-30', '2028-03-20'])
        differ += (await compare(db, d)).differ;
      check(differ === 0, `two years (seed 0): 3 days × 3 accounts, both clean and identical`);
      const u = await compareUnitDays(db, '2026-03-23', '2028-03-20');
      check(
        u.differ === 0,
        `two years: the check's unit-days copy equals the posting calculation (${u.cases} cases)`,
      );
      void built;
    } finally {
      await db.setClock('');
      await db.close();
    }
  }

  const expected = new Set(FAULTS.map((f) => f.kind));
  const missing = [...expected].filter((k) => !kinds.has(k));
  check(
    missing.length === 0,
    `every planted kind was detected by both (${[...kinds].sort().join(', ')})`,
  );
  report.unshift(
    `# Reconcile equivalence (block 2, M1 (d)), ${new Date().toISOString().slice(0, 16)}Z`,
    '',
    `${SEEDS} seeded histories of about ${MONTHS} months (3 kids each), ${totalDays} days compared, ${totalUnitCases} unit-days cases; ${FAULTS.length} planted mistakes on 2 of them${TWO_YEARS ? '; plus the two-year history' : ''}.`,
    '',
  );
  report.push(
    '',
    failures.length ? `**EQUIVALENCE: FAIL (${failures.length})**` : '**EQUIVALENCE: PASS**',
  );
  mkdirSync('test-results', { recursive: true });
  writeFileSync('test-results/reconcile-equivalence.md', report.join('\n') + '\n');
  execSync('npx supabase db reset', { stdio: 'ignore' });
  if (failures.length) process.exit(1);
}

await main();

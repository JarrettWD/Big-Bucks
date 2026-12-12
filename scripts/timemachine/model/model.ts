// The independent reference model: what every balance SHOULD be, worked out
// from docs/SPEC.md and the decisions recorded in docs/PROGRESS.md. It shares
// input data with the database (closes, holidays, the scripted actions) but
// none of its logic, so it's a genuine second opinion.
//
// Units of measure: money in whole cents (bigint) once posted; exact fractions
// (Q) for accruals, units and prices. Rates are percent per year ("2.5" = 2.5%).

import { Q, sumQ } from './rational.ts';
import {
  CONFIRM_AT,
  CONFIRM_RUN,
  NIGHTLY_RUN,
  type Day,
  type Moment,
  addDays,
  addHours,
  addMonths,
  at,
  diffDays,
  dayOf,
  daysFrom,
  daysInYear,
  parts,
  torontoToEdmonton,
  weekday,
  mk,
} from './calendar.ts';

export type FundId = 'dow' | 'nasdaq100' | 'tsx';
export const FUNDS: FundId[] = ['dow', 'nasdaq100', 'tsx'];
export const MARKET_OF: Record<FundId, 'nyse' | 'tsx'> = {
  dow: 'nyse',
  nasdaq100: 'nyse',
  tsx: 'tsx',
};
export const GIC_TERMS = [1, 3, 6, 9, 12, 24];

export interface Holiday {
  market: 'nyse' | 'tsx';
  date: Day;
  kind: 'closed' | 'early_close';
  /** Eastern time, for early closes. */
  closesAt: string | null;
}

export interface RateInput {
  vehicle: 'savings' | 'gic';
  term: number | null;
  rate: string;
  effective: Day;
  end?: Day;
  special?: boolean;
  /** A name the scenario can cancel it by. */
  label?: string;
}

export type Action =
  | { kind: 'deposit'; kid: string; cents: bigint; label: string }
  /** Stage 8 B4: she signs the account agreement (needed before her first deposit). */
  | { kind: 'sign_agreement'; kid: string }
  | { kind: 'withdraw'; kid: string; cents: bigint; label: string }
  | { kind: 'approve'; label: string }
  | { kind: 'decline'; label: string; reason: string }
  | { kind: 'buy_gic'; kid: string; cents: bigint; term: number; label: string }
  | { kind: 'break_gic'; gic: string }
  | {
      kind: 'choose';
      gic: string;
      choice: 'renew' | 'to_savings' | 'new_term';
      term?: number;
      newLabel?: string;
    }
  | { kind: 'buy'; kid: string; fund: FundId; cents: bigint; label: string }
  | { kind: 'sell'; kid: string; fund: FundId; cents: bigint; label: string }
  | { kind: 'sell_all'; kid: string; fund: FundId; label: string }
  | { kind: 'add_rate'; rate: RateInput }
  | { kind: 'set_cap'; cents: bigint; effective: Day; label?: string }
  | { kind: 'set_yield'; fund: FundId; yield: string; effective: Day; label?: string }
  | { kind: 'cancel'; label: string }
  | { kind: 'set_expiry'; days: number; effective: Day }
  /**
   * Fix a mistake (stage 8): add to or take from savings. amount is dollars as Dad types them
   * (up to 4 decimals); line is the kind of history line it's linked to (her latest one).
   * checked: Dad gave the extra check (a tap for a reduction, the amount typed again for an
   * addition over $100).
   */
  | {
      kind: 'correct';
      kid: string;
      direction: 'add' | 'take';
      amount: string;
      line: string;
      checked: boolean;
    }
  /**
   * Fix a close (R2): Dad types the right close for a fund and day. Everything that settled at it gets
   * what's still missing, in her favour; a later fix of the same close adds only what earlier ones
   * didn't. close is dollars, exact.
   */
  | { kind: 'fix_close'; fund: FundId; day: Day; close: string };

/** The history lines a correction can be linked to in the scenario, as postings. */
const LINE_POSTING: Record<string, PostingKind> = {
  interest: 'savings_interest',
  deposit: 'deposit',
  withdraw: 'withdraw',
  dividend: 'dividend',
};

export type Outcome = { ok: true } | { ok: false; reason: string };

export type PostingKind =
  | 'deposit'
  | 'withdraw'
  | 'savings_interest'
  | 'gic_interest'
  | 'dividend'
  | 'buy'
  | 'sell'
  | 'gic_buy'
  | 'gic_break'
  | 'gic_to_savings'
  | 'gic_renew'
  | 'split'
  | 'correction_add'
  | 'correction_take'
  /** Interest money missed while it waited to reach savings (a late close). */
  | 'late_interest'
  /** Fix a close (R2): units added at no cost, and money added (dividends on them, with interest). */
  | 'fix_units'
  | 'fix_money';

/** One money event as it should appear in the ledger. */
export interface Posting {
  kid: string;
  day: Day; // the day the money counts from
  kind: PostingKind;
  cents: bigint; // money moved (always ≥ 0; the kind gives the direction)
  units?: Q; // units bought, sold or added by a split
  fund?: FundId;
  gic?: string; // GIC label
  /** A buy: the day the money left savings (later than `day` when its close came late). Stage 11. */
  savingsDay?: Day;
  /** A correction: money in or out, or earned (stage 8 B3). Stage 11's statements need it. */
  countsAs?: 'money' | 'earned';
}

interface Gic {
  label: string;
  kid: string;
  principal: bigint;
  rate: Q;
  term: number;
  start: Day;
  maturity: Day;
  /**
   * Matured: the day it moves to savings if she hasn't chosen. Maturity + 7, plus the days
   * the nightly run was late processing the maturity (Dad's decision, 2026-10-08).
   */
  choiceEnds?: Day;
  /** When the nightly run told her it matured: she can choose only from then. */
  toldAt?: Moment;
  status: 'active' | 'matured' | 'broken' | 'closed';
  balance: bigint;
  /** When she bought it (or renewed into it), and when she broke it (stage 10 badges). */
  createdAt: Moment;
  brokenAt?: Moment;
}

interface Req {
  label: string;
  kid: string;
  kind: 'deposit' | 'withdraw' | 'buy' | 'sell' | 'sell_all';
  fund?: FundId;
  cents: bigint;
  createdAt: Moment;
  /** Deposits and withdrawals: fixed when she asks, from the expiry rule in force that day. */
  expiresAt?: Moment;
  status: 'pending' | 'approved' | 'declined' | 'expired' | 'settled';
  settleAt?: Moment;
  settleDay?: Day;
  /** A settled buy: the units it got (Fix a close works from them). */
  units?: Q;
}

interface Kid {
  id: string;
  opened: Day;
  savings: bigint;
  netDeposits: bigint;
  /**
   * divFrom: units a fix added (R2) count for a dividend paid after the fix from the trade's moment,
   * not the fix's (dividend_unit_days); postedAt is when the fix added them.
   */
  unitChanges: {
    at: Moment;
    fund: FundId;
    units: Q;
    divFrom?: Moment;
    postedAt?: Moment;
    fixOf?: string;
  }[];
  accruals: Map<Day, Q>;
  tradeDays: Set<string>;
  /** Has she signed the account agreement? */
  signed: boolean;
  /** Stage 11: every moment money came in or went out (deposits, withdrawals, money fixes). */
  moneyMoves: { at: Moment; cents: bigint }[];
}

/** What the screens should show, to the nearest cent. */
export interface Snapshot {
  savings: bigint;
  held: bigint;
  available: bigint;
  gics: Map<string, bigint>; // GIC label -> balance, for GICs with money in them
  gicTotal: bigint;
  units: Map<FundId, Q>;
  fundValue: Map<FundId, bigint>;
  total: bigint;
  netDeposits: bigint;
  capRoom: bigint;
}

/** End-of-day figures, as the graphs show them. */
export interface DayFigures {
  savings: bigint;
  gic: bigint;
  funds: Map<FundId, bigint>;
  total: bigint;
}

const DEFAULT_YIELDS: Record<FundId, string> = { dow: '1.8', nasdaq100: '0.6', tsx: '2.8' };
const MIN_SAVINGS = 500n;
const MIN_GIC_OR_FUND = 1000n;

export class Model {
  private now: Moment;
  private kids = new Map<string, Kid>();
  private gics = new Map<string, Gic>();
  private reqs = new Map<string, Req>();
  private rates: (RateInput & { seq: number; q: Q; cancelled?: boolean })[] = [];
  private caps: {
    cents: bigint;
    effective: Day;
    seq: number;
    label?: string;
    cancelled?: boolean;
  }[] = [];
  private yields: {
    fund: FundId;
    q: Q;
    effective: Day;
    seq: number;
    label?: string;
    cancelled?: boolean;
  }[] = [];
  private expiryRules: { days: number; effective: Day; seq: number }[] = [];
  private closes = new Map<string, { close: Q; publishedAt: Moment }>(); // `${fund}|${day}`
  private splits: { fund: FundId; day: Day; from: bigint; to: bigint }[] = [];
  private holidays = new Map<string, Holiday>(); // `${market}|${day}`
  private seq = 0;
  /** Days whose nightly run didn't happen (the time machine's missed week). */
  private skipped = new Set<Day>();
  /** Fix a mistake: cents already taken from each line by earlier fixes. */
  private takenFromLine = new Map<string, bigint>();
  /** Fix a close (R2): how many fixes changed each close, and the units each fix gave each buy. */
  private closeFixes = new Map<string, number>(); // `${fund}|${day}`
  private fixGivenUnits = new Map<string, Q>(); // request label
  /** Every dividend paid, as Fix a close needs it to work out what added units would have earned. */
  private paidDividends: {
    kid: string;
    fund: FundId;
    qFrom: Day;
    qStart: Day;
    qDays: number;
    close: Q;
    yld: Q;
    day: Day;
    postedAt: Moment;
    cents: bigint;
  }[] = [];
  readonly postings: Posting[] = [];
  readonly dayFigures = new Map<string, DayFigures>(); // `${kid}|${day}`
  readonly accrualLog: {
    kid: string;
    day: Day;
    base: bigint;
    rate: Q;
    days: number;
    accrued: Q;
  }[] = [];

  /** The first day of the simulation (the fund work's day-by-day walk starts here). */
  private readonly firstDay: Day;
  /** Things that happen at a set moment: savings credits from late money, dividends. */
  private scheduled: { at: Moment; run: () => void }[] = [];

  constructor(start: Moment, holidays: Holiday[]) {
    this.now = start;
    this.firstDay = dayOf(start);
    for (const h of holidays) this.holidays.set(`${h.market}|${h.date}`, h);
    // Starting rates and cap from the spec.
    const r = (vehicle: 'savings' | 'gic', term: number | null, rate: string) =>
      this.addRate({ vehicle, term, rate, effective: '2026-01-01' });
    r('savings', null, '2.0');
    for (const [t, v] of [
      [1, '2.5'],
      [3, '3.0'],
      [6, '4.0'],
      [9, '4.5'],
      [12, '5.0'],
      [24, '6.0'],
    ] as const)
      r('gic', t, v);
    this.caps.push({ cents: 100000n, effective: '2026-01-01', seq: this.seq++ });
    for (const f of FUNDS)
      this.yields.push({
        fund: f,
        q: Q.dec(DEFAULT_YIELDS[f]),
        effective: '2026-01-01',
        seq: this.seq++,
      });
    // Dad has 7 days to answer a deposit or withdrawal, to start (stage 8: a setting).
    this.expiryRules.push({ days: 7, effective: '2026-01-01', seq: this.seq++ });
  }

  /** The model's current moment. */
  get clock(): Moment {
    return this.now;
  }

  // ---------------------------------------------------------------- inputs

  addClose(fund: FundId, day: Day, close: string, publishedAt: Moment): void {
    this.closes.set(`${fund}|${day}`, { close: Q.dec(close), publishedAt });
  }

  addSplit(fund: FundId, day: Day, from: bigint, to: bigint): void {
    this.splits.push({ fund, day, from, to });
  }

  /** The nightly run doesn't happen on these days; the next one catches up. */
  skipNights(days: Iterable<Day>): void {
    for (const d of days) this.skipped.add(d);
  }

  openAccount(id: string): void {
    this.kids.set(id, {
      id,
      opened: dayOf(this.now),
      savings: 0n,
      netDeposits: 0n,
      unitChanges: [],
      accruals: new Map(),
      tradeDays: new Set(),
      signed: false,
      moneyMoves: [],
    });
  }

  private addRate(r: RateInput): void {
    this.rates.push({ ...r, seq: this.seq++, q: Q.dec(r.rate) });
  }

  // ---------------------------------------------------------------- lookups

  rateOn(vehicle: 'savings' | 'gic', term: number | null, d: Day): Q {
    const same = this.rates.filter((r) => r.vehicle === vehicle && r.term === term && !r.cancelled);
    const special = same
      .filter((r) => r.special && r.effective <= d && r.end !== undefined && d <= r.end)
      .sort((a, b) => b.seq - a.seq)[0];
    if (special) return special.q;
    const regular = same
      .filter((r) => !r.special && r.effective <= d)
      .sort((a, b) =>
        a.effective === b.effective ? b.seq - a.seq : a.effective < b.effective ? 1 : -1,
      )[0];
    if (!regular) throw new Error(`no ${vehicle} rate for ${term} on ${d}`);
    return regular.q;
  }

  /** A fund's yearly dividend yield (percent) in force on day d. */
  yieldOn(f: FundId, d: Day): Q {
    return this.yields
      .filter((y) => y.fund === f && y.effective <= d && !y.cancelled)
      .sort((a, b) =>
        a.effective === b.effective ? b.seq - a.seq : a.effective < b.effective ? 1 : -1,
      )[0].q;
  }

  /**
   * Seven days' notice for a cut (stage 8 B2): the first of the 7 days from `today`
   * on which `after` gives less than `before`, or null.
   */
  private firstLowerDay(today: Day, before: Q[], after: Q[]): Day | null {
    for (let i = 0; i < 7; i++) if (after[i].cmp(before[i]) < 0) return addDays(today, i);
    return null;
  }
  private week(today: Day, f: (d: Day) => Q): Q[] {
    return Array.from({ length: 7 }, (_, i) => f(addDays(today, i)));
  }

  capOn(d: Day): bigint {
    const c = this.caps
      .filter((x) => x.effective <= d && !x.cancelled)
      .sort((a, b) =>
        a.effective === b.effective ? b.seq - a.seq : a.effective < b.effective ? 1 : -1,
      )[0];
    return c.cents;
  }

  isTradingDay(market: 'nyse' | 'tsx', d: Day): boolean {
    const wd = weekday(d);
    if (wd === 0 || wd === 6) return false;
    return this.holidays.get(`${market}|${d}`)?.kind !== 'closed';
  }

  /**
   * The close moment in Edmonton time. Closes are set in Toronto time: 4:00 pm, or
   * the early-close time. In Alberta that's 2:00 pm (early: 11:00 am) while Toronto
   * is on summer time, and 3:00 pm (early: 12:00 pm) the rest of the year.
   */
  closeMoment(market: 'nyse' | 'tsx', d: Day): Moment {
    const h = this.holidays.get(`${market}|${d}`);
    const toronto = h?.kind === 'early_close' && h.closesAt ? h.closesAt.slice(0, 5) : '16:00';
    return torontoToEdmonton(d, toronto);
  }

  /** The first close of this fund's market strictly after moment t. */
  nextClose(fund: FundId, t: Moment): { day: Day; at: Moment } {
    const m = MARKET_OF[fund];
    for (let d = dayOf(t); ; d = addDays(d, 1)) {
      if (!this.isTradingDay(m, d)) continue;
      const c = this.closeMoment(m, d);
      if (c > t) return { day: d, at: c };
    }
  }

  private closeOf(fund: FundId, d: Day): Q {
    const c = this.closes.get(`${fund}|${d}`);
    if (!c) throw new Error(`reference model has no close for ${fund} on ${d}`);
    return c.close;
  }

  /** Latest close on or before day d (published by moment `seen`, when given). */
  latestClose(fund: FundId, d: Day, seen?: Moment): Q | null {
    for (let x = d, i = 0; i < 30; x = addDays(x, -1), i++) {
      const c = this.closes.get(`${fund}|${x}`);
      if (c && (!seen || c.publishedAt <= seen)) return c.close;
    }
    return null;
  }

  /**
   * The latest close the database knows at moment t: since the price fix a day's close
   * arrives with the evening run (CONFIRM_RUN), or later when it's published late. This is
   * the price a request is checked against (a sale by amount), not the one it settles at.
   */
  knownClose(fund: FundId, t: Moment): Q | null {
    for (let x = dayOf(t), i = 0; i < 30; x = addDays(x, -1), i++) {
      const c = this.closes.get(`${fund}|${x}`);
      if (!c) continue;
      const arrives = c.publishedAt > at(x, CONFIRM_RUN) ? c.publishedAt : at(x, CONFIRM_RUN);
      if (arrives <= t) return c.close;
    }
    return null;
  }

  unitsAt(kid: string, fund: FundId, t: Moment): Q {
    return sumQ(
      this.kid(kid)
        .unitChanges.filter((u) => u.fund === fund && u.at <= t)
        .map((u) => u.units),
    );
  }

  /**
   * Units for a dividend's working at moment t, as the database counts them when it pays (or later
   * works out) a dividend posted at asOf: a fix's units from the trade's moment when the fix came
   * before asOf, else from the fix itself (R2).
   */
  private divUnitsAt(kid: string, fund: FundId, t: Moment, asOf: Moment): Q {
    return sumQ(
      this.kid(kid)
        .unitChanges.filter(
          (u) =>
            u.fund === fund &&
            (u.divFrom !== undefined && u.postedAt! <= asOf ? u.divFrom : u.at) <= t,
        )
        .map((u) => u.units),
    );
  }

  private kid(id: string): Kid {
    const k = this.kids.get(id);
    if (!k) throw new Error(`unknown kid ${id}`);
    return k;
  }

  gicLabels(): string[] {
    return [...this.gics.keys()];
  }

  // ---------------------------------------------------------------- holds

  private heldCents(kid: string): bigint {
    let h = 0n;
    for (const r of this.reqs.values())
      if (r.kid === kid && r.status === 'pending' && (r.kind === 'withdraw' || r.kind === 'buy'))
        h += r.cents;
    return h;
  }

  private pendingDeposits(kid: string): bigint {
    let p = 0n;
    for (const r of this.reqs.values())
      if (r.kid === kid && r.status === 'pending' && r.kind === 'deposit') p += r.cents;
    return p;
  }

  private available(kid: string): bigint {
    return this.kid(kid).savings - this.heldCents(kid) - this.lateHeld(kid);
  }

  // ---------------------------------------------------------------- the clock

  /** Move time forward to t, applying everything that happens on the way. */
  advanceTo(t: Moment): void {
    if (t < this.now) throw new Error(`model clock can't go back from ${this.now} to ${t}`);
    for (;;) {
      const nextDayStart = at(addDays(dayOf(this.now), 1), '00:00');
      const due = this.nextTimedEvent();
      if (due && due.at <= t && due.at < nextDayStart) {
        this.now = due.at;
        due.run();
        continue;
      }
      if (nextDayStart <= t) {
        this.endOfDay(dayOf(this.now));
        this.now = nextDayStart;
        this.startOfDay(dayOf(this.now));
        continue;
      }
      this.now = t;
      return;
    }
  }

  private nextTimedEvent(): { at: Moment; run: () => void } | null {
    let best: { at: Moment; run: () => void } | null = null;
    const consider = (when: Moment, run: () => void) => {
      if (when >= this.now && (!best || when < best.at)) best = { at: when, run };
    };
    // Earliest first; at the same moment, expiries before settlements (neither happens in the script).
    for (const r of this.reqs.values()) {
      if (r.status !== 'pending') continue;
      if (r.kind === 'deposit' || r.kind === 'withdraw') {
        consider(r.expiresAt!, () => {
          r.status = 'expired';
        });
      } else if (r.settleAt) {
        consider(r.settleAt, () => this.settle(r));
      }
    }
    for (const sc of this.scheduled)
      consider(sc.at, () => {
        this.scheduled.splice(this.scheduled.indexOf(sc), 1);
        sc.run();
      });
    return best;
  }

  // ---------------------------------------------------------------- late money
  //
  // Dad's decision (2026-10-08): savings interest never waits for fund prices. The fund
  // work goes day by day (a day's work waits until everything it needs has arrived, and
  // later days wait behind it), but within a day each trade settles, and each fund's
  // dividend is paid, as soon as its own close is there. If a trade or dividend posts
  // after that day's interest was worked out, its savings side counts from the start of
  // the first day whose interest wasn't worked out yet, and money that reached savings
  // late gets the interest it missed. Until the run posts it, that money can't be used.

  /** The nightly run happens on day d (not one of the skipped nights). */
  private runsOn(d: Day): boolean {
    return !this.skipped.has(d);
  }

  /** The day of the first nightly run at or after moment m. */
  private runOf(m: Moment): Day {
    let d = dayOf(m);
    if (at(d, NIGHTLY_RUN) < m) d = addDays(d, 1);
    while (!this.runsOn(d)) d = addDays(d, 1);
    return d;
  }

  /**
   * The first run (as a moment) at or after moment m that can do fund work. Since the price fix
   * each evening has two runs: 4:30 pm (NIGHTLY_RUN) and 9:30 pm (CONFIRM_RUN). A day's close is
   * ready at 9:00 pm, so its own work is at 9:30 pm; after a gap, the next 4:30 pm run does the
   * earlier days' work, whose closes are long ready.
   */
  private fundRunOf(m: Moment): Moment {
    for (let d = dayOf(m); ; d = addDays(d, 1)) {
      if (!this.runsOn(d)) continue;
      if (at(d, NIGHTLY_RUN) >= m) return at(d, NIGHTLY_RUN);
      if (at(d, CONFIRM_RUN) >= m) return at(d, CONFIRM_RUN);
    }
  }

  private laterDay(a: Moment | null, b: Moment): Moment {
    return a !== null && a > b ? a : b;
  }

  /** The run at which fund work for day d has a close it needs (never before that close is ready). */
  private needRun(fund: FundId, closeDay: Day, d: Day): Moment {
    const c = this.closes.get(`${fund}|${closeDay}`);
    if (!c) throw new Error(`reference model has no close for ${fund} on ${closeDay}`);
    const ready = at(d, CONFIRM_AT);
    return this.fundRunOf(c.publishedAt > ready ? c.publishedAt : ready);
  }

  /** The trades settling at day d's close. */
  private tradesOn(d: Day): Req[] {
    return [...this.reqs.values()].filter(
      (r) => r.settleDay === d && (r.kind === 'buy' || r.kind === 'sell' || r.kind === 'sell_all'),
    );
  }

  /** The dividends paid on day d: each fund whose quarter starts its payments that day and
   *  that anyone held, with the quarter's last trading day (whose close it needs). */
  private dividendsOn(d: Day): { fund: FundId; last: Day }[] {
    const out: { fund: FundId; last: Day }[] = [];
    const [y, m] = parts(d);
    if (![1, 4, 7, 10].includes(m)) return out;
    const qStart = mk(y, m, 1);
    for (const f of FUNDS) {
      const market = MARKET_OF[f];
      let first = qStart;
      while (!this.isTradingDay(market, first)) first = addDays(first, 1);
      if (first !== d) continue;
      const held = [...this.kids.values()].some((k) =>
        k.unitChanges.some((u) => u.fund === f && u.at < at(qStart, '00:00')),
      );
      if (!held) continue;
      let last = addDays(qStart, -1);
      while (!this.isTradingDay(market, last)) last = addDays(last, -1);
      out.push({ fund: f, last });
    }
    return out;
  }

  /** The run that finishes all of day d's fund work (null before the first day). */
  private doneRun(d: Day): Moment | null {
    let done: Moment | null = null;
    for (let x = this.firstDay; x <= d; x = addDays(x, 1)) {
      let run = this.laterDay(done, this.fundRunOf(at(x, CONFIRM_AT)));
      for (const r of this.tradesOn(x)) run = this.laterDay(run, this.needRun(r.fund!, x, x));
      for (const v of this.dividendsOn(x))
        run = this.laterDay(run, this.needRun(v.fund, v.last, x));
      done = run;
    }
    return done;
  }

  /** The run that settles a trade at day d's close in this fund. */
  private settleRun(fund: FundId, d: Day): Moment {
    return this.laterDay(this.doneRun(addDays(d, -1)), this.needRun(fund, d, d));
  }

  /** The run that pays fund f's dividend on day d: after all of d's settlements. */
  private dividendRun(fund: FundId, last: Day, d: Day): Moment {
    let run = this.laterDay(this.doneRun(addDays(d, -1)), this.fundRunOf(at(d, CONFIRM_AT)));
    for (const r of this.tradesOn(d)) run = this.laterDay(run, this.needRun(r.fund!, d, d));
    return this.laterDay(run, this.needRun(fund, last, d));
  }

  /** The day money posted by `run` for day d counts from in savings: d itself, or the first
   *  day whose interest wasn't worked out yet when that run posted it. At a 9:30 pm run, that
   *  day's 4:30 pm run has already worked out the day before's interest, so late money counts
   *  from the run's own day. At a 4:30 pm run, the fund work goes first, while interest is only
   *  worked out through the day before the last run (as before the price fix). */
  private savingsDay(d: Day, run: Moment): Day {
    const r = dayOf(run);
    if (run === at(r, CONFIRM_RUN)) return r > d ? r : d;
    let prev = addDays(r, -1);
    while (!this.runsOn(prev)) prev = addDays(prev, -1);
    return prev > d ? prev : d;
  }

  /** The savings interest `cents` would have earned from day `from` up to the day
   *  before `until`, at each day's savings rate, rounded up. */
  private lateInterest(cents: bigint, from: Day, until: Day): bigint {
    let total = Q.ZERO;
    for (let x = from; x < until; x = addDays(x, 1))
      total = total.add(
        Q.of(cents)
          .mul(this.rateOn('savings', null, x))
          .div(Q.of(100 * daysInYear(parts(x)[0]))),
      );
    return total.ceil();
  }

  /** Money that isn't usable yet: in savings for interest, but not posted by the run yet. */
  private lateHolds: { kid: string; cents: bigint; from: Moment; until: Moment }[] = [];

  private lateHeld(kid: string): bigint {
    let h = 0n;
    for (const x of this.lateHolds)
      if (x.kid === kid && x.from <= this.now && this.now < x.until) h += x.cents;
    return h;
  }

  /** Money into savings for day `from`'s fund work, posted by `run`: it counts from day
   *  `day`, with the interest it missed if that's later, and is usable once posted. */
  private creditLate(kid: string, cents: bigint, from: Day, day: Day, run: Moment): void {
    const k = this.kid(kid);
    const posted = run;
    const credit = () => {
      let total = cents;
      const missed = this.lateInterest(cents, from, day);
      if (missed > 0n) {
        total += missed;
        this.postings.push({ kid, day, kind: 'late_interest', cents: missed });
      }
      k.savings += total;
      if (posted > this.now)
        this.lateHolds.push({ kid, cents: total, from: this.now, until: posted });
    };
    if (day === from) credit();
    else this.scheduled.push({ at: at(day, '00:00'), run: credit });
  }

  // ---------------------------------------------------------------- daily rules

  private startOfDay(d: Day): void {
    const [y, m, dd] = parts(d);

    // Splits count from the start of their day.
    for (const s of this.splits.filter((x) => x.day === d)) {
      for (const k of this.kids.values()) {
        const before = this.unitsAt(k.id, s.fund, at(d, '00:00'));
        if (before.sign() <= 0) continue;
        const added = before.mul(Q.of(s.to, s.from)).sub(before);
        k.unitChanges.push({ at: at(d, '00:00'), fund: s.fund, units: added });
        this.postings.push({
          kid: k.id,
          day: d,
          kind: 'split',
          cents: 0n,
          units: added,
          fund: s.fund,
        });
      }
    }

    // GICs mature on their maturity date, with simple interest for the term, rounded up.
    for (const g of this.gics.values()) {
      if (g.status !== 'active' || g.maturity !== d) continue;
      const interest = Q.of(g.principal).mul(g.rate).mul(Q.of(g.term)).div(Q.of(1200)).ceil();
      g.balance += interest;
      g.status = 'matured';
      // She hears about it at the first nightly run on or after its maturity: if that's
      // late, her 7 days start then.
      let told = d;
      while (this.skipped.has(told)) told = addDays(told, 1);
      g.choiceEnds = addDays(d, 7 + diffDays(told, d));
      g.toldAt = at(told, NIGHTLY_RUN);
      if (interest > 0n)
        this.postings.push({
          kid: g.kid,
          day: d,
          kind: 'gic_interest',
          cents: interest,
          gic: g.label,
        });
    }

    // Not chosen within her 7 days: moves to savings at the start of the day they end.
    for (const g of this.gics.values()) {
      if (g.status !== 'matured' || g.choiceEnds !== d) continue;
      this.gicToSavings(g, d);
    }

    // Quarterly dividends on the first trading day of Jan, Apr, Jul and Oct (each fund's own market).
    if ([1, 4, 7, 10].includes(m)) {
      const qStart = mk(y, m, 1);
      for (const f of FUNDS) {
        const market = MARKET_OF[f];
        let first = qStart;
        while (!this.isTradingDay(market, first)) first = addDays(first, 1);
        if (first !== d) continue;
        let last = addDays(qStart, -1);
        while (!this.isTradingDay(market, last)) last = addDays(last, -1);
        const yld = this.yieldOn(f, d);
        // Pro-rata (Dad, 2026-10-08): the units she held at the end of each day of the
        // quarter, counted in units as of the quarter's last close (a later split in the
        // quarter multiplies earlier days), added up and divided by the quarter's days.
        const qFrom = addMonths(qStart, -3);
        const qDays = diffDays(qStart, qFrom);
        const splitsIn = this.splits.filter((s) => s.fund === f && s.day > qFrom && s.day <= last);
        for (const k of this.kids.values()) {
          let unitDays = Q.ZERO;
          for (let x = qFrom; x < qStart; x = addDays(x, 1)) {
            let u = this.divUnitsAt(k.id, f, at(x, '23:59'), this.now);
            for (const s of splitsIn) if (s.day > x) u = u.mul(Q.of(s.to, s.from));
            unitDays = unitDays.add(u);
          }
          if (unitDays.sign() <= 0) continue;
          const close = this.closeOf(f, last);
          // average units × close (dollars) × 100 (cents) × yield% ÷ 100 ÷ 4
          const cents = unitDays.div(Q.of(qDays)).mul(close).mul(yld).div(Q.of(4)).ceil();
          if (cents <= 0n) continue;
          const kidId = k.id;
          this.scheduled.push({
            at: at(d, CONFIRM_RUN),
            run: () => {
              const run = this.dividendRun(f, last, d);
              const day = this.savingsDay(d, run);
              this.postings.push({ kid: kidId, day, kind: 'dividend', cents, fund: f });
              this.creditLate(kidId, cents, d, day, run);
              this.paidDividends.push({
                kid: kidId,
                fund: f,
                qFrom,
                qStart,
                qDays,
                close,
                yld,
                day,
                postedAt: run,
                cents,
              });
            },
          });
        }
      }
    }

    // On the 1st, last month's accruals are posted as one line, rounded up.
    if (dd === 1) {
      const prevMonth = addDays(d, -1).slice(0, 7);
      for (const k of this.kids.values()) {
        const total = sumQ(
          [...k.accruals].filter(([day]) => day.startsWith(prevMonth)).map(([, a]) => a),
        );
        if (total.sign() <= 0) continue;
        const cents = total.ceil();
        k.savings += cents;
        this.postings.push({ kid: k.id, day: d, kind: 'savings_interest', cents });
      }
    }
  }

  private endOfDay(d: Day): void {
    const endMoment = at(d, '23:59');
    for (const k of this.kids.values()) {
      if (d < k.opened) continue;
      // Savings (held money included) plus matured GIC money waiting for her choice.
      const waiting = [...this.gics.values()]
        .filter((g) => g.kid === k.id && g.status === 'matured')
        .reduce((s, g) => s + g.balance, 0n);
      const base = k.savings + waiting;
      if (base > 0n) {
        const rate = this.rateOn('savings', null, d);
        const days = daysInYear(parts(d)[0]);
        const accrued = Q.of(base)
          .mul(rate)
          .div(Q.of(100 * days));
        k.accruals.set(d, accrued);
        this.accrualLog.push({ kid: k.id, day: d, base, rate, days, accrued });
      }

      // End-of-day figures for the graphs.
      const funds = new Map<FundId, bigint>();
      for (const f of FUNDS) {
        const u = this.unitsAt(k.id, f, endMoment);
        const c = this.latestClose(f, d);
        funds.set(f, u.sign() === 0 || !c ? 0n : u.mul(c).mul(Q.of(100)).round());
      }
      const gic = [...this.gics.values()]
        .filter((g) => g.kid === k.id)
        .reduce((s, g) => s + g.balance, 0n);
      const total = k.savings + gic + [...funds.values()].reduce((s, v) => s + v, 0n);
      this.dayFigures.set(`${k.id}|${d}`, { savings: k.savings, gic, funds, total });
    }
  }

  private gicToSavings(g: Gic, d: Day): void {
    const amount = g.balance;
    this.kid(g.kid).savings += amount;
    g.balance = 0n;
    g.status = 'closed';
    this.postings.push({ kid: g.kid, day: d, kind: 'gic_to_savings', cents: amount, gic: g.label });
  }

  private settle(r: Req): void {
    const k = this.kid(r.kid);
    const fund = r.fund!;
    const close = this.closeOf(fund, r.settleDay!);
    const t = r.settleAt!;
    if (r.kind === 'buy') {
      // units = amount ÷ close, rounded up at 8 decimal places
      const units = Q.of(r.cents, 100).div(close).ceilTo(8);
      // The money leaves savings at the close, or from a later day if the close came late
      // (until then it earned savings interest a little longer).
      const day = this.savingsDay(r.settleDay!, this.settleRun(fund, r.settleDay!));
      if (day === r.settleDay) k.savings -= r.cents;
      else {
        // Still held until it leaves savings (the run keeps the request waiting till then).
        this.lateHolds.push({ kid: k.id, cents: r.cents, from: this.now, until: at(day, '00:00') });
        this.scheduled.push({ at: at(day, '00:00'), run: () => (k.savings -= r.cents) });
      }
      k.unitChanges.push({ at: t, fund, units });
      r.units = units;
      this.postings.push({
        kid: k.id,
        day: dayOf(t),
        kind: 'buy',
        cents: r.cents,
        units,
        fund,
        savingsDay: day,
      });
    } else {
      const have = this.unitsAt(k.id, fund, t);
      let units = have;
      if (r.kind === 'sell') {
        // Units for the dollar amount, rounded DOWN at 8 places so she gets what she asked for and
        // keeps the sliver (Dad's decision, stage 3: the spec didn't say). If the price fell and
        // she hasn't enough, sell all (Dad's decision, stage 2).
        const exact = Q.of(r.cents, 100).div(close);
        const need = exact.floorTo(8);
        if (need.cmp(have) < 0) units = need;
      }
      const proceeds = units.mul(close).mul(Q.of(100)).ceil();
      const run = this.settleRun(fund, r.settleDay!);
      const day = this.savingsDay(r.settleDay!, run);
      k.unitChanges.push({ at: t, fund, units: Q.ZERO.sub(units) });
      this.postings.push({ kid: k.id, day, kind: 'sell', cents: proceeds, units, fund });
      this.creditLate(k.id, proceeds, r.settleDay!, day, run);
    }
    r.status = 'settled';
  }

  // ---------------------------------------------------------------- actions

  /** Apply a kid or parent action at moment t. Refused actions change nothing. */
  /** Days Dad has to answer a deposit or withdrawal asked for on day d. */
  expiryDaysOn(d: Day): number {
    const e = this.expiryRules
      .filter((x) => x.effective <= d)
      .sort((a, b) =>
        a.effective === b.effective ? b.seq - a.seq : a.effective < b.effective ? 1 : -1,
      )[0];
    return e.days;
  }

  act(t: Moment, a: Action): Outcome {
    this.advanceTo(t);
    const today = dayOf(t);
    const no = (reason: string): Outcome => ({ ok: false, reason });

    switch (a.kind) {
      case 'sign_agreement': {
        const k = this.kid(a.kid);
        if (k.signed) return no('already signed');
        k.signed = true;
        return { ok: true };
      }
      case 'deposit': {
        // She signs the agreement before her first deposit (Dad, stage 8 B4).
        if (!this.kid(a.kid).signed) return no('the agreement is not signed');
        if (a.cents < MIN_SAVINGS) return no('under the $5 minimum');
        const k = this.kid(a.kid);
        if (k.netDeposits + this.pendingDeposits(a.kid) + a.cents > this.capOn(today))
          return no('over the deposit cap');
        this.reqs.set(a.label, {
          label: a.label,
          kid: a.kid,
          kind: 'deposit',
          cents: a.cents,
          createdAt: t,
          expiresAt: addHours(t, this.expiryDaysOn(today) * 24),
          status: 'pending',
        });
        return { ok: true };
      }
      case 'withdraw': {
        const avail = this.available(a.kid);
        if (a.cents <= 0n || a.cents > avail) return no('more than available');
        if (a.cents < MIN_SAVINGS && a.cents !== avail)
          return no('under $5 without emptying savings');
        this.reqs.set(a.label, {
          label: a.label,
          kid: a.kid,
          kind: 'withdraw',
          cents: a.cents,
          createdAt: t,
          expiresAt: addHours(t, this.expiryDaysOn(today) * 24),
          status: 'pending',
        });
        return { ok: true };
      }
      case 'approve': {
        const r = this.reqs.get(a.label);
        if (!r || r.status !== 'pending') return no('not pending');
        if (r.kind === 'withdraw' && t < addHours(r.createdAt, 24))
          return no('withdrawal under 24 hours old');
        const k = this.kid(r.kid);
        if (r.kind === 'deposit') {
          k.savings += r.cents;
          k.netDeposits += r.cents;
          k.moneyMoves.push({ at: t, cents: r.cents });
          this.postings.push({ kid: k.id, day: today, kind: 'deposit', cents: r.cents });
        } else if (r.kind === 'withdraw') {
          k.savings -= r.cents;
          k.netDeposits -= r.cents;
          k.moneyMoves.push({ at: t, cents: -r.cents });
          this.postings.push({ kid: k.id, day: today, kind: 'withdraw', cents: r.cents });
        } else return no('only deposits and withdrawals need approval');
        r.status = 'approved';
        return { ok: true };
      }
      case 'decline': {
        const r = this.reqs.get(a.label);
        if (!r || r.status !== 'pending' || !(r.kind === 'deposit' || r.kind === 'withdraw'))
          return no('not pending');
        r.status = 'declined';
        return { ok: true };
      }
      case 'buy_gic': {
        if (!GIC_TERMS.includes(a.term)) return no('bad term');
        if (a.cents < MIN_GIC_OR_FUND) return no('under the $10 minimum');
        if (a.cents > this.available(a.kid)) return no('more than available');
        this.kid(a.kid).savings -= a.cents;
        this.newGic(a.label, a.kid, a.cents, a.term, today, t);
        this.postings.push({
          kid: a.kid,
          day: today,
          kind: 'gic_buy',
          cents: a.cents,
          gic: a.label,
        });
        return { ok: true };
      }
      case 'break_gic': {
        const g = this.gics.get(a.gic);
        if (!g || g.status !== 'active') return no('not an active GIC');
        // Principal back, interest forfeited.
        this.kid(g.kid).savings += g.principal;
        this.postings.push({
          kid: g.kid,
          day: today,
          kind: 'gic_break',
          cents: g.principal,
          gic: g.label,
        });
        g.balance = 0n;
        g.status = 'broken';
        g.brokenAt = t;
        return { ok: true };
      }
      case 'choose': {
        const g = this.gics.get(a.gic);
        if (!g || g.status !== 'matured') return no('not waiting for a choice');
        if (g.toldAt && t < g.toldAt) return no('the nightly run has not matured it yet');
        if (a.choice === 'to_savings') {
          this.gicToSavings(g, today);
          return { ok: true };
        }
        const term = a.choice === 'renew' ? g.term : a.term!;
        if (!GIC_TERMS.includes(term)) return no('bad term');
        const amount = g.balance;
        g.balance = 0n;
        g.status = 'closed';
        this.newGic(a.newLabel!, g.kid, amount, term, today, t);
        this.postings.push({
          kid: g.kid,
          day: today,
          kind: 'gic_renew',
          cents: amount,
          gic: a.newLabel!,
        });
        return { ok: true };
      }
      case 'buy':
      case 'sell':
      case 'sell_all': {
        const k = this.kid(a.kid);
        const key = `${a.fund}|${today}`;
        if (k.tradeDays.has(key)) return no('already traded this fund today');
        if (a.kind === 'buy') {
          if (a.cents < MIN_GIC_OR_FUND) return no('under the $10 minimum');
          if (a.cents > this.available(a.kid)) return no('more than available');
        }
        let kind = a.kind;
        if (a.kind !== 'buy') {
          const units = this.unitsAt(a.kid, a.fund, t);
          if (units.sign() <= 0) return no('no units to sell');
          if (a.kind === 'sell') {
            if (a.cents < MIN_GIC_OR_FUND) return no('under the $10 minimum');
            // Dad's decision (stage 7, 2b review): typing the value she's shown (to the
            // nearest cent) sells all, and so does anything up to the exact value when
            // that is a fraction of a cent higher. More than that is refused.
            const close = this.knownClose(a.fund, t);
            if (close) {
              const exact = units.mul(close).mul(Q.of(100));
              const shown = exact.round();
              const amount = Q.of(a.cents);
              const top = exact.cmp(Q.of(shown)) > 0 ? exact : Q.of(shown);
              if (a.cents >= shown && amount.cmp(top) <= 0) kind = 'sell_all';
              else if (amount.cmp(exact) > 0) return no('more than her units are worth');
            }
          }
        }
        const nc = this.nextClose(a.fund, t);
        k.tradeDays.add(key);
        this.reqs.set(a.label, {
          label: a.label,
          kid: a.kid,
          kind,
          fund: a.fund,
          cents: kind === 'sell_all' || a.kind === 'sell_all' ? 0n : a.cents,
          createdAt: t,
          status: 'pending',
          settleAt: nc.at,
          settleDay: nc.day,
        });
        return { ok: true };
      }
      case 'fix_close':
        this.fixClose(t, a.fund, a.day, Q.dec(a.close));
        return { ok: true };
      case 'add_rate': {
        const { vehicle, term } = a.rate;
        const week = () => this.week(today, (d) => this.rateOn(vehicle, term, d));
        const before = week();
        this.addRate(a.rate);
        if (this.firstLowerDay(today, before, week())) {
          this.rates.pop();
          return no("a cut needs 7 days' notice");
        }
        return { ok: true };
      }
      case 'set_cap': {
        const week = () => this.week(today, (d) => Q.of(this.capOn(d)));
        const before = week();
        this.caps.push({ cents: a.cents, effective: a.effective, seq: this.seq++, label: a.label });
        if (this.firstLowerDay(today, before, week())) {
          this.caps.pop();
          return no("a cut needs 7 days' notice");
        }
        return { ok: true };
      }
      case 'set_yield': {
        const week = () => this.week(today, (d) => this.yieldOn(a.fund, d));
        const before = week();
        this.yields.push({
          fund: a.fund,
          q: Q.dec(a.yield),
          effective: a.effective,
          seq: this.seq++,
          label: a.label,
        });
        if (this.firstLowerDay(today, before, week())) {
          this.yields.pop();
          return no("a cut needs 7 days' notice");
        }
        return { ok: true };
      }
      case 'cancel': {
        const rate = this.rates.find((r) => r.label === a.label);
        const cap = this.caps.find((c) => c.label === a.label);
        const yld = this.yields.find((y) => y.label === a.label);
        const target = rate ?? cap ?? yld;
        if (!target) throw new Error(`nothing labelled ${a.label}`);
        if (target.cancelled) return no('already cancelled');
        if (target.effective <= today) return no('already started');
        const week = (): Q[] =>
          rate
            ? this.week(today, (d) => this.rateOn(rate.vehicle, rate.term, d))
            : yld
              ? this.week(today, (d) => this.yieldOn(yld.fund, d))
              : this.week(today, (d) => Q.of(this.capOn(d)));
        const before = week();
        target.cancelled = true;
        if (this.firstLowerDay(today, before, week())) {
          target.cancelled = false;
          return no('cancelling a promised raise needs 7 days');
        }
        return { ok: true };
      }
      case 'correct': {
        // Rounds in her favour: an addition up to the cent, a reduction down.
        const exact = Q.dec(a.amount).mul(Q.of(100));
        if (exact.sign() <= 0) return no('nothing to correct');
        const cents = a.direction === 'add' ? exact.ceil() : exact.floor();
        if (cents === 0n) return no('rounds down to nothing');
        // No single correction larger than the deposit cap.
        if (cents > this.capOn(today)) return no('larger than the deposit cap');
        if (a.direction === 'take' && cents > this.available(a.kid))
          return no('more than her free savings');
        // The line it's linked to: her latest posting of that kind. A reduction can't
        // take more than it, less what earlier fixes took from it.
        const kind = LINE_POSTING[a.line];
        if (!kind) throw new Error(`the model doesn't know "${a.line}" lines`);
        const line = this.postings.filter((p) => p.kid === a.kid && p.kind === kind).at(-1);
        if (!line) return no(`no ${a.line} line`);
        const lineKey = `${a.kid}|${kind}|${line.day}|${line.cents}`;
        const taken = this.takenFromLine.get(lineKey) ?? 0n;
        if (a.direction === 'take' && cents > line.cents - taken)
          return no('more than the line it fixes');
        // The extra check: a confirming tap for every reduction; the amount typed
        // again for an addition over $100.
        if ((a.direction === 'take' || cents > 10_000n) && !a.checked)
          return no('needs the extra check');
        if (a.direction === 'take') this.takenFromLine.set(lineKey, taken + cents);
        const k = this.kid(a.kid);
        k.savings += a.direction === 'add' ? cents : -cents;
        // A fix to a deposit or withdrawal is money in or out; any other is earned (stage 8 B3).
        const countsAs = kind === 'deposit' || kind === 'withdraw' ? 'money' : 'earned';
        if (countsAs === 'money')
          k.moneyMoves.push({ at: t, cents: a.direction === 'add' ? cents : -cents });
        this.postings.push({
          kid: k.id,
          day: today,
          kind: a.direction === 'add' ? 'correction_add' : 'correction_take',
          cents,
          countsAs,
        });
        return { ok: true };
      }
      case 'set_expiry':
        if (!Number.isInteger(a.days) || a.days < 3 || a.days > 30)
          return no('expiry is 3 to 30 whole days');
        this.expiryRules.push({ days: a.days, effective: a.effective, seq: this.seq++ });
        return { ok: true };
    }
  }

  private newGic(
    label: string,
    kid: string,
    cents: bigint,
    term: number,
    start: Day,
    createdAt: Moment,
  ): void {
    if (this.gics.has(label)) throw new Error(`duplicate GIC label ${label}`);
    this.gics.set(label, {
      label,
      kid,
      principal: cents,
      rate: this.rateOn('gic', term, start),
      term,
      start,
      maturity: addMonths(start, term),
      status: 'active',
      balance: cents,
      createdAt,
    });
  }

  /** The close stored for a fund and day, to the thousandth (the scenario types fixes from it). */
  storedClose(fund: FundId, day: Day): string {
    return this.closeOf(fund, day).toFixed(3);
  }

  /**
   * Fix a close (R2), worked out here from the rules, not from the database's code:
   *  - each buy that settled at the close should have got amount ÷ close units, rounded up to 8
   *    places; whatever she and earlier fixes of this close don't have yet is added now, at no cost;
   *  - those units would have earned dividends already paid: each such dividend is worked out again
   *    with them, counted from the trade (and with units earlier fixes added after it was paid), less
   *    what she has had for it; the difference, with its savings interest from the day the dividend
   *    was paid to yesterday, each rounded up, goes into savings now;
   *  - on later dividends the added units count from the trade day (divUnitsAt);
   *  - the corrected close is stored, so that day's value in the graphs uses it.
   * The scenario fixes only a close that buys settled at, and not a quarter's last: sales and a
   * quarter's dividend at a fixed close are covered by close_refix_test.sql and close_fix_test.sql.
   */
  private fixClose(t: Moment, fund: FundId, day: Day, close: Q): void {
    const key = `${fund}|${day}`;
    const stored = this.closes.get(key);
    if (!stored) throw new Error(`fix_close: no close stored for ${fund} on ${day}`);
    if (stored.close.eq(close))
      throw new Error('fix_close: the model only fixes a close to a new value');
    this.closeFixes.set(key, (this.closeFixes.get(key) ?? 0) + 1);
    const today = dayOf(t);
    for (const r of this.reqs.values()) {
      if (r.fund !== fund || r.settleDay !== day || r.status !== 'settled') continue;
      if (r.kind !== 'buy')
        throw new Error('fix_close: the model fixes buys only (see close_refix_test)');
      const k = this.kid(r.kid);
      const given = this.fixGivenUnits.get(r.label) ?? Q.ZERO;
      const should = Q.of(r.cents, 100).div(close).ceilTo(8);
      const extra = should.sub(r.units!).sub(given);
      if (extra.sign() <= 0) continue; // a fix only adds
      this.fixGivenUnits.set(r.label, given.add(extra));
      // What the added units would have earned, for each dividend already paid for a quarter that
      // ended on or after the trade day.
      let money = 0n;
      for (const v of this.paidDividends) {
        if (v.kid !== r.kid || v.fund !== fund || addDays(v.qStart, -1) < day) continue;
        // Units this request's earlier fixes added after the dividend was paid: it didn't count them,
        // but those fixes already added what they'd have earned.
        const after = sumQ(
          k.unitChanges
            .filter((u) => u.fixOf === r.label && u.postedAt! > v.postedAt)
            .map((u) => u.units),
        );
        const amount = (plus: Q): bigint => {
          let unitDays = Q.ZERO;
          for (let x = v.qFrom; x < v.qStart; x = addDays(x, 1)) {
            let u = this.divUnitsAt(r.kid, fund, at(x, '23:59'), v.postedAt);
            if (x >= day) u = u.add(plus);
            unitDays = unitDays.add(u);
          }
          return unitDays.div(Q.of(v.qDays)).mul(v.close).mul(v.yld).div(Q.of(4)).ceil();
        };
        const had = after.sign() > 0 ? amount(after) : v.cents;
        const miss = amount(after.add(extra)) - had;
        if (miss <= 0n) continue;
        money += miss + this.lateInterest(miss, v.day, today);
      }
      k.unitChanges.push({
        at: t,
        fund,
        units: extra,
        divFrom: r.settleAt!,
        postedAt: t,
        fixOf: r.label,
      });
      this.postings.push({
        kid: r.kid,
        day: today,
        kind: 'fix_units',
        cents: 0n,
        units: extra,
        fund,
      });
      if (money > 0n) {
        k.savings += money;
        this.postings.push({
          kid: r.kid,
          day: today,
          kind: 'fix_money',
          cents: money,
          countsAs: 'earned',
        });
      }
    }
    this.closes.set(key, { close, publishedAt: stored.publishedAt });
    // The graphs read past days at the stored closes: the fixed day, and any day after it that the
    // next close hasn't reached yet, now show the corrected close.
    for (const k of this.kids.values()) {
      for (let d = day; d < today; d = addDays(d, 1)) {
        if (d > day && this.closes.has(`${fund}|${d}`)) break;
        const fig = this.dayFigures.get(`${k.id}|${d}`);
        if (!fig) continue;
        const u = this.unitsAt(k.id, fund, at(d, '23:59'));
        const v = u.sign() === 0 ? 0n : u.mul(close).mul(Q.of(100)).round();
        fig.total += v - fig.funds.get(fund)!;
        fig.funds.set(fund, v);
      }
    }
  }

  // ---------------------------------------------------------------- what the screens should show

  snapshot(kid: string): Snapshot {
    const k = this.kid(kid);
    const today = dayOf(this.now);
    const gics = new Map<string, bigint>();
    for (const g of this.gics.values())
      if (g.kid === kid && g.balance !== 0n) gics.set(g.label, g.balance);
    const gicTotal = [...gics.values()].reduce((s, v) => s + v, 0n);
    const units = new Map<FundId, Q>();
    const fundValue = new Map<FundId, bigint>();
    for (const f of FUNDS) {
      const u = this.unitsAt(kid, f, this.now);
      units.set(f, u);
      const c = this.latestClose(f, today, this.now);
      // A value shown, not money posted: nearest cent.
      fundValue.set(f, u.sign() === 0 || !c ? 0n : u.mul(c).mul(Q.of(100)).round());
    }
    const held = this.heldCents(kid);
    const total = k.savings + gicTotal + [...fundValue.values()].reduce((s, v) => s + v, 0n);
    const room = this.capOn(today) - k.netDeposits - this.pendingDeposits(kid);
    return {
      savings: k.savings,
      held,
      available: k.savings - held,
      gics,
      gicTotal,
      units,
      fundValue,
      total,
      netDeposits: k.netDeposits,
      capRoom: room > 0n ? room : 0n,
    };
  }

  gicInfo(label: string): {
    start: Day;
    maturity: Day;
    rate: Q;
    principal: bigint;
    status: string;
  } {
    const g = this.gics.get(label);
    if (!g) throw new Error(`unknown GIC ${label}`);
    return {
      start: g.start,
      maturity: g.maturity,
      rate: g.rate,
      principal: g.principal,
      status: g.status,
    };
  }

  requestStatus(label: string): string | undefined {
    return this.reqs.get(label)?.status;
  }

  settlementOf(label: string): { day: Day; at: Moment } | undefined {
    const r = this.reqs.get(label);
    return r?.settleAt ? { day: r.settleDay!, at: r.settleAt } : undefined;
  }

  /**
   * Stage 10: the badges a kid has earned by the end of a day, and the day each was earned,
   * worked out here independently from the plan's definitions (docs/plans/stage10-plan.md).
   * There are no goals in the scripted year, so Goal reached never appears.
   */
  expectedBadges(kid: string, through: Day): Map<string, Day> {
    const out = new Map<string, Day>();
    const end = at(addDays(through, 1), '00:00');
    const gics = [...this.gics.values()].filter((g) => g.kid === kid && g.createdAt < end);
    const minDay = (ds: Day[]) => ds.sort()[0];

    // First GIC: the first one she bought.
    if (gics.length) out.set('first_gic', minDay(gics.map((g) => g.start)));
    // Kept it to the end: the first that matured (never a broken one).
    const matured = gics.filter(
      (g) => (g.status === 'matured' || g.status === 'closed') && g.maturity <= through,
    );
    if (matured.length) out.set('gic_to_end', minDay(matured.map((g) => g.maturity)));
    // GIC ladder: when a GIC was bought, 3 different maturity dates among her GICs of 0 or
    // more that were bought, not broken, and not yet at their maturity day.
    for (const c of [...gics].sort((a, b) => (a.createdAt < b.createdAt ? -1 : 1))) {
      const dates = new Set(
        gics
          .filter(
            (g) =>
              g.principal >= MIN_GIC_OR_FUND &&
              g.createdAt <= c.createdAt &&
              (!g.brokenAt || g.brokenAt > c.createdAt) &&
              dayOf(c.createdAt) < g.maturity,
          )
          .map((g) => g.maturity),
      );
      if (dates.size >= 3) {
        out.set('gic_ladder', dayOf(c.createdAt));
        break;
      }
    }
    // First dollar of interest: savings, GIC and late interest add up to .00.
    let total = 0n;
    for (const p of [...this.postings]
      .filter((x) => x.kid === kid && x.day <= through)
      .filter(
        (x) =>
          x.kind === 'savings_interest' || x.kind === 'gic_interest' || x.kind === 'late_interest',
      )
      .sort((a, b) => (a.day < b.day ? -1 : a.day > b.day ? 1 : 0))) {
      total += p.cents;
      if (total >= 100n) {
        out.set('first_dollar', p.day);
        break;
      }
    }
    // Cool in a drop: a close at least 10% below the highest close on a day she held the fund
    // (after-split terms; per holding period; one chance per high), holding 0 or more; then
    // 30 days with no sale and no sell request waiting.
    let best: Day | undefined;
    for (const f of FUNDS) {
      const changes = this.kid(kid).unitChanges.filter((u) => u.fund === f);
      if (!changes.length) continue;
      const first = minDay(changes.map((u) => dayOf(u.at)));
      let period = 0;
      let high: Q | null = null;
      const tried = new Set<string>();
      for (const d of daysFrom(first, through)) {
        const c = this.closes.get(`${f}|${d}`);
        if (!c) continue;
        const units = this.unitsAt(kid, f, at(d, '23:59'));
        if (units.sign() <= 0) {
          period++;
          high = null;
          continue;
        }
        let adj = c.close;
        for (const s of this.splits)
          if (s.fund === f && s.day > d) adj = adj.mul(Q.of(s.from, s.to));
        if (!high || adj.cmp(high) > 0) high = adj;
        const key = `${period}|${high.toFixed(8)}`;
        if (tried.has(key)) continue;
        if (adj.cmp(high.mul(Q.dec('0.9'))) > 0 || units.mul(c.close).cmp(Q.of(10)) < 0) continue;
        tried.add(key);
        const last = addDays(d, 30);
        if (last > through) continue;
        const sold = this.postings.some(
          (p) => p.kid === kid && p.kind === 'sell' && p.fund === f && p.day >= d && p.day <= last,
        );
        const asked = [...this.reqs.values()].some(
          (r) =>
            r.kid === kid &&
            r.fund === f &&
            (r.kind === 'sell' || r.kind === 'sell_all') &&
            r.createdAt < at(addDays(d, 31), '00:00') &&
            (r.status === 'pending' || (r.settleAt !== undefined && r.settleAt >= at(d, '00:00'))),
        );
        if (!sold && !asked) {
          if (!best || last < best) best = last;
          break;
        }
      }
    }
    if (best) out.set('drop_held', best);
    return out;
  }

  /**
   * Stage 11: a kid's statement for a month, worked out here from the model's own postings
   * and end-of-day figures (docs/plans/stage11-plan.md). A money line counts on the day it's
   * dated; a buy's money leaves savings on its savingsDay. Fund gains are worked out on their
   * own: each fund's value at the end, minus at the start, minus paid for buys, plus got from sells.
   */
  expectedStatement(
    kid: string,
    month: Day,
  ): {
    from: Day;
    to: Day;
    start: bigint;
    moneyIn: bigint;
    moneyOut: bigint;
    interest: bigint;
    dividends: bigint;
    fundGains: bigint;
    fixes: bigint;
    end: bigint;
  } {
    const k = this.kid(kid);
    const [y, m] = parts(month);
    const from = k.opened > month ? k.opened : month;
    const to = addDays(addMonths(mk(y, m, 1), 1), -1);
    const figs = (d: Day) => this.dayFigures.get(`${kid}|${d}`);
    const start = figs(addDays(from, -1))?.total ?? 0n;
    const end = figs(to)!.total;
    const inWindow = (d: Day) => d >= from && d <= to;
    let moneyIn = 0n;
    let moneyOut = 0n;
    let interest = 0n;
    let dividends = 0n;
    let fixes = 0n;
    let paid = 0n;
    let got = 0n;
    for (const p of this.postings) {
      if (p.kid !== kid) continue;
      if (p.kind === 'buy') {
        if (inWindow(p.savingsDay ?? p.day)) paid += p.cents;
        continue;
      }
      if (!inWindow(p.day)) continue;
      if (p.kind === 'deposit') moneyIn += p.cents;
      else if (p.kind === 'withdraw') moneyOut += p.cents;
      else if (
        p.kind === 'savings_interest' ||
        p.kind === 'gic_interest' ||
        p.kind === 'late_interest'
      )
        interest += p.cents;
      else if (p.kind === 'dividend') dividends += p.cents;
      else if (p.kind === 'sell') got += p.cents;
      else if (p.kind === 'fix_money') fixes += p.cents;
      else if (p.kind === 'correction_add' || p.kind === 'correction_take') {
        const signed = p.kind === 'correction_add' ? p.cents : -p.cents;
        if (p.countsAs === 'money') {
          if (signed > 0n) moneyIn += signed;
          else moneyOut -= signed;
        } else fixes += signed;
      }
    }
    let fundGains = 0n;
    for (const f of FUNDS) {
      const atEnd = figs(to)?.funds.get(f) ?? 0n;
      const atStart = figs(addDays(from, -1))?.funds.get(f) ?? 0n;
      fundGains += atEnd - atStart;
    }
    fundGains += got - paid;
    return { from, to, start, moneyIn, moneyOut, interest, dividends, fundGains, fixes, end };
  }

  /**
   * Stage 11: the what-if on day `today`, worked out here from the plan's rules (savings, 1-year
   * GICs, the Nasdaq-100), from her money moments, the model's rates, closes, splits and yields.
   */
  expectedWhatIf(
    kid: string,
    today: Day,
  ): {
    savings: bigint;
    gic: bigint;
    gicsGrowing: number;
    nasdaq: bigint;
    dividends: bigint;
  } | null {
    const moves = [...this.kid(kid).moneyMoves].sort((a, b) =>
      a.at < b.at ? -1 : a.at > b.at ? 1 : 0,
    );
    if (!moves.length) return null;
    const fund: FundId = 'nasdaq100';
    const market = MARKET_OF[fund];
    const first = dayOf(moves[0].at);
    // Savings
    let sBal = 0n;
    let sAcc = Q.ZERO;
    // GICs
    const gics: { p: bigint; rate: Q; mat: Day; on: boolean }[] = [];
    let gCash = 0n;
    // The Nasdaq-100
    let units = Q.ZERO;
    let nCash = 0n;
    let divs = 0n;
    const pending = moves
      .filter((x) => x.cents > 0n)
      .map((x) => {
        const c = this.nextClose(fund, x.at);
        return { amt: x.cents, at: c.at, day: c.day, done: false };
      });
    const hist = new Map<Day, Q>();
    const finalClose = (d: Day) => this.closes.get(`${fund}|${d}`)?.close ?? null;
    const buy = (pd: { amt: bigint; day: Day; done: boolean }) => {
      const c = finalClose(pd.day);
      if (!c) return;
      units = units.add(Q.of(pd.amt, 100).div(c).ceilTo(8));
      pd.done = true;
    };
    for (const d of daysFrom(first, today)) {
      const [y, m, dd] = parts(d);
      if (dd === 1) {
        sBal += sAcc.ceil();
        sAcc = Q.ZERO;
      }
      for (const g of gics)
        if (g.on && g.mat === d) {
          g.p += Q.of(g.p).mul(g.rate).mul(Q.of(12)).div(Q.of(1200)).ceil();
          g.rate = this.rateOn('gic', 12, d);
          g.mat = addMonths(d, 12);
        }
      for (const s of this.splits)
        if (s.fund === fund && s.day === d) units = units.mul(Q.of(s.to, s.from));
      if ([1, 4, 7, 10].includes(m)) {
        const qStart = mk(y, m, 1);
        let payDay = qStart;
        while (!this.isTradingDay(market, payDay)) payDay = addDays(payDay, 1);
        if (payDay === d) {
          let last = addDays(qStart, -1);
          while (!this.isTradingDay(market, last)) last = addDays(last, -1);
          const close = finalClose(last);
          if (close) {
            const qFrom = addMonths(qStart, -3);
            const qDays = diffDays(qStart, qFrom);
            const splitsIn = this.splits.filter(
              (s) => s.fund === fund && s.day > qFrom && s.day <= last,
            );
            let unitDays = Q.ZERO;
            for (let x = qFrom; x < qStart; x = addDays(x, 1)) {
              let u = hist.get(x) ?? Q.ZERO;
              for (const s of splitsIn) if (s.day > x) u = u.mul(Q.of(s.to, s.from));
              unitDays = unitDays.add(u);
            }
            if (unitDays.sign() > 0) {
              const cents = unitDays
                .div(Q.of(qDays))
                .mul(close)
                .mul(this.yieldOn(fund, d))
                .div(Q.of(4))
                .ceil();
              nCash += cents;
              divs += cents;
            }
          }
        }
      }
      for (const mv of moves.filter((x) => dayOf(x.at) === d)) {
        for (const pd of pending) if (!pd.done && pd.at <= mv.at) buy(pd);
        if (mv.cents > 0n) {
          sBal += mv.cents;
          gics.push({
            p: mv.cents,
            rate: this.rateOn('gic', 12, d),
            mat: addMonths(d, 12),
            on: true,
          });
        } else {
          let need = -mv.cents;
          sBal = sBal - need > 0n ? sBal - need : 0n;
          // GICs: cash first, then break the newest.
          for (let i = gics.length - 1; gCash < need && i >= 0; i--)
            if (gics[i].on) {
              gCash += gics[i].p;
              gics[i].on = false;
            }
          gCash = gCash - need > 0n ? gCash - need : 0n;
          // The Nasdaq-100: unbought money first, then cash, then sell at the latest close before it.
          for (const pd of pending)
            if (!pd.done && pd.at > mv.at && need > 0n) {
              const n = need < pd.amt ? need : pd.amt;
              pd.amt -= n;
              need -= n;
            }
          const fromCash = need < nCash ? need : nCash;
          nCash -= fromCash;
          need -= fromCash;
          if (need > 0n && units.sign() > 0) {
            let close: Q | null = null;
            for (let x = d, i = 0; i < 30 && !close; x = addDays(x, -1), i++)
              if (this.isTradingDay(market, x) && this.closeMoment(market, x) <= mv.at)
                close = finalClose(x);
            if (close) {
              const want = Q.of(need, 100).div(close).ceilTo(8);
              const sell = want.cmp(units) < 0 ? want : units;
              const proceeds = sell.mul(close).mul(Q.of(100)).ceil();
              units = units.sub(sell);
              nCash = nCash + proceeds - need > 0n ? nCash + proceeds - need : 0n;
            }
          }
        }
      }
      for (const pd of pending) if (!pd.done && pd.day <= d && pd.amt > 0n) buy(pd);
      hist.set(d, units);
      if (d < today)
        sAcc = sAcc.add(
          Q.of(sBal)
            .mul(this.rateOn('savings', null, d))
            .div(Q.of(100 * daysInYear(y))),
        );
    }
    const lastClose = this.latestClose(fund, today) ?? Q.ZERO;
    const unbought = pending.filter((pd) => !pd.done).reduce((s, pd) => s + pd.amt, 0n);
    return {
      savings: sBal,
      gic: gCash + gics.filter((g) => g.on).reduce((s, g) => s + g.p, 0n),
      gicsGrowing: gics.filter((g) => g.on).length,
      nasdaq: nCash + unbought + units.mul(lastClose).mul(Q.of(100)).round(),
      dividends: divs,
    };
  }
}

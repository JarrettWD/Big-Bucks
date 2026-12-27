// Every word on the Graphs tab, in one place. Listed in docs/MESSAGES.md §10.

import { formatCents, toCents, type Cents } from '../../lib/money';
import { formatDate } from '../../lib/format';
import type { DayLabel } from '../../charts/chartStyle';
import type { FundRange, GraphName, GraphTab, WorthRange } from './graphData';
import { formatPrice, signedPct } from './graphData';

export const TITLE = 'Graphs';

export const TAB_LABEL: Record<GraphTab, string> = {
  worth: 'Total worth',
  mix: 'Mix',
  gics: 'GICs',
  funds: 'Funds',
};

export const HEADING: Record<GraphName, string> = {
  worth: 'Total worth over time',
  growth: 'How each option grew',
  mix: 'My mix today',
  gics: 'GIC ladder',
  funds: 'Stock fund detail',
  markets: 'Compare the markets 🌎',
};

/** One sentence on what each graph shows. */
export const WHAT: Record<GraphName, string> = {
  worth:
    'Your total worth, next to the money you’ve put in (minus what you’ve taken out). The gap between them is what your money earned.',
  growth:
    'How much each option grew by itself. Money you put in or take out doesn’t count, only what it earned.',
  mix: 'Where your money is today.',
  gics: 'When each of your GICs is ready, so you can see when your money unlocks.',
  funds: 'The price of one unit of a fund, with your buys and sells marked.',
  markets: 'Same time, different markets. Each fund follows a different group of companies.',
};

/** The **?** words on each graph, each shown beside its **?**. */
export const WORDS = 'Words to know';
export const TERMS: Record<GraphName, string[]> = {
  worth: ['Total worth', 'Net deposits', 'Money earned'],
  growth: ['Growth', 'Risk'],
  mix: ['Diversification'],
  gics: ['GIC ladder', 'Maturity'],
  funds: ['Unit price', 'Volatility', 'Rate of return'],
  markets: ['Stock fund', 'Diversification'],
};

/** Where a graph calls a glossary term by another name (Dad, 2026-12-18). */
export const TERM_LABEL: Record<string, string> = { 'Net deposits': 'You put in' };

/** A short lesson under each graph. */
export const LESSON: Partial<Record<GraphName, string>> = {
  growth:
    'Savings grows slow and steady, GICs grow in a step when they’re ready, and funds bounce up and down.',
  mix: 'Spreading your money out is called diversification: one bad day doesn’t hurt as much.',
  funds: 'Buying low and selling high is hard to time. Nobody knows tomorrow’s price.',
};

export const RANGE_LABEL: Record<WorthRange | FundRange, { short: string; long: string }> = {
  '1M': { short: '1M', long: '1 month' },
  '3M': { short: '3M', long: '3 months' },
  '6M': { short: '6M', long: '6 months' },
  '1Y': { short: '1Y', long: '1 year' },
  All: { short: 'All', long: 'All of it' },
  first: { short: 'Since I bought', long: 'Since your first buy' },
};

export const RANGE_GROUP = 'Time range';
export const UNIT_GROUP = 'Show in';
export const UNIT_DOLLARS = { short: '$', long: 'Dollars' };
export const UNIT_PERCENT = { short: '%', long: 'Percent' };
export const FUND_GROUP = 'Which fund?';

/**
 * The days under a chart, and the ways to write one, fullest first; the chart takes the fullest
 * that fits. Over more than about 3 months it names months, not days.
 */
export function dayAxis(days: string[], year: number): { days: string[]; labels: DayLabel[] } {
  const day = (d: string) => formatDate(d, year);
  const dayOnly = (d: string) => formatDate(d);
  const month = (d: string) => dayOnly(d).split(' ')[0];
  const monthYear = (d: string) =>
    d.startsWith(`${year}-`) ? month(d) : `${month(d)} ${d.slice(0, 4)}`;
  const yearOnly = (d: string) => d.slice(0, 4);
  const months = new Set(days.map((d) => d.slice(0, 7))).size;
  return { days, labels: months > 4 ? [monthYear, month, yearOnly] : [day, dayOnly, month] };
}

export const SHOW_TABLE = 'Show as a table';
export const HIDE_TABLE = 'Hide the table';
export const LOADING = 'Loading the graph…';
export const LOAD_FAILED =
  'Big Bucks couldn’t load this graph just now. Please try again in a minute.';
export const TRY_AGAIN = 'Try again';
export const NOTHING_YET =
  'Nothing to show yet. Once you have money in Big Bucks, it’ll show up here.';

// ---- Total worth ----

export const DOT_KEY =
  'A dot marks a day you put money in or took it out, so new money isn’t mistaken for growth.';
export const DOT_IN = 'Money in';
export const DOT_OUT = 'Money out';
export function flowWords(flow: Cents): string {
  const c = toCents(flow);
  if (c > 0n) return `You put in ${formatCents(c)} that day`;
  if (c < 0n) return `You took out ${formatCents(-c)} that day`;
  return '';
}
export const COL_DAY = 'Day';
export const COL_TOTAL = 'Total';
export const COL_IN_OUT = 'Money in or out';
export const WORTH_NOW = 'Worth now';
export const PUT_IN = 'You put in';
export const MONEY_EARNED = 'Your money earned';
export const FUNDS = 'Funds';
/** The switch on Total worth (Dad, 2026-12-18). */
export const LINE_GROUP = 'Which line?';
export const LINE_WORTH = 'Worth';
export const LINE_EARNED = 'Earned';
/** The key's name for the grey stripes, only when there are some. */
export const BELOW_PUT_IN = 'Below what you put in';
/** Under the figure, only when she's ahead. */
export const CHEER = 'That’s what your money has made for you. 🎉';
/** Above the Earned line. */
export const EARNED_WHAT =
  'Only what your money earned. Putting money in or taking it out doesn’t move this line.';
/** When the time shown begins after her money had already moved off $0. */
export function earnedStart(earned: Cents, day: string): string {
  const c = toCents(earned);
  if (c === 0n) return '';
  const why =
    c > 0n
      ? `that’s what your money had already earned by ${day}`
      : `your total worth was less than you put in on ${day}`;
  return `It starts at ${formatCents(earned, { sign: true })} because ${why}. Pick All to see it from $0.`;
}

// ---- Growth ----

export function growthKey(pct: number | string, earned: Cents, unit: 'pct' | 'cents'): string {
  return unit === 'pct' ? signedPct(pct) : formatCents(earned, { sign: true });
}
/** The card shares Total worth's time buttons, which may be off the screen by now. */
export const since = (day: string) => `Since ${day}, the same time as the graph above.`;
export const COL_GROWTH = (name: string) => `${name}`;

// ---- What her money earned ----

export const LINE_TOTAL = 'Total worth';
export const COL_EARNED = 'Earned';
export function earnedSentence(earned: Cents): string {
  const c = toCents(earned);
  if (c > 0n) return `So far, your money has earned ${formatCents(c)}. 🎉`;
  if (c < 0n)
    return `Right now your total worth is ${formatCents(-c)} less than you put in. Funds go up and down, so that can change.`;
  return 'Your total worth is the same as the money you put in.';
}
/** Under the three figures, only when she's behind. */
export const BEHIND_NOTE =
  'Right now your total worth is less than you put in. Funds go up and down, so that can change.';

// ---- My mix ----

export const COL_OPTION = 'Option';
export const COL_VALUE = 'Worth';
export const COL_SHARE = 'Share';
export function allIn(name: string): string {
  return `All your money is in ${name} right now.`;
}

// ---- GIC ladder ----

export const NO_GICS = 'You don’t have any GICs right now. You can buy one on Buy / Sell.';
export const LADDER_TODAY = 'Today';
export const LADDER_1Y = '1 year';
export const LADDER_2Y = '2 years';
export function ladderLine(
  g: { principal_cents: Cents; term_months: number; rate: string },
  termLabel: string,
  rate: string,
): string {
  return `${formatCents(g.principal_cents)} · ${termLabel} at ${rate}`;
}
export function ladderReady(maturity: string, ready: boolean, at: Cents, year: number): string {
  return ready
    ? `Ready now: ${formatCents(at)}`
    : `Ready ${formatDate(maturity, year)}: ${formatCents(at)}`;
}
export const COL_GIC = 'GIC';
export const COL_START = 'Started';
export const COL_READY = 'Ready';
export const COL_AT_READY = 'You’ll get';
export const READY_NOW = 'Now';

// ---- Stock fund detail ----

export const BUY = 'You bought';
export const SELL = 'You sold';
export const NOTES_HEADING = 'Big market days';
/** One general note above the big days (block 2, S1; MESSAGES §10). */
export const BIG_DAYS_NOTE =
  'Markets have big days in both directions — sometimes a few in a row. One big day doesn’t tell you what comes next, and over many years markets have usually recovered from drops.';
/** "▼ down 6.3%" / "▲ up 3.5%", from bigMove's text. */
export function bigMoveWords(move: string): { arrow: '▲' | '▼'; up: boolean; text: string } {
  const up = !move.startsWith('-');
  const size = up ? move : move.slice(1);
  return { arrow: up ? '▲' : '▼', up, text: `${up ? 'up' : 'down'} ${size}%` };
}
export const COL_PRICE = 'Unit price';
export const COL_CHANGE = 'Change';
export const COL_YOU = 'You';
/** The glossary term for the **?** beside a fixed trade (Settings → ? explanations). */
export const PRICE_FIXED_TERM = 'Price fixed';
export const PRICE_FIXED = 'price fixed';
export const PRICE_FIXED_KEPT = 'price fixed, you kept the better price';
export function tradeWords(
  t: {
    side: 'buy' | 'sell';
    amount_cents: Cents;
    price: number | string;
    fixed?: 'fixed' | 'kept';
  },
  price = formatPrice,
): string {
  const tag =
    t.fixed === 'fixed' ? ` · ${PRICE_FIXED}` : t.fixed === 'kept' ? ` · ${PRICE_FIXED_KEPT}` : '';
  return `${t.side === 'buy' ? BUY : SELL} ${formatCents(t.amount_cents)} at ${price(t.price)}${tag}`;
}
export const FUND_PCT_LABEL = 'The fund’s change while you had it';
export const MONEY_LABEL = 'Your money’s change';
export const WORTH_LABEL = 'Worth now';
export const PAID_LABEL = 'You paid';
/** On the dashed line: what she paid for one unit ("You paid" alone is her total, above). */
export function paidEach(cents: Cents): string {
  return `${PAID_LABEL} ${formatCents(cents)} a unit`;
}
export const PAID_KEY = 'What you paid for one unit, on average';
/** After the fund's change, beside its price. */
export const OVER_TIME = 'over the time shown';

export interface FundFigures {
  /** Labelled figures: the fund's change and her money's change. */
  lines: { label: string; value: string }[];
  /** When there's nothing of hers to show. */
  none?: string;
  /** When the fund's change and her money's change point opposite ways. */
  why?: string;
}

/** −1, 0 or 1. */
export const sign = (v: number | string | bigint) => {
  const s = String(v).trim();
  if (/^-?0*(\.0*)?$/.test(s)) return 0;
  return s.startsWith('-') ? -1 : 1;
};

/**
 * Her fund, for the chosen range. For 1M, 3M and 6M: how the fund did while she
 * had it (time-weighted, %) and how her money did ($), labelled apart, with one
 * plain sentence when they point opposite ways. Since her first buy: what it's
 * worth, what she paid, and her money's change (gain ÷ what she paid).
 */
export function fundFigures(
  name: string,
  range: FundRange,
  c: {
    range_growth_pct: number | string | null;
    range_earned_cents: Cents | null;
    holding: {
      value_cents: Cents;
      cost_cents: Cents;
      gain_cents: Cents;
      return_pct: number | string | null;
    } | null;
  },
): FundFigures {
  if (range === 'first') {
    if (!c.holding) return { lines: [], none: `You don’t own any ${name} right now.` };
    const pct = c.holding.return_pct === null ? '' : ` (${signedPct(c.holding.return_pct)})`;
    return {
      lines: [
        { label: WORTH_LABEL, value: formatCents(c.holding.value_cents) },
        { label: PAID_LABEL, value: formatCents(c.holding.cost_cents) },
        { label: MONEY_LABEL, value: `${formatCents(c.holding.gain_cents, { sign: true })}${pct}` },
      ],
    };
  }
  if (c.range_growth_pct === null || c.range_earned_cents === null)
    return { lines: [], none: `You didn’t own any ${name} in this time.` };
  const fundWay = sign(c.range_growth_pct);
  const moneyWay = sign(toCents(c.range_earned_cents));
  let why: string | undefined;
  if (fundWay > 0 && moneyWay < 0)
    why = `These point different ways because of timing: you had more money in the ${name} on its down days than on its up days. When you buy matters, not just what you buy.`;
  if (fundWay < 0 && moneyWay > 0)
    why = `These point different ways because of timing: you had more money in the ${name} on its up days than on its down days. When you buy matters, not just what you buy.`;
  return {
    lines: [
      { label: FUND_PCT_LABEL, value: signedPct(c.range_growth_pct) },
      { label: MONEY_LABEL, value: formatCents(c.range_earned_cents, { sign: true }) },
    ],
    why,
  };
}

/** The whole fund over the range shown, whether she owned it or not. */
export function fundChange(name: string, pct: number | string | null): string {
  if (pct === null) return '';
  const way = sign(pct);
  const amount = signedPct(pct).replace(/^[+−]/, '');
  if (way === 0) return `Over the whole time shown, the ${name} didn’t change.`;
  return `Over the whole time shown, the ${name} went ${way > 0 ? 'up' : 'down'} ${amount}.`;
}

export const SAVINGS_STEPS =
  'Savings interest arrives on the 1st of each month, so the savings line steps up a little then.';

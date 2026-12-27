// Record a market closure (Stage 12 block 1, item 6): Dad's wording. Every rule, notice and log
// line comes from the database (parent_change_preview runs record_market_closure or
// record_early_close and rolls it back; the real call does it); this only chooses words.

import { formatCents } from '../../lib/money';
import type { ChangePreview } from '../settings/settingsText';

export type Market = 'nyse' | 'tsx';
export type ClosureKind = 'closed' | 'early';

/** A waiting trade the preview found: one that moves to the next close, or one that still happens. */
export interface ClosureTrade {
  request_id: number;
  kid: string;
  is_test: boolean;
  fund: string;
  side: 'buy' | 'sell';
  amount_cents: number | string | null;
  sell_all: boolean;
  /** Her notice, word for word (only on a trade that moves). */
  title?: string;
  body?: string;
}

export interface ClosurePreview extends Omit<ChangePreview, 'facts'> {
  facts: { moving: ClosureTrade[]; staying?: ClosureTrade[] } | null;
}

export const MARKETS: { id: Market; name: string }[] = [
  { id: 'nyse', name: 'New York' },
  { id: 'tsx', name: 'Toronto' },
];

export const TEXT = {
  title: 'Record a market closure',
  intro:
    'Use this only when a market didn’t open, or closed early, on a day Big Bucks expected it to trade (a day of mourning, an outage). Trades waiting for that day’s close move to the next close, and each girl with one is told. Holidays the exchange lists in advance are already in Big Bucks.',
  which: 'Which day',
  market: 'Market',
  marketHelp: 'New York trades the Dow Jones and Nasdaq-100 funds; Toronto trades the TSX fund.',
  chooseMarket: 'Choose a market',
  day: 'Day',
  what: 'What happened',
  closedAllDay: 'Closed all day',
  closedEarly: 'Closed early',
  time: 'It closed at (Toronto time)',
  timeHelp: 'Toronto time, between 9:30 am and 4:00 pm. For example 1:00 pm.',
  note: 'Why',
  noteHelp:
    'For example "National day of mourning" or "Systems outage". It goes in your log. The girls can see this.',
  changes: 'What will happen',
  waiting: 'Choose the market, the day and what happened, and say why, to see what will happen.',
  checking: 'Checking…',
  moving: 'These trades move to the next close:',
  noMoving: 'No trade is waiting for that day’s close, so no girl gets a notice.',
  noMovingEarly: 'No trade was asked for after the early close, so no girl gets a notice.',
  staying: (time: string) => `These still happen at the ${time} close, as usual:`,
  sees: (kid: string) => `${kid} will see:`,
  willRecord: 'This will be recorded:',
  yes: 'Yes, record it',
  saving: 'Recording…',
  done: (summary: string) => `Done. ${summary} It’s in your log.`,
  back: 'Back to the dashboard',
  testTag: 'Test',
};

/** "Dow Jones buy of $10.00", "TSX sale of everything". */
export function tradeLine(t: ClosureTrade): string {
  const what = t.side === 'sell' ? 'sale' : 'buy';
  if (t.sell_all || t.amount_cents === null) return `${t.fund} ${what} of everything`;
  return `${t.fund} ${what} of ${formatCents(t.amount_cents)}`;
}

/** "13:00" → "1:00 pm" (the time Dad picked, as the log line writes it). */
export function clockWords(hhmm: string): string {
  const m = /^(\d{2}):(\d{2})$/.exec(hhmm);
  if (!m) return hhmm;
  const h = Number(m[1]);
  const twelve = h % 12 === 0 ? 12 : h % 12;
  return `${twelve}:${m[2]} ${h < 12 ? 'am' : 'pm'}`;
}

/** What the preview is asked about, or null until everything needed is chosen. */
export function closureArgs(f: {
  market: string;
  day: string;
  kind: ClosureKind;
  time: string;
  note: string;
}): Record<string, string> | null {
  if (f.market === '' || f.day === '' || f.note.trim() === '') return null;
  if (f.kind === 'early') {
    if (f.time === '') return null;
    return { market: f.market, date: f.day, closes_at: f.time, note: f.note };
  }
  return { market: f.market, date: f.day, note: f.note };
}

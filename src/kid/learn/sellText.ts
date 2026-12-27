// Block 2, S4 (Dad, 2026-11-03; block-2-plan, approved 2026-11-30): the reasons she can tap on
// "Why did you sell?", and the selling learning lines. The figures come from the database
// (kid_sale_units, kid_sale_results, kid_reflections); this only chooses words.

import { formatCents, type Cents } from '../../lib/money';
import { shortAmount } from '../rateHelp';

export type Reason = 'keep_gain' | 'worried' | 'need_money' | 'try_other' | 'other';

/** The five reasons, in Dad's order, as she taps them. */
export const REASONS: { id: Reason; label: string }[] = [
  { id: 'keep_gain', label: 'It went up a lot, and I wanted to keep the gain' },
  { id: 'worried', label: 'I was worried it would go down' },
  { id: 'need_money', label: 'I want the money for something' },
  { id: 'try_other', label: 'I want to try a different fund or a GIC' },
  { id: 'other', label: 'Something else…' },
];

/** "You sold because: I was worried it would go down." ("Something else" without the dots.) */
export function becauseLine(reason: string | null | undefined): string | null {
  const r = REASONS.find((x) => x.id === reason);
  if (!r) return null;
  const words = r.id === 'other' ? 'Something else' : r.label;
  return `You sold because: ${words}.`;
}

export interface SaleResult {
  request_id: number;
  sold_cents: Cents;
  cost_cents: Cents;
  asked_cents: Cents | null;
  price_fell: boolean;
  fixed: boolean;
}

/** "You sold for $10.00. Those units cost you $10.11, so you lost 11¢." (null for a fixed close). */
export function soldForLine(s: SaleResult): string | null {
  if (s.fixed) return null;
  const sold = BigInt(String(s.sold_cents));
  const cost = BigInt(String(s.cost_cents));
  const diff = sold - cost;
  const ending =
    diff === 0n
      ? 'so you broke even'
      : diff > 0n
        ? `so you made ${shortAmount(diff)}`
        : `so you lost ${shortAmount(-diff)}`;
  return `You sold for ${formatCents(s.sold_cents)}. Those units cost you ${formatCents(s.cost_cents)}, ${ending}.`;
}

/** When the price fell and a dollar sale sold everything (from settle_trades' ledger note). */
export function priceFellLine(s: SaleResult): string | null {
  if (s.fixed || !s.price_fell || s.asked_cents === null) return null;
  return `The price fell before the close, so your ${formatCents(s.asked_cents)} needed more units than you had. You sold all of them, and ${formatCents(s.sold_cents)} went into your savings.`;
}

/**
 * "That's about 0.17 units at the latest price." The units come from the database, rounded down
 * the way a sale settles; shown here to two decimals, rounded down again from the database's
 * text (no floating point), or "less than 0.01" for a tiny sale.
 */
export function unitsLine(units: string | number): string {
  const m = /^(\d+)(?:\.(\d+))?$/.exec(String(units));
  if (!m) throw new Error(`Not a number of units: "${units}"`);
  const whole = m[1];
  const two = ((m[2] ?? '') + '00').slice(0, 2);
  if (whole === '0' && two === '00') return 'That’s less than 0.01 units at the latest price.';
  return `That’s about ${whole}.${two} units at the latest price.`;
}

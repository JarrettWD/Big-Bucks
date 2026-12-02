// Block 2, S4: the reasons and the selling learning lines, word for word (Dad, 2026-11-03).
import { describe, expect, it } from 'vitest';
import {
  REASONS,
  becauseLine,
  priceFellLine,
  soldForLine,
  unitsLine,
  type SaleResult,
} from './sellText';

const SALE: SaleResult = {
  request_id: 32,
  sold_cents: 1000,
  cost_cents: 1011,
  asked_cents: 1000,
  price_fell: false,
  fixed: false,
};

describe('reasons to tap', () => {
  it('has Dad’s five, in his order', () => {
    expect(REASONS.map((r) => r.label)).toEqual([
      'It went up a lot, and I wanted to keep the gain',
      'I was worried it would go down',
      'I want the money for something',
      'I want to try a different fund or a GIC',
      'Something else…',
    ]);
  });
  it('says why she sold', () => {
    expect(becauseLine('worried')).toBe('You sold because: I was worried it would go down.');
    expect(becauseLine('other')).toBe('You sold because: Something else.');
    expect(becauseLine(null)).toBeNull();
    expect(becauseLine('bored')).toBeNull();
  });
});

describe('selling, the learning lines', () => {
  it('#32: sold for $10.00, units cost $10.11, lost 11¢', () => {
    expect(soldForLine(SALE)).toBe(
      'You sold for $10.00. Those units cost you $10.11, so you lost 11¢.',
    );
  });
  it('a gain, a bigger loss, and breaking even', () => {
    expect(soldForLine({ ...SALE, cost_cents: 950 })).toBe(
      'You sold for $10.00. Those units cost you $9.50, so you made 50¢.',
    );
    expect(soldForLine({ ...SALE, sold_cents: '2000', cost_cents: '2125' })).toBe(
      'You sold for $20.00. Those units cost you $21.25, so you lost $1.25.',
    );
    expect(soldForLine({ ...SALE, cost_cents: 1000 })).toBe(
      'You sold for $10.00. Those units cost you $10.00, so you broke even.',
    );
  });
  it('the price fell, so the dollar sale sold everything', () => {
    const fell = { ...SALE, sold_cents: 940, cost_cents: 980, price_fell: true };
    expect(priceFellLine(fell)).toBe(
      'The price fell before the close, so your $10.00 needed more units than you had. You sold all of them, and $9.40 went into your savings.',
    );
    expect(priceFellLine(SALE)).toBeNull();
  });
  it('says nothing for a sale whose close was fixed (the Graphs label explains it)', () => {
    expect(soldForLine({ ...SALE, fixed: true })).toBeNull();
    expect(priceFellLine({ ...SALE, price_fell: true, fixed: true })).toBeNull();
  });
  it('the units under the amount, rounded down to two decimals, never from floating point', () => {
    expect(unitsLine('0.17636684')).toBe('That’s about 0.17 units at the latest price.');
    expect(unitsLine('2.999')).toBe('That’s about 2.99 units at the latest price.');
    expect(unitsLine('3')).toBe('That’s about 3.00 units at the latest price.');
    expect(unitsLine('0.00412')).toBe('That’s less than 0.01 units at the latest price.');
    expect(() => unitsLine('-1')).toThrow();
  });
});

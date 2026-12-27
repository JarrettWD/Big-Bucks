// The nightly and health functions' plain logic (Stage 4).
import { describe, expect, it } from 'vitest';
import {
  cleanPrice,
  fakeCloses,
  isHosted,
  keyProblem,
  LOCAL_SWITCHES,
  parseDaily,
  priceSource,
  fakeSnapshot,
  inSteps,
  SLOW_CALL_MS,
  STEP_DAYS,
  parseSplits,
  parseWeekly,
  providerSymbol,
  sameKey,
  splitRatio,
  weeklyForBackfill,
} from './lib.ts';

describe('provider symbols', () => {
  it('adds the Toronto suffix for TSX funds only', () => {
    expect(providerSymbol('XIC', 'tsx')).toBe('XIC.TRT');
    expect(providerSymbol('DIA', 'nyse')).toBe('DIA');
  });
});

describe('prices stay exact strings', () => {
  it('keeps digits as they came', () => {
    expect(cleanPrice('423.1500')).toBe('423.1500');
    expect(cleanPrice(' 41.25 ')).toBe('41.25');
  });
  it('refuses anything that is not a positive price with at most 8 decimals', () => {
    for (const bad of ['0', '0.0000', '-1', '1e3', 'abc', '', '1.123456789', '12,5'])
      expect(cleanPrice(bad)).toBeNull();
    expect(cleanPrice(423.15)).toBeNull();
  });
});

describe('the daily series', () => {
  const reply = {
    'Meta Data': { '2. Symbol': 'DIA' },
    'Time Series (Daily)': {
      '2026-10-08': { '1. open': '420.0000', '4. close': '423.1500' },
      '2026-10-07': { '4. close': '421.0100' },
      'not-a-day': { '4. close': '1' },
      '2026-10-06': { '4. close': 'n/a' },
    },
  };
  it('gives each day its close, oldest first, skipping anything malformed', () => {
    expect(parseDaily(reply)).toEqual({
      ok: true,
      value: [
        { date: '2026-10-07', close: '421.0100' },
        { date: '2026-10-08', close: '423.1500' },
      ],
    });
  });
  it('tells a wrong symbol from a used-up limit', () => {
    expect(parseDaily({ 'Error Message': 'Invalid API call.' })).toMatchObject({
      ok: false,
      kind: 'bad_symbol',
    });
    expect(parseDaily({ Note: 'Thank you for using Alpha Vantage!' })).toMatchObject({
      ok: false,
      kind: 'limit',
    });
    expect(
      parseDaily({ Information: 'Our standard API rate limit is 25 requests per day.' }),
    ).toMatchObject({
      ok: false,
      kind: 'limit',
    });
  });
  it('never treats an empty or odd reply as closes', () => {
    expect(parseDaily({})).toMatchObject({ ok: false, kind: 'unexpected' });
    expect(parseDaily(null)).toMatchObject({ ok: false, kind: 'unexpected' });
    expect(parseDaily({ 'Time Series (Daily)': {} })).toMatchObject({ ok: false });
  });
  it('reads the weekly series the same way', () => {
    expect(
      parseWeekly({ 'Weekly Time Series': { '2025-01-10': { '4. close': '425.5000' } } }),
    ).toEqual({
      ok: true,
      value: [{ date: '2025-01-10', close: '425.5000' }],
    });
  });
});

describe('splits', () => {
  it('turns a split factor into whole numbers', () => {
    expect(splitRatio('2.0000')).toEqual({ from: 1, to: 2 });
    expect(splitRatio('3')).toEqual({ from: 1, to: 3 });
    expect(splitRatio('1.5')).toEqual({ from: 2, to: 3 });
    expect(splitRatio('0.5000')).toEqual({ from: 2, to: 1 });
    expect(splitRatio('0.1')).toEqual({ from: 10, to: 1 });
  });
  it('refuses a factor that changes nothing or makes no sense', () => {
    for (const bad of ['1.0000', '0', '', 'two', '-2', '1.0001'])
      expect(splitRatio(bad)).toBeNull();
  });
  it('reads the split list', () => {
    expect(
      parseSplits({
        symbol: 'QQQ',
        data: [
          { effective_date: '2000-03-20', split_factor: '2.0000' },
          { effective_date: 'bad', split_factor: '2' },
        ],
      }),
    ).toEqual({ ok: true, value: [{ date: '2000-03-20', from: 1, to: 2 }] });
    expect(parseSplits({ symbol: 'DIA', data: [] })).toEqual({ ok: true, value: [] });
    expect(parseSplits({})).toEqual({ ok: true, value: [] });
  });
});

describe('the backfill', () => {
  it('keeps weekly closes only before the daily series and no older than two years', () => {
    const weekly = [
      { date: '2024-10-04', close: '1' },
      { date: '2024-10-11', close: '2' },
      { date: '2026-05-15', close: '3' },
      { date: '2026-05-22', close: '4' },
    ];
    const daily = [{ date: '2026-05-20', close: '5' }];
    expect(weeklyForBackfill(weekly, daily, '2024-10-09').map((w) => w.date)).toEqual([
      '2024-10-11',
      '2026-05-15',
    ]);
  });
});

describe('the made-up price source (your own computer only)', () => {
  it('follows on from the last close, the same every time', () => {
    const a = fakeCloses('DIA', { date: '2026-10-08', close: '423.150000' }, [
      '2026-10-09',
      '2026-10-12',
    ]);
    const b = fakeCloses('DIA', { date: '2026-10-08', close: '423.150000' }, [
      '2026-10-12',
      '2026-10-09',
    ]);
    expect(a).toEqual(b);
    expect(a.map((c) => c.date)).toEqual(['2026-10-09', '2026-10-12']);
    for (const c of a) expect(cleanPrice(c.close)).toBe(c.close);
    const first = Number(a[0].close);
    expect(Math.abs(first / 423.15 - 1)).toBeLessThan(0.013);
  });
  it('starts from 100 when nothing is stored yet', () => {
    const [c] = fakeCloses('XIC', null, ['2026-10-09']);
    expect(Math.abs(Number(c.close) - 100)).toBeLessThan(1.3);
  });
});

describe('keys', () => {
  it('match only exactly', () => {
    expect(sameKey('abc', 'abc')).toBe(true);
    expect(sameKey('abd', 'abc')).toBe(false);
    expect(sameKey('ab', 'abc')).toBe(false);
    expect(sameKey('abcd', 'abc')).toBe(false);
    expect(sameKey('', '')).toBe(false);
  });
  it('tell hosted Supabase from your own computer', () => {
    expect(isHosted('https://abcdefghij.supabase.co')).toBe(true);
    expect(isHosted('http://kong:8000')).toBe(false);
    expect(isHosted('not a url')).toBe(true);
  });
  it('refuse a short key, and the local test key on hosted Supabase', () => {
    expect(keyProblem('short', false)).not.toBeNull();
    expect(keyProblem('local-nightly-key-for-this-computer-only', false)).toBeNull();
    expect(keyProblem('local-nightly-key-for-this-computer-only', true)).not.toBeNull();
    expect(keyProblem('x'.repeat(40), true)).toBeNull();
  });
});

// Dad, 2026-10-29: the "price source down" switch exists only on your own computer.
describe('the price source and its test switches', () => {
  const env = (priceSource?: string, switches?: string) => ({ priceSource, switches });

  it('hosted Supabase always uses the real provider, and refuses every test setting', () => {
    expect(priceSource(env(undefined, undefined), null, true)).toEqual({ source: 'real' });
    expect(priceSource(env('', ''), null, true)).toEqual({ source: 'real' });
    // The made-up source, with or without the switches.
    expect(priceSource(env('fake'), null, true)).toHaveProperty('refused');
    expect(priceSource(env('fake', LOCAL_SWITCHES), 'down', true)).toHaveProperty('refused');
    // The switches setting, even alone.
    expect(priceSource(env(undefined, LOCAL_SWITCHES), null, true)).toHaveProperty('refused');
    // The header, even alone, and any value of it.
    expect(priceSource(env(), 'down', true)).toHaveProperty('refused');
    expect(priceSource(env(), '', true)).toHaveProperty('refused');
  });

  it("an address that isn't clearly local counts as hosted, so it refuses too", () => {
    const hosted = isHosted('not a url');
    expect(priceSource(env('fake', LOCAL_SWITCHES), 'down', hosted)).toHaveProperty('refused');
  });

  it('on your own computer: the made-up source, and "down" only with every lock open', () => {
    expect(priceSource(env('fake'), null, false)).toEqual({ source: 'fake' });
    expect(priceSource(env('fake', LOCAL_SWITCHES), null, false)).toEqual({ source: 'fake' });
    expect(priceSource(env('fake', LOCAL_SWITCHES), 'down', false)).toEqual({ source: 'down' });
    // Each lock on its own keeps it from going down, and says so.
    expect(priceSource(env('fake'), 'down', false)).toHaveProperty('refused');
    expect(priceSource(env('fake', 'yes'), 'down', false)).toHaveProperty('refused');
    expect(priceSource(env(undefined, LOCAL_SWITCHES), 'down', false)).toHaveProperty('refused');
    expect(priceSource(env('fake', LOCAL_SWITCHES), 'up', false)).toHaveProperty('refused');
  });

  // The price fix (2026-11-13): "snapshot" has exactly the same locks as "down".
  it('"snapshot" only on your own computer, with every lock open', () => {
    expect(priceSource(env('fake', LOCAL_SWITCHES), 'snapshot', false)).toEqual({
      source: 'snapshot',
    });
    expect(priceSource(env('fake'), 'snapshot', false)).toHaveProperty('refused');
    expect(priceSource(env(undefined, LOCAL_SWITCHES), 'snapshot', false)).toHaveProperty(
      'refused',
    );
    expect(priceSource(env('fake', LOCAL_SWITCHES), 'snapshot', true)).toHaveProperty('refused');
    expect(priceSource(env(), 'snapshot', true)).toHaveProperty('refused');
  });

  it('a snapshot is a fixed step from the close: above for DIA and XIC, below for QQQ', () => {
    expect(fakeSnapshot('DIA', { date: '2027-03-08', close: '500.000000' })).toEqual({
      date: '2027-03-08',
      close: '502.000000',
    });
    expect(fakeSnapshot('QQQ', { date: '2027-03-08', close: '600.000000' })).toEqual({
      date: '2027-03-08',
      close: '597.000000',
    });
    expect(fakeSnapshot('XIC', { date: '2027-03-08', close: '50.000000' })).toEqual({
      date: '2027-03-08',
      close: '50.200000',
    });
  });
});

// Block 2, M1 (Dad, 2026-11-28 and 11-30): every database call of the catch-up does ONE day, so
// each stays far under the 8-second statement limit however much history there is; the function
// keeps calling until the work is done or its time is up, and times every call.
describe('the catch-up, one day per call (block 2, M1)', () => {
  it('is one day a call, and warns past 4 seconds', () => {
    expect(STEP_DAYS).toBe(1);
    expect(SLOW_CALL_MS).toBe(4000);
  });
  it('a gap of 4 days makes 4 calls, in order, and reports the slowest', async () => {
    let clock = 0;
    const days = ['2028-04-01', '2028-04-02', '2028-04-03', '2028-04-04'];
    const took = [300, 1200, 450, 800];
    const done: string[] = [];
    const r = await inSteps(
      async () => {
        const i = done.length;
        clock += took[i];
        done.push(days[i]);
        return { more: done.length < days.length, through: days[i] };
      },
      () => false,
      () => clock,
    );
    expect(done).toEqual(days);
    expect(r.calls).toBe(4);
    expect(r.last).toEqual({ more: false, through: '2028-04-04' });
    expect(r.slowestMs).toBe(1200);
  });
  it('stops when its time is up, with "more" still set, so the next run carries on', async () => {
    let n = 0;
    const r = await inSteps(
      async () => ({ more: true, n: ++n }),
      () => n >= 3,
      () => 0,
    );
    expect(r.calls).toBe(3);
    expect(r.last.more).toBe(true);
  });
  it('one call when there is nothing to catch up', async () => {
    const r = await inSteps(
      async () => ({ more: false }),
      () => false,
      () => 0,
    );
    expect(r.calls).toBe(1);
  });
});

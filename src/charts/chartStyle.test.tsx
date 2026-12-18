import { readFileSync } from 'node:fs';
import { render, screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import { contrast, INK, MOVE, OPTION } from '../lib/colours';
import {
  ChartHeadline,
  crosses,
  DARK,
  DARK_SERIES,
  dayTicks,
  gapPoints,
  LIGHT,
  needsOutline,
  niceTicks,
  placeLabel,
  seriesColour,
} from './chartStyle';

const days = (from: string, n: number) =>
  Array.from({ length: n }, (_, i) =>
    new Date(Date.parse(`${from}T00:00:00Z`) + i * 86_400_000).toISOString().slice(0, 10),
  );

describe('the style file stands alone', () => {
  it('imports only React and Recharts', () => {
    const file = readFileSync('src/charts/chartStyle.tsx', 'utf8');
    const from = [...file.matchAll(/from '([^']+)'/g)].map((m) => m[1]);
    expect(new Set(from)).toEqual(new Set(['react', 'recharts']));
  });
  it('matches the app’s own ink, up and down', () => {
    expect(LIGHT.ink).toBe(INK.ink.toLowerCase());
    expect(LIGHT.soft).toBe(INK.inkSoft.toLowerCase());
    expect(LIGHT.up).toBe(MOVE.up.toLowerCase());
    expect(LIGHT.down).toBe(MOVE.down.toLowerCase());
  });
});

describe('colours', () => {
  it('belong to the thing: the same key always gives the same colour', () => {
    expect(seriesColour('dow', OPTION.dow)).toBe(`var(--ch-s-dow, ${OPTION.dow})`);
  });
  it('every option has a dark colour that shows on the dark card', () => {
    for (const key of [...Object.keys(OPTION), 'total', 'money_in'])
      expect(contrast(DARK_SERIES[key], DARK.card), key).toBeGreaterThanOrEqual(3);
  });
  it('every option shows on the light card, by itself or with its outline', () => {
    for (const [key, colour] of Object.entries(OPTION))
      expect(
        contrast(needsOutline(key) ? LIGHT.outline : colour, LIGHT.card),
        key,
      ).toBeGreaterThanOrEqual(3);
    expect(needsOutline('savings')).toBe(true);
  });
  it('text and the paid line read well on light and dark', () => {
    for (const t of [LIGHT, DARK]) {
      for (const k of ['ink', 'soft', 'up', 'down'] as const)
        expect(contrast(t[k], t.card), k).toBeGreaterThanOrEqual(4.5);
      expect(contrast(t.guide, t.card)).toBeGreaterThanOrEqual(3);
      expect(contrast(t.tipInk, t.tip)).toBeGreaterThanOrEqual(4.5);
      expect(contrast(t.soft, t.pill)).toBeGreaterThanOrEqual(4.5);
    }
  });
  it('a fall is never red', () => {
    for (const hex of [LIGHT.down, DARK.down]) {
      const [r, , b] = [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16));
      expect(b).toBeGreaterThan(r);
    }
  });
});

describe('niceTicks', () => {
  it('known answers', () => {
    expect(niceTicks([412.3, 447.9])).toEqual([400, 420, 440, 460]);
    expect(niceTicks([0, 51000], 100)).toEqual([0, 20000, 40000, 60000]);
    expect(niceTicks([-1.2, 2.9])).toEqual([-2, 0, 2, 4]);
  });
  it('holds every value in 3 to 5 lines, in whole dollars when asked', () => {
    for (let i = 1; i < 400; i++) {
      const lo = (i * 37) % 900;
      const values = [lo, lo + ((i * 131) % 50000) + 1];
      for (const whole of [0, 100]) {
        const t = niceTicks(values, whole);
        expect(t[0]).toBeLessThanOrEqual(values[0]);
        expect(t[t.length - 1]).toBeGreaterThanOrEqual(values[1]);
        expect(t.length).toBeLessThanOrEqual(5);
        if (whole) for (const v of t) expect(Math.abs(v % 100)).toBe(0);
      }
    }
  });
  it('a flat line still gets a scale', () => {
    for (const v of [0, 5, 43822]) {
      const t = niceTicks([v, v]);
      expect(t.length).toBeGreaterThanOrEqual(2);
      expect(new Set(t).size).toBe(t.length);
    }
  });
});

describe('dayTicks', () => {
  it('a year: the first day of each quarter only', () => {
    expect(dayTicks(days('2026-01-15', 365), 8)).toEqual([
      '2026-04-01',
      '2026-07-01',
      '2026-10-01',
      '2027-01-01',
    ]);
  });
  it('shorter: as many as fit, in order, never on the edge', () => {
    const d = days('2026-09-01', 90);
    for (const room of [2, 3, 4, 9]) {
      const t = dayTicks(d, room);
      expect(t.length).toBe(Math.min(room, 6));
      expect(t).not.toContain(d[0]);
      expect(t).not.toContain(d[89]);
      expect([...t].sort()).toEqual(t);
    }
  });
  it('copes with one day, or none', () => {
    expect(dayTicks(['2026-09-01'], 4)).toEqual(['2026-09-01']);
    expect(dayTicks([], 4)).toEqual([]);
  });
});

describe('the "You paid" label', () => {
  const plot = { x: 0, y: 30, w: 320, h: 220 };
  const size = { w: 130, h: 15 };
  it('crosses() knows when a line passes through a box', () => {
    const b = { x: 10, y: 10, w: 10, h: 10 };
    expect(crosses([0, 0], [30, 30], b)).toBe(true);
    expect(crosses([0, 0], [30, 0], b)).toBe(false);
    expect(crosses([0, 30], [5, 5], b)).toBe(false);
    expect(crosses([12, 12], [13, 13], b)).toBe(true);
  });
  it('sits at the right end when there is room', () => {
    const line: [number, number][] = [
      [0, 200],
      [320, 190],
    ];
    const s = placeLabel(line, [], 100, size, plot, 54);
    expect(s).toMatchObject({ x: 190, above: false });
  });
  it('is never crossed by the line, whatever its shape', () => {
    for (let seed = 1; seed <= 300; seed++) {
      let r = seed;
      const rand = () => (r = (r * 48271) % 2147483647) / 2147483647;
      let y = 60 + rand() * 160;
      const line: [number, number][] = [];
      for (let x = 0; x <= 320; x += 5) {
        y = Math.min(245, Math.max(35, y + (rand() - 0.5) * 60));
        line.push([x, y]);
      }
      const s = placeLabel(line, [], 40 + rand() * 200, size, plot, 54);
      expect(
        line.some((p, i) => i > 0 && crosses(line[i - 1], p, s)),
        `seed ${seed}`,
      ).toBe(false);
      expect(s.x).toBeGreaterThanOrEqual(0);
      expect(s.x + s.w).toBeLessThanOrEqual(320);
      expect(s.y).toBeGreaterThanOrEqual(0);
    }
  });
});

describe('the headline', () => {
  it('shows the value, the signed change and an arrow that is not colour alone', () => {
    render(<ChartHeadline value="$430.10" change="−2.10%" way={-1} note="over the time shown" />);
    expect(screen.getByText('$430.10')).toHaveClass('ch-head__value');
    expect(screen.getByText(/−2\.10%/)).toHaveClass('ch-head__change--down');
    expect(screen.getByText('▼')).toBeInTheDocument();
  });
});

describe('worth vs. what was put in', () => {
  const x = (d: string) => Number(d);
  const y = (v: number) => v;
  it('money in is a straight jump on both lines, so it is never shaded as earned', () => {
    // $5 in, earns 10¢, $3 more in (and 5¢ earned that day), then $1 out.
    const { worth, putIn } = gapPoints(
      [
        { day: '1', worth: 500, putIn: 500, flow: 500 },
        { day: '2', worth: 510, putIn: 500, flow: 0 },
        { day: '3', worth: 815, putIn: 800, flow: 300 },
        { day: '4', worth: 715, putIn: 700, flow: -100 },
      ],
      x,
      y,
    );
    expect(worth).toEqual([
      [1, 500],
      [2, 510],
      [3, 515],
      [3, 815],
      [4, 815],
      [4, 715],
    ]);
    expect(putIn).toEqual([
      [1, 500],
      [2, 500],
      [3, 500],
      [3, 800],
      [4, 800],
      [4, 700],
    ]);
  });
});

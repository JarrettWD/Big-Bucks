import { readFileSync } from 'node:fs';
import { render, screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import { dayAxis } from '../kid/graphs/graphText';
import { BRAND, contrast, INK, MOVE, OPTION } from '../lib/colours';
import {
  ChartHeadline,
  crosses,
  DARK,
  DARK_SERIES,
  fitDays,
  gapPoints,
  gapSides,
  LIGHT,
  needsOutline,
  niceTicks,
  placeLabel,
  SERIES,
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

describe('every chart style is in that file', () => {
  it('the Graphs tab has no chart colours, line widths or patterns of its own', () => {
    for (const f of ['Graphs.tsx', 'graphData.ts', 'graphText.ts']) {
      const file = readFileSync(`src/kid/graphs/${f}`, 'utf8');
      expect(
        file.match(/#[0-9a-f]{6}\b|strokeWidth=|strokeDasharray="|fillOpacity/gi),
        f,
      ).toBeNull();
    }
    const css = readFileSync('src/kid/graphs/Graphs.css', 'utf8');
    expect(css).not.toMatch(/\.(ladder|flowkey|ch-)/);
  });
  it('its series colours are the app’s own', () => {
    for (const [key, colour] of Object.entries(OPTION))
      expect(SERIES[key].colour, key).toBe(colour.toLowerCase());
    expect(SERIES.total.colour).toBe(BRAND.purple.toLowerCase());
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
      expect(contrast(t.below, t.card)).toBeGreaterThanOrEqual(3);
      expect(contrast(t.tipInk, t.tip)).toBeGreaterThanOrEqual(4.5);
      expect(contrast(t.soft, t.pill)).toBeGreaterThanOrEqual(4.5);
    }
  });
  it('the "below what you put in" shade is a plain grey, not the purple of money earned', () => {
    for (const hex of [LIGHT.below, DARK.below]) {
      const rgb = [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16));
      expect(Math.max(...rgb) - Math.min(...rgb)).toBeLessThanOrEqual(12);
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

describe('the days under a chart', () => {
  // Any font: each letter is `px` wide.
  const font = (px: number) => (text: string) => text.length * px;
  const room = (width: number) => ({ width, left: 9, right: 14, gap: 12 });
  const words = (d: string[], px: number, width: number, year = 2027) =>
    fitDays(d, dayAxis(d, year).labels, font(px), room(width)).map((t) => t.text);

  it('a year: months, on the same months every time', () => {
    const d = days('2027-01-15', 365);
    expect(words(d, 7, 900)).toEqual(['Mar', 'May', 'Jul', 'Sep', 'Nov', 'Jan 2028']);
    expect(words(d, 8, 200)).toEqual(['Apr', 'Jul', 'Oct', 'Jan']);
  });
  it('half a year, on a phone, with large text and a wide font: months, never on each other', () => {
    const d = days('2026-09-13', 184);
    expect(words(d, 11, 320)).toEqual(['Nov 2026', 'Jan', 'Mar']);
    expect(words(d, 14, 260)).toEqual(['Nov', 'Jan', 'Mar']);
    expect(words(d, 7, 900)[0]).toBe('Oct 2026'); // with more room, every month
  });
  it('three months just after New Year: the days drop last year’s number when it’s tight', () => {
    const d = days('2026-10-09', 93);
    expect(words(d, 7, 900)[0]).toMatch(/^Oct \d+, 2026$/);
    expect(words(d, 9, 300)[0]).toMatch(/^Oct \d+$/);
  });
  it('a month or three: days, spread out and off the edges', () => {
    const d = days('2027-09-01', 90);
    const t = fitDays(d, dayAxis(d, 2027).labels, font(7), room(320));
    expect(t.length).toBeGreaterThanOrEqual(3);
    for (const x of t) expect(x.text).toMatch(/^[A-Z][a-z]{2} \d+$/);
    expect(t.map((x) => x.day)).not.toContain(d[0]);
    expect(t.map((x) => x.day)).not.toContain(d[89]);
  });
  it('several years: names the years, never the same words twice', () => {
    for (const width of [250, 320, 900]) {
      const t = words(days('2027-01-09', 3654), 8, width, 2037);
      expect(t.length).toBeGreaterThanOrEqual(3);
      expect(new Set(t).size).toBe(t.length);
      expect(t.join(' ')).toMatch(/20\d\d/);
    }
  });
  it('never overlaps, repeats itself or leaves the chart, whatever the font, size and range', () => {
    for (const n of [1, 2, 5, 22, 31, 64, 92, 125, 184, 366, 800, 3654])
      for (const px of [5, 7, 9, 11, 14, 20])
        for (const width of [60, 200, 260, 320, 500, 1000]) {
          const d = days('2026-11-20', n);
          const t = fitDays(d, dayAxis(d, 2027).labels, font(px), room(width));
          let end = -Infinity;
          for (const { day, text } of t) {
            const half = font(px)(text) / 2;
            const at = (n > 1 ? d.indexOf(day) / (n - 1) : 0.5) * width;
            const x = Math.max(half - 9, Math.min(width + 14 - half, at)); // nudged off an edge
            expect(x - half, `${n} days, ${px} px, ${width} wide`).toBeGreaterThanOrEqual(
              Math.max(end + 12, -9),
            );
            expect(x + half).toBeLessThanOrEqual(width + 14);
            end = x + half;
          }
          expect(new Set(t.map((l) => l.text)).size).toBe(t.length);
        }
  });
  it('her first two days are labelled, at the edges, and no days is fine', () => {
    expect(words(['2027-01-09'], 11, 260)).toEqual(['Jan 9']);
    expect(words(['2027-01-09', '2027-01-10'], 11, 260)).toEqual(['Jan 9', 'Jan 10']);
    expect(fitDays([], [String], font(7), room(300))).toEqual([]);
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
  it('too wide to sit beside the top value’s label: it goes above that label', () => {
    const wall: [number, number][] = [
      [0, 30],
      [320, 250],
    ];
    const s = placeLabel(wall, [], 140, { w: 300, h: 15 }, plot, 54);
    expect(s.above).toBe(true);
    expect(s.y + s.h).toBeLessThanOrEqual(plot.y - 5 - 15);
    // Wider than the plot itself: it starts at the chart's left edge, never off it.
    expect(placeLabel(wall, [], 140, { w: 328, h: 15 }, plot, 54).x).toBe(2);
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

  const day = (d: string, worth: number, putIn: number, flow = 0) => ({
    day: d,
    worth,
    putIn,
    flow,
  });
  const area = (p: [number, number][]) =>
    Math.abs(
      p.reduce((sum, [ax, ay], i) => {
        const [bx, by] = p[(i + 1) % p.length];
        return sum + ax * by - bx * ay;
      }, 0) / 2,
    );
  it('always ahead: all of the gap is earned, none is below', () => {
    const { above, below } = gapSides([day('0', 100, 100, 100), day('10', 120, 100)], x, y);
    expect(area(above)).toBe(100); // half of 10 × 20
    expect(below).toEqual([]);
  });
  it('a down month: the part below what went in is its own shape, from where the lines cross', () => {
    // 10 up, then 10 down (crossing halfway), then back to even.
    const { above, below } = gapSides(
      [day('0', 110, 100), day('10', 90, 100), day('20', 100, 100)],
      x,
      y,
    );
    expect(area(above)).toBe(25); // 0 to 5
    expect(area(below)).toBe(75); // 5 to 20
    expect(Math.min(...below.map(([, v]) => v))).toBe(90);
    expect(Math.max(...below.map(([, v]) => v))).toBe(100);
    expect(Math.min(...above.map(([, v]) => v))).toBe(100); // the earned fill never goes below
    expect(below.filter(([px]) => px === 5).length).toBeGreaterThan(0);
  });
  it('money in while she’s behind never fills either shape', () => {
    // 20 behind the whole time; 300 goes in on day 10. Only the 20 is shaded.
    const { above, below } = gapSides(
      [day('0', 480, 500), day('10', 780, 800, 300), day('20', 780, 800)],
      x,
      y,
    );
    expect(above).toEqual([]);
    expect(area(below)).toBe(400);
  });
});

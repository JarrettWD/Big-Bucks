// Every chart's look, in ONE self-contained file: colours (light, and dark ready), fonts, lines,
// gridlines, fill, tooltip, pills, donut and labels. It needs only React and Recharts, so it can be
// copied into another project as it is. It decides how charts look, never what they say: every
// figure and word is passed in. (Dad, 2026-12-18; docs/PROGRESS.md.)
//
// To use it: wrap a Recharts chart in <ChartFigure>, use <ChartGrid>, <DayAxis> and <ValueAxis>,
// give <DayAxis> the ways to write a day, spread LINE on each <Line>, and colour a series with
// seriesColour(key, its colour). SERIES has Big Bucks' own colours and line patterns.
//
// Dark mode: nothing switches it on yet. Setting data-theme="dark" on <html> gives every chart the
// DARK colours below; each series keeps its own hue.

/* eslint-disable react-refresh/only-export-components -- one file on purpose: see above. */
import {
  createContext,
  useContext,
  useEffect,
  useId,
  useRef,
  useState,
  type CSSProperties,
  type ReactElement,
  type ReactNode,
} from 'react';
import {
  CartesianGrid,
  Cell,
  Pie,
  PieChart,
  ResponsiveContainer,
  XAxis,
  YAxis,
  ZIndexLayer,
  useChartWidth,
  usePlotArea,
  useXAxisScale,
  useYAxisScale,
} from 'recharts';

// ---------------------------------------------------------------- colours

/** The chart's own colours: text, lines that aren't data, and the pills. */
export const LIGHT = {
  card: '#ffffff',
  ink: '#1f1640',
  soft: '#5a5277',
  grid: '#ece9f5',
  guide: '#7a7395', // the crosshair and the "You paid" line: never a series colour
  below: '#73737a', // the hatched gap below what was put in: a plain grey, never "earned"
  outline: '#5a5277', // round savings gold, which is too light on its own
  up: '#15693d',
  down: '#6a4c9c', // calm, never red
  pill: '#f1eefb',
  pillOn: '#ffffff',
  tip: '#1f1640',
  tipInk: '#ffffff',
} as const;
export const DARK: Record<keyof typeof LIGHT, string> = {
  card: '#1b1533',
  ink: '#f3f0ff',
  soft: '#b5adcf',
  grid: '#322a52',
  guide: '#9a92b8',
  below: '#a6a6ae',
  outline: '#b5adcf',
  up: '#4fc98a',
  down: '#bda6ee',
  pill: '#2a2247',
  pillOn: '#4a3f73',
  tip: '#f3f0ff',
  tipInk: '#1f1640',
};
/** Each series' colour on light, and its line pattern, so lines differ by more than colour. A
 * project whose colours live somewhere else (Big Bucks' funds table) passes those in instead. */
export const SERIES: Record<string, { colour: string; dash: string }> = {
  savings: { colour: '#e0a400', dash: '' },
  gic: { colour: '#a82250', dash: '9 5' },
  dow: { colour: '#146de4', dash: '' },
  nasdaq100: { colour: '#f06008', dash: '' },
  tsx: { colour: '#074945', dash: '12 5' },
  total: { colour: '#5b3fd1', dash: '' }, // total worth, and what the money earned
  put_in: { colour: LIGHT.guide, dash: '' },
};
/** Each series on a dark background: the same hue, lighter. On light it keeps the colour it's given. */
export const DARK_SERIES: Record<string, string> = {
  savings: '#d9a520',
  gic: '#d9588a',
  dow: '#5b9bff',
  nasdaq100: '#e0702a',
  tsx: '#1fa08f',
  total: '#9887ef',
  money_in: '#b5adcf',
  put_in: '#9a92b8',
};
/** For a project whose things have no colours of their own yet. Give each thing one, for good. */
export const SPARE_SERIES = ['#257de0', '#f47230', '#00b894', '#f2a600', '#6a4ce2'];
export const SPARE_SERIES_DARK = ['#338ced', '#e76624', '#00a888', '#d28e05', '#9887ef'];

/** A thing's colour, fixed by what it is: never by its place, the range or what else is shown. */
export const seriesColour = (key: string, colour: string = SERIES[key]?.colour) =>
  `var(--ch-s-${key}, ${colour})`;
/** A thing's line pattern ('' is solid). */
export const seriesDash = (key: string) => SERIES[key]?.dash ?? '';
/** One of the chart's own colours. */
export const chartColour = (name: keyof typeof LIGHT) => `var(--ch-${name})`;
/** Too light to stand on white alone, so it always wears a thin outline. */
export const needsOutline = (key: string) => key === 'savings';

// ---------------------------------------------------------------- sizes

export const CHART_HEIGHT = 280;
export const CHART_MARGIN = { top: 30, right: 14, bottom: 0, left: 9 }; // room for a mark on the first day
const LABEL = 0.75; // rem: the labels on a chart
const LABEL_HEIGHT = 1.25; // a label's height, in its own text size
const KEEP_LEFT = 3.4; // rem: the left side, where the values are written
/** Every data line. */
export const LINE = {
  strokeWidth: 2,
  strokeLinecap: 'round',
  strokeLinejoin: 'round',
  isAnimationActive: false,
} as const;
/** The wider line drawn under one that needsOutline(). */
export const OUTLINE_LINE = {
  ...LINE,
  stroke: chartColour('outline'),
  strokeWidth: 4,
  dot: false,
  activeDot: false,
  legendType: 'none',
  tooltipType: 'none',
} as const;
/** For <ReferenceLine>: the zero line. */
export const ZERO_LINE = { y: 0, stroke: chartColour('guide') };
export const ACTIVE_DOT = { r: 4.5, stroke: chartColour('card'), strokeWidth: 2 };
/** For <Tooltip>: a thin crosshair, and the box at the top, off the line. */
export const TIP = { cursor: { stroke: chartColour('guide'), strokeWidth: 1 }, position: { y: 0 } };

// ---------------------------------------------------------------- styles

const vars = (o: Record<string, string>, pre: string) =>
  Object.entries(o)
    .map(([k, v]) => `--ch-${pre}${k}:${v};`)
    .join('');
const CSS = `
:root{--ch-font:var(--bb-font-body,system-ui,-apple-system,'Segoe UI',Roboto,sans-serif);
--ch-font-big:var(--bb-font-heading,var(--ch-font));${vars(LIGHT, '')}}
:root[data-theme='dark']{${vars(DARK, '')}${vars(DARK_SERIES, 's-')}}
.ch-figure{position:relative;margin:0;min-width:0;font-family:var(--ch-font);font-variant-numeric:tabular-nums;}
.ch-figure .recharts-surface:focus,.ch-figure .recharts-surface :focus{outline:none;}
.ch-figure .recharts-surface:focus-visible,.ch-figure .recharts-wrapper:focus-visible{outline:3px solid #ffd166;outline-offset:2px;}
.ch-rem{position:absolute;width:1rem;height:0;visibility:hidden;}
.ch-sample{position:absolute;visibility:hidden;white-space:nowrap;pointer-events:none;}
.ch-label{font-size:${LABEL}rem;fill:var(--ch-soft);paint-order:stroke;stroke:var(--ch-card);stroke-width:4px;stroke-linejoin:round;}
.ch-label--paid{font-weight:600;}
.ch-head p{margin:0;}
.ch-head__value{font-family:var(--ch-font-big);font-weight:600;font-size:2.2rem;line-height:1.15;color:var(--ch-ink);font-variant-numeric:tabular-nums;overflow-wrap:anywhere;}
.ch-head__change{font-weight:700;color:var(--ch-soft);}
.ch-head__change--up{color:var(--ch-up);}
.ch-head__change--down{color:var(--ch-down);}
.ch-head__note{color:var(--ch-soft);font-weight:500;font-size:0.9rem;}
.ch-figures__box{container-type:inline-size;min-width:0;}
.ch-figures{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(8.5rem,100%),1fr));gap:0.5rem 1.25rem;margin:0;}
.ch-figures dd.ch-figures__note{font-family:var(--ch-font);font-weight:600;font-size:0.9rem;line-height:1.35;overflow-wrap:normal;}
@container (max-width:28rem){.ch-figures>div:has(.ch-figures__note){grid-column:1/-1;}}
.ch-figures dt{color:var(--ch-soft);font-weight:600;font-size:0.9rem;}
.ch-figures dd{margin:0;font-family:var(--ch-font-big);font-weight:600;font-size:1.7rem;line-height:1.2;color:var(--ch-ink);font-variant-numeric:tabular-nums;overflow-wrap:anywhere;}
.ch-figures dd.ch-figures--up{color:var(--ch-up);}
.ch-figures dd.ch-figures--down{color:var(--ch-down);}
.ch-pills{align-self:flex-start;display:flex;flex-wrap:wrap;gap:0.15rem;max-width:100%;padding:0.2rem;border-radius:26px;background:var(--ch-pill);}
.ch-pill{min-height:44px;min-width:44px;padding:0.2rem 0.8rem;border:0;border-radius:22px;background:transparent;color:var(--ch-soft);font-weight:600;font-size:0.9rem;}
.ch-pill[aria-pressed='true']{background:var(--ch-pillOn);color:var(--ch-ink);box-shadow:0 1px 4px rgb(31 22 64 / 24%);}
.ch-tip{${vars(DARK_SERIES, 's-')}--ch-outline:${DARK.outline};max-width:16rem;padding:0.5rem 0.75rem;border-radius:12px;background:var(--ch-tip);color:var(--ch-tipInk);font-size:0.85rem;line-height:1.4;box-shadow:0 6px 20px rgb(31 22 64 / 30%);font-variant-numeric:tabular-nums;}
:root[data-theme='dark'] .ch-tip{${Object.keys(DARK_SERIES)
  .map((k) => `--ch-s-${k}:initial;`)
  .join('')}--ch-outline:${LIGHT.outline};}
.ch-tip p{margin:0;}
.ch-tip__big{font-size:1.05rem;font-weight:700;}
.ch-tip__title{font-weight:700;}
.ch-tip__line{display:flex;flex-wrap:wrap;align-items:center;gap:0 0.35rem;}
.ch-key{display:flex;flex-wrap:wrap;gap:0.4rem 1.25rem;margin:0;padding:0;list-style:none;color:var(--ch-ink);font-variant-numeric:tabular-nums;}
.ch-key__item{display:flex;align-items:center;gap:0.4rem;}
.ch-key__text{min-width:0;}
.ch-key__name{font-weight:600;}
.ch-swatch{flex:none;}
.flowkey{display:flex;flex-wrap:wrap;align-items:center;gap:0.35rem;margin:0;color:var(--ch-soft);line-height:1.45;}
.flowkey>span:not(.flowkey__why){margin-right:0.6rem;color:var(--ch-ink);}
.flowkey__why{flex-basis:100%;}
.ladder{display:flex;flex-direction:column;gap:1rem;margin:0;padding:0;list-style:none;}
.ladder__row{display:flex;flex-direction:column;gap:0.3rem;}
.ladder__label,.ladder__ready{margin:0;color:var(--ch-ink);line-height:1.4;}
.ladder__label{font-weight:700;}
.ladder__track{height:1.25rem;border-radius:8px;background:var(--bb-purple-tint,var(--ch-pill));overflow:hidden;}
.ladder__bar{height:100%;border-radius:8px;background:${seriesColour('gic')};}
.ladder__bar--ready{background:#ffd166;box-shadow:inset 0 0 0 1.5px var(--ch-outline);}
.ladder__axis{display:flex;justify-content:space-between;color:var(--ch-soft);font-size:0.9rem;}
.ch-donut{display:grid;grid-template-columns:minmax(0,1fr);gap:1rem;align-items:center;}
@media (min-width:560px){.ch-donut{grid-template-columns:minmax(0,1fr) minmax(0,1fr);}}
.ch-donut__mid{position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;pointer-events:none;text-align:center;color:var(--ch-soft);}
.ch-donut__mid strong{font-family:var(--ch-font-big);font-weight:600;color:var(--ch-ink);}
.ch-legend{container-type:inline-size;display:grid;gap:0.7rem;margin:0;padding:0;list-style:none;color:var(--ch-ink);font-variant-numeric:tabular-nums;}
.ch-legend__row{display:grid;grid-template-columns:0.75rem minmax(0,1fr) auto 2.6rem;grid-template-areas:'dot name money pct' '. bar bar bar';gap:0.2rem 0.6rem;align-items:center;}
.ch-legend__dot{grid-area:dot;width:0.75rem;height:0.75rem;border-radius:4px;}
.ch-legend__name{grid-area:name;}
.ch-legend__money{grid-area:money;font-weight:700;}
.ch-legend__pct{grid-area:pct;text-align:right;color:var(--ch-soft);}
.ch-legend__bar{grid-area:bar;height:5px;border-radius:5px;background:var(--ch-pill);}
.ch-legend__bar i{display:block;height:100%;border-radius:5px;}
.ch-legend__dot--outline,.ch-legend__bar i.ch-legend__dot--outline{box-shadow:inset 0 0 0 1px var(--ch-outline);}
@container (max-width:21rem){.ch-legend__row{grid-template-columns:0.75rem minmax(0,1fr) auto;grid-template-areas:'dot name name' '. money pct' '. bar bar';}}
`;
/** The styles above, put in the page's head once by React however many charts there are. */
export function ChartStyles() {
  return (
    <style href="chart-style" precedence="default">
      {CSS}
    </style>
  );
}

// ---------------------------------------------------------------- text size

/** How wide a chart label is, in pixels, in the font it's really drawn in. */
export type Measure = (text: string, bold?: boolean) => number;

let ruler: CanvasRenderingContext2D | null | undefined;
/** Measures as `like` is drawn: its font, its size, and any extra space between its letters. */
function measureLike(like: Element): Measure {
  const { fontFamily, fontSize, letterSpacing, wordSpacing } = getComputedStyle(like);
  const px = parseFloat(fontSize) || 12;
  const perLetter = parseFloat(letterSpacing) || 0;
  const perSpace = parseFloat(wordSpacing) || 0;
  return (text, bold = false) => {
    if (ruler === undefined) ruler = document.createElement('canvas').getContext('2d');
    if (ruler) ruler.font = `${bold ? 600 : 400} ${px}px ${fontFamily}`;
    const plain = ruler ? ruler.measureText(text).width : text.length * px * 0.6;
    return plain + perLetter * text.length + perSpace * (text.split(' ').length - 1);
  };
}

// One rem in pixels and the label ruler, kept up to date, so a chart re-lays its labels when the
// text size, the font or the letter spacing changes.
interface Type {
  rem: number;
  measure: Measure;
}
const TypeSize = createContext<Type>({ rem: 16, measure: (text) => text.length * 8 });

export interface Space extends Type {
  width: number;
}

/** The chart area: its sentence for screen readers, and the text size its labels need. */
export function ChartFigure({
  label,
  height = CHART_HEIGHT,
  className = '',
  children,
}: {
  label: string;
  height?: number;
  className?: string;
  /** The chart, or a function that makes it from the space it has. */
  children: ReactElement | ((space: Space) => ReactElement);
}) {
  const box = useRef<HTMLElement>(null);
  const [width, setWidth] = useState(0);
  const oneRem = useRef<HTMLSpanElement>(null);
  const sample = useRef<HTMLSpanElement>(null);
  const [type, setType] = useState<Type>(() => ({
    rem: parseFloat(getComputedStyle(document.documentElement).fontSize) || 16,
    measure: measureLike(document.body),
  }));
  useEffect(() => {
    if (!oneRem.current || !sample.current || typeof ResizeObserver === 'undefined') return;
    const o = new ResizeObserver((all) => {
      const figure = all.find((e) => e.target === box.current);
      if (figure) setWidth(figure.contentRect.width);
      // The sample's width changes with the text size, a font that loads late, or letter spacing.
      if (all.some((e) => e.target !== box.current))
        setType({
          rem: oneRem.current?.getBoundingClientRect().width || 16,
          measure: measureLike(sample.current!),
        });
    });
    o.observe(oneRem.current);
    o.observe(sample.current);
    if (box.current) o.observe(box.current);
    return () => o.disconnect();
  }, []);
  return (
    <figure ref={box} className={`ch-figure ${className}`} aria-label={label}>
      <ChartStyles />
      <span ref={oneRem} className="ch-rem" aria-hidden="true" />
      <span ref={sample} className="ch-label ch-sample" aria-hidden="true">
        Wednesday 0123456789
      </span>
      <TypeSize.Provider value={type}>
        <ResponsiveContainer width="100%" height={height}>
          {typeof children === 'function' ? children({ ...type, width }) : children}
        </ResponsiveContainer>
      </TypeSize.Provider>
    </figure>
  );
}

// ---------------------------------------------------------------- grid and axes

/**
 * Three or four clean steps (1, 2, 2.5 or 5 × a power of ten) that hold every value. With `whole`,
 * every step is a multiple of it (100 cents, so a dollar axis never needs cents).
 */
export function niceTicks(values: number[], whole = 0): number[] {
  const lo = Math.min(...values);
  const hi = Math.max(...values);
  const raw = Math.max((hi - lo) / 3, whole, Math.abs(hi) * 1e-6, 1e-9);
  const mag = 10 ** Math.floor(Math.log10(raw) + 1e-9);
  const step =
    [1, 2, 2.5, 5, 10]
      .map((m) => m * mag)
      .find((x) => x >= raw * (1 - 1e-9) && (whole === 0 || x % whole === 0)) ?? 10 * mag;
  const out: number[] = [];
  const first = Math.floor(lo / step + 1e-9);
  const last = Math.max(Math.ceil(hi / step - 1e-9), first + 1);
  for (let i = first; i <= last; i++) out.push(Number((i * step).toPrecision(12)));
  return out;
}

/** One way to write a day under a chart: "Oct 14, 2026", "Oct 14", "Oct 2026"… */
export type DayLabel = (day: string) => string;

const MOST_DAYS = 6;
const ENOUGH_DAYS = 3;
/** Months between labels: steps that land on the same months every year. */
const MONTH_STEPS = [1, 2, 3, 6, 12, 24, 36, 60, 120];
const monthOf = (day: string) => Number(day.slice(0, 4)) * 12 + Number(day.slice(5, 7)) - 1;

/** The middle of a label `half` wide each way, moved only if it would stick out past an edge. */
const inside = (mid: number, half: number, from: number, to: number) =>
  Math.max(from + half, Math.min(to - half, mid));

/** Places a label could go: where its words change. "Oct 14" changes every day; "Oct 2026" on the
 *  first day of each month; "2026" on the first day of each year. Most places first. */
function* dayChoices(days: string[], label: DayLabel): Generator<number[]> {
  const all = days.map((_, i) => i);
  const starts = all.filter((i) => i > 0 && label(days[i]) !== label(days[i - 1]));
  if (starts.length < days.length - 1 && starts.length > 0) {
    for (const step of MONTH_STEPS) yield starts.filter((i) => monthOf(days[i]) % step === 0);
    yield [starts[Math.floor(starts.length / 2)]];
    return;
  }
  for (let n = Math.min(MOST_DAYS, days.length); n >= 1; n--)
    yield [
      ...new Set(
        Array.from({ length: n }, (_, i) => Math.round(((i + 0.5) * (days.length - 1)) / n)),
      ),
    ];
}

/**
 * The days to label and how to write them, so that no label touches another or leaves the chart,
 * whatever the font, the text size or the words. Each label is measured where it would be drawn.
 * Takes the first way of writing them (the fullest first) that fits 3 labels or more; failing
 * that, the way that fits the most. If none fits where its day is (two days, one at each end), a
 * label is nudged in from the edge. No room for even one: no labels, never a pile of them.
 */
export function fitDays(
  days: string[],
  labels: DayLabel[],
  measure: Measure,
  /** The plot's width, the room beyond each end of it, and the least gap between two labels. */
  room: { width: number; left: number; right: number; gap: number },
): { day: string; text: string }[] {
  // Days are evenly spaced; a day on its own is drawn in the middle.
  const x = (i: number) => (days.length > 1 ? i / (days.length - 1) : 0.5) * room.width;
  const fits = (at: { i: number; text: string }[], nudge: boolean) => {
    let end = -Infinity;
    // Two days with the same words ("Jan", and "Jan" of the next year) would say nothing.
    if (new Set(at.map((t) => t.text)).size < at.length) return false;
    return at.every(({ i, text }) => {
      const half = measure(text) / 2;
      const mid = nudge ? inside(x(i), half, -room.left, room.width + room.right) : x(i);
      const clear =
        mid - half >= end + room.gap &&
        mid - half >= -room.left &&
        mid + half <= room.width + room.right;
      end = mid + half;
      return clear;
    });
  };
  let best: { i: number; text: string }[] = [];
  for (const nudge of [false, true]) {
    if (best.length > 0) break;
    for (const label of labels) {
      for (const choice of dayChoices(days, label)) {
        const at = choice.map((i) => ({ i, text: label(days[i]) }));
        if (at.length > MOST_DAYS || at.length <= best.length || !fits(at, nudge)) continue;
        best = at;
        break; // the choices go from most to fewest
      }
      if (best.length >= Math.min(ENOUGH_DAYS, days.length)) break;
    }
  }
  return best.map(({ i, text }) => ({ day: days[i], text }));
}

export function ChartGrid() {
  return <CartesianGrid vertical={false} stroke={chartColour('grid')} />;
}

/** The days along the bottom: no axis line, and only as many labels as fit. `labels` is the ways a
 *  day can be written, fullest first. */
export function DayAxis({ days, labels }: { days: string[]; labels: DayLabel[] }) {
  const { rem, measure } = useContext(TypeSize);
  const chart = useChartWidth() ?? 320;
  const plot = usePlotArea();
  const left = plot?.x ?? CHART_MARGIN.left;
  const width = plot?.width ?? chart - CHART_MARGIN.left - CHART_MARGIN.right;
  const right = Math.max(chart - left - width, 0);
  const shown = fitDays(days, labels, measure, { width, left, right, gap: 0.75 * rem });
  const text = new Map(shown.map((t) => [t.day, t.text]));
  return (
    <XAxis
      dataKey="day"
      ticks={shown.map((t) => t.day)}
      interval={0}
      tick={({
        x,
        y,
        payload,
      }: {
        x: number | string;
        y: number | string;
        payload: { value: string };
      }) => {
        const words = text.get(payload.value) ?? '';
        return (
          <text
            className="ch-label"
            x={inside(Number(x), measure(words) / 2, 0, chart)}
            y={Number(y)}
            dy="0.71em"
            textAnchor="middle"
          >
            {words}
          </text>
        );
      }}
      tickLine={false}
      axisLine={false}
      height={1.9 * rem}
    />
  );
}

/** The values, written inside the chart on each gridline, so the line gets the full width. */
export function ValueAxis({ ticks, format }: { ticks: number[]; format: (v: number) => string }) {
  return (
    <YAxis
      ticks={ticks}
      domain={[ticks[0], ticks[ticks.length - 1]]}
      interval={0}
      width={1}
      tickLine={false}
      axisLine={false}
      tick={({ y, payload }: { y: number | string; payload: { value: number } }) => (
        <text className="ch-label" x={3} y={Number(y) - 5}>
          {format(payload.value)}
        </text>
      )}
    />
  );
}

// ---------------------------------------------------------------- fill, dots and marks

/** The tint under a line, fading to nothing. Give it an id and fill an <Area> with url(#id). */
export function FillFade({ id, colour }: { id: string; colour: string }) {
  return (
    <defs>
      <linearGradient id={id} x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" style={{ stopColor: colour }} stopOpacity={0.16} />
        <stop offset="1" style={{ stopColor: colour }} stopOpacity={0} />
      </linearGradient>
    </defs>
  );
}
/** For the <Area> under a line, filled with that fade. */
export const fadeArea = (id: string) =>
  ({
    type: 'linear',
    stroke: 'none',
    fill: `url(#${id})`,
    fillOpacity: 1,
    activeDot: false,
    isAnimationActive: false,
  }) as const;
/** An id safe to use in url(#…). */
export const useFillId = () => `ch${useId().replace(/[^a-zA-Z0-9]/g, '')}`;

/** The dot on the latest value, ringed in the card's colour. */
export function LatestDot({ cx, cy, colour }: { cx: number; cy: number; colour: string }) {
  return (
    <circle
      className="ch-latest"
      cx={cx}
      cy={cy}
      r={4.5}
      fill={colour}
      stroke={chartColour('card')}
      strokeWidth={2}
    />
  );
}
/** Money in (filled) or out (hollow). */
export function FlowMark({
  cx,
  cy,
  into,
  colour,
}: {
  cx: number;
  cy: number;
  into: boolean;
  colour: string;
}) {
  return (
    <circle
      className="ch-mark"
      cx={cx}
      cy={cy}
      r={into ? 5 : 4}
      fill={into ? colour : chartColour('card')}
      stroke={into ? chartColour('card') : colour}
      strokeWidth={2}
    />
  );
}
export type MarkKind = 'buy' | 'sell' | 'big';
/** Her buys ▲ and sells ▼ on the line, and a big market day ◇ just above it. */
export function TradeMark({ cx, cy, kind }: { cx: number; cy: number; kind: MarkKind }) {
  if (kind === 'big')
    return (
      <path
        className="ch-mark"
        d={`M${cx} ${cy - 18} l5 5 l-5 5 l-5 -5 z`}
        fill={chartColour('card')}
        stroke={chartColour('ink')}
        strokeWidth={1.75}
      />
    );
  return (
    <path
      className="ch-mark"
      d={kind === 'buy' ? `M${cx} ${cy - 7} l6.5 11 h-13 z` : `M${cx} ${cy + 7} l6.5 -11 h-13 z`}
      fill={chartColour(kind === 'buy' ? 'up' : 'down')}
      stroke={chartColour('card')}
      strokeWidth={2}
      strokeLinejoin="round"
    />
  );
}

// ---------------------------------------------------------------- what it's worth vs. what went in

type Point = [number, number];

export interface GapDay {
  day: string;
  /** What it's worth at the end of the day. */
  worth: number;
  /** Money in, minus money out, up to and including the day. */
  putIn: number;
  /** Money in (+) or out (−) that day. */
  flow: number;
}

/**
 * Both lines as points. Money in or out is a straight jump, on both lines, on its own day, so the
 * gap between them is always exactly worth − put in and new money is never shaded as earned.
 */
export function gapPoints(
  days: GapDay[],
  x: (day: string) => number,
  y: (v: number) => number,
): { worth: Point[]; putIn: Point[] } {
  const worth: Point[] = [];
  const putIn: Point[] = [];
  days.forEach((d, i) => {
    const at = x(d.day);
    if (i > 0) {
      if (d.flow !== 0) worth.push([at, y(d.worth - d.flow)]);
      if (d.putIn !== days[i - 1].putIn) putIn.push([at, y(days[i - 1].putIn)]);
    }
    worth.push([at, y(d.worth)]);
    putIn.push([at, y(d.putIn)]);
  });
  return { worth, putIn };
}

/**
 * The gap as two shapes: above what was put in (earned) and below it. Where the lines cross partway
 * between two days, both shapes start and stop exactly there. A shape with nothing in it is [].
 */
export function gapSides(
  days: GapDay[],
  x: (day: string) => number,
  y: (v: number) => number,
): { above: Point[]; below: Point[] } {
  const at: { x: number; worth: number; putIn: number }[] = [];
  days.forEach((d, i) => {
    const here = x(d.day);
    const last = days[i - 1];
    if (last) {
      const before = d.worth - d.flow; // the end of this day, but for money moved on it
      const from = last.worth - last.putIn;
      const to = before - last.putIn;
      if (from * to < 0) {
        const cross = x(last.day) + ((here - x(last.day)) * from) / (from - to);
        at.push({ x: cross, worth: last.putIn, putIn: last.putIn });
      }
      at.push({ x: here, worth: before, putIn: last.putIn });
    }
    at.push({ x: here, worth: d.worth, putIn: d.putIn });
  });
  const ground = at.map((p): Point => [p.x, y(p.putIn)]).reverse();
  const side = (pick: (a: number, b: number) => number): Point[] =>
    at.every((p) => pick(p.worth, p.putIn) === p.putIn)
      ? []
      : [...at.map((p): Point => [p.x, y(pick(p.worth, p.putIn))]), ...ground];
  return { above: side(Math.max), below: side(Math.min) };
}

const path = (p: Point[]) => `M${p.map(([px, py]) => `${px},${py}`).join('L')}`;
const STROKE = {
  fill: 'none',
  strokeWidth: LINE.strokeWidth,
  strokeLinecap: LINE.strokeLinecap,
  strokeLinejoin: LINE.strokeLinejoin,
} as const;
const GAP_FILL = 0.2;

/** Grey diagonal stripes, for url(#id): never mistaken for the tint of money earned. */
function Hatch({ id }: { id: string }) {
  return (
    <defs>
      <pattern
        id={id}
        width="6"
        height="6"
        patternUnits="userSpaceOnUse"
        patternTransform="rotate(45)"
      >
        <rect width="6" height="6" fill={chartColour('below')} fillOpacity={0.14} />
        <line x1="1" x2="1" y1="0" y2="6" stroke={chartColour('below')} strokeWidth={1.25} />
      </pattern>
    </defs>
  );
}

/** The worth line, a quiet grey step line for the money put in, and the gap between them shaded:
 *  tinted where it's money earned, grey stripes where it's below what was put in. */
export function WorthGap({
  days,
  colour,
  ground,
}: {
  days: GapDay[];
  colour: string;
  ground: string;
}) {
  const hatch = useFillId();
  const xs = useXAxisScale();
  const ys = useYAxisScale();
  if (!xs || !ys || days.length === 0) return null;
  const x = (d: string) => Number(xs(d));
  const y = (v: number) => Number(ys(v));
  const { worth, putIn } = gapPoints(days, x, y);
  const { above, below } = gapSides(days, x, y);
  return (
    <ZIndexLayer zIndex={200}>
      {above.length > 0 && (
        <path className="ch-gap" d={`${path(above)}Z`} fill={colour} fillOpacity={GAP_FILL} />
      )}
      {below.length > 0 && (
        <>
          <Hatch id={hatch} />
          <path className="ch-gap-below" d={`${path(below)}Z`} fill={`url(#${hatch})`} />
        </>
      )}
      <path className="ch-gap__in" d={path(putIn)} stroke={ground} {...STROKE} />
      <path className="ch-gap__worth" d={path(worth)} stroke={colour} {...STROKE} />
    </ZIndexLayer>
  );
}

/** What the money earned: one line around a zero line, with the same tint between them, above or
 *  below. */
export function EarnedLine({
  days,
  colour,
}: {
  days: { day: string; earned: number }[];
  colour: string;
}) {
  const plot = usePlotArea();
  const xs = useXAxisScale();
  const ys = useYAxisScale();
  if (!plot || !xs || !ys || days.length === 0) return null;
  const zero = Number(ys(0));
  const line = days.map((d): Point => [Number(xs(d.day)), Number(ys(d.earned))]);
  const ends: Point[] = [
    [line[line.length - 1][0], zero],
    [line[0][0], zero],
  ];
  return (
    <ZIndexLayer zIndex={200}>
      <path
        className="ch-earned"
        d={`${path([...line, ...ends])}Z`}
        fill={colour}
        fillOpacity={GAP_FILL}
      />
      <line
        className="ch-zero"
        x1={plot.x}
        x2={plot.x + plot.width}
        y1={zero}
        y2={zero}
        stroke={chartColour('guide')}
        strokeWidth={1.5}
      />
      <path className="ch-earned__line" d={path(line)} {...STROKE} style={{ stroke: colour }} />
    </ZIndexLayer>
  );
}

/** A shaded gap's own sample, for the key: the tint of money earned, or with no colour, the grey
 *  stripes of "below". */
export function GapSwatch({ colour }: { colour?: string }) {
  const hatch = useFillId();
  return (
    <svg className="ch-swatch" width="28" height="14" viewBox="0 0 28 14" aria-hidden="true">
      {!colour && <Hatch id={hatch} />}
      <rect
        x="2"
        y="1"
        width="24"
        height="12"
        rx="4"
        fill={colour ?? `url(#${hatch})`}
        fillOpacity={colour ? GAP_FILL : 1}
      />
    </svg>
  );
}

// ---------------------------------------------------------------- the "You paid" line

export interface Box {
  x: number;
  y: number;
  w: number;
  h: number;
}
const hits = (a: Box, b: Box) =>
  a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;

/** Does the straight line from p to q pass through the box? */
export function crosses(p: Point, q: Point, b: Box): boolean {
  let t0 = 0;
  let t1 = 1;
  const dx = q[0] - p[0];
  const dy = q[1] - p[1];
  for (const [d, from] of [
    [-dx, p[0] - b.x],
    [dx, b.x + b.w - p[0]],
    [-dy, p[1] - b.y],
    [dy, b.y + b.h - p[1]],
  ]) {
    if (d === 0) {
      if (from < 0) return false;
    } else if (d < 0) t0 = Math.max(t0, from / d);
    else t1 = Math.min(t1, from / d);
    if (t0 > t1) return false;
  }
  return true;
}

/**
 * Where a guide line's label goes: as far right as it can, just above the guide or just below it,
 * never where the data line or a mark is. With no such place, it goes above the plot, where the
 * data line never is; above the top value's label too, if it's too wide to sit beside that.
 */
export function placeLabel(
  line: Point[],
  marks: Box[],
  guideY: number,
  size: { w: number; h: number },
  plot: Box,
  keepLeft: number,
): Box & { above: boolean } {
  const gap = 4;
  const clear = (b: Box) => {
    const roomy = { x: b.x - gap, y: b.y - gap, w: b.w + 2 * gap, h: b.h + 2 * gap };
    return (
      !marks.some((m) => hits(roomy, m)) &&
      !line.some((p, i) => i > 0 && crosses(line[i - 1], p, roomy))
    );
  };
  for (let x = plot.x + plot.w - size.w; x >= plot.x + keepLeft; x -= 6)
    for (const y of [guideY - size.h - 3, guideY + 3]) {
      const b = { x, y, ...size };
      if (y >= plot.y && y + size.h <= plot.y + plot.h && clear(b)) return { ...b, above: false };
    }
  const y = plot.y - size.h - 10;
  for (let x = plot.x + plot.w - size.w; x >= plot.x + keepLeft; x -= 6)
    if (clear({ x, y, ...size })) return { x, y, ...size, above: true };
  const up = size.w > plot.w - keepLeft ? size.h : gap;
  // Never off the left edge: a label wider than the plot uses the chart's right margin too.
  return { x: Math.max(plot.x + plot.w - size.w, 2), y: y - up, ...size, above: true };
}

/**
 * Room at the right for a guide line's label, so it sits at the very end of its line: the chart's
 * right margin. Only where the chart is wide enough to spare it (0 on a phone, where the label
 * goes beside its line instead).
 */
export function guideRoom(label: string | null, { width, measure }: Space): number {
  return label !== null && width >= 560 ? Math.ceil(measure(label, true)) + 18 : 0;
}

/** Room at the top for that label when it has to go above the chart, whatever the text size. */
export function guideTop(label: string | null, { rem, width, measure }: Space): number {
  if (label === null) return 0;
  const line = LABEL * rem * LABEL_HEIGHT;
  const plot = width - CHART_MARGIN.left - CHART_MARGIN.right;
  const wide = width > 0 && measure(label, true) + 2 > plot - KEEP_LEFT * rem;
  return Math.ceil(line * (wide ? 2 : 1)) + 16;
}

/**
 * A thin dashed grey line at one value. Its label is at the right end when guideRoom made `room`
 * for it; otherwise beside the line, kept clear of the data line.
 */
export function GuideLine({
  value,
  label,
  points,
  marks = [],
  room = 0,
}: {
  value: number;
  label: string;
  points: { day: string; value: number }[];
  marks?: { day: string; value: number; kind: MarkKind }[];
  room?: number;
}) {
  const { rem, measure } = useContext(TypeSize);
  const chart = useChartWidth() ?? 320;
  const plot = usePlotArea();
  const xs = useXAxisScale();
  const ys = useYAxisScale();
  if (!plot || !xs || !ys || points.length === 0) return null;
  const at = (day: string, v: number): Point => [Number(xs(day)), Number(ys(v))];
  const line = points.map((p) => at(p.day, p.value));
  const end = line[line.length - 1];
  const boxes: Box[] = [
    { x: end[0] - 7, y: end[1] - 7, w: 14, h: 14 },
    ...marks.map((m) => {
      const [x, y] = at(m.day, m.value);
      return m.kind === 'big'
        ? { x: x - 7, y: y - 20, w: 14, h: 14 }
        : { x: x - 8, y: y - 9, w: 16, h: 18 };
    }),
  ];
  const y = Number(ys(value));
  // Smaller only when the words are wider than the whole chart.
  const full = measure(label, true) + 2;
  const shrink = Math.min(1, (chart - 4) / full);
  const px = LABEL * rem * shrink;
  const size = { w: full * shrink, h: px * LABEL_HEIGHT };
  const spot = room
    ? { x: plot.x + plot.width + 12, y: y - size.h / 2, ...size, above: false }
    : placeLabel(
        line,
        boxes,
        y,
        size,
        { x: plot.x, y: plot.y, w: plot.width, h: plot.height },
        KEEP_LEFT * rem,
      );
  const dash = { stroke: chartColour('guide'), strokeWidth: 1.5, strokeDasharray: '6 4' };
  return (
    <>
      <ZIndexLayer zIndex={150}>
        <line className="ch-guide" x1={plot.x} x2={plot.x + plot.width} y1={y} y2={y} {...dash} />
      </ZIndexLayer>
      <ZIndexLayer zIndex={700}>
        {spot.above && (
          <line
            x1={spot.x - 20}
            x2={spot.x - 4}
            y1={spot.y + spot.h / 2}
            y2={spot.y + spot.h / 2}
            {...dash}
          />
        )}
        <text
          className="ch-label ch-label--paid"
          x={spot.x}
          y={spot.y + spot.h * 0.8}
          style={shrink < 1 ? { fontSize: px } : undefined}
        >
          {label}
        </text>
      </ZIndexLayer>
    </>
  );
}

// ---------------------------------------------------------------- headline, pills, tooltip, key

/** The latest value, big, then its change over the time shown. Falls are a calm purple, not red. */
export function ChartHeadline({
  value,
  change,
  way,
  note,
}: {
  value: string;
  change: string;
  way: -1 | 0 | 1;
  note: string;
}) {
  const kind = way > 0 ? 'up' : way < 0 ? 'down' : 'flat';
  return (
    <div className="ch-head">
      <ChartStyles />
      <p className="ch-head__value">{value}</p>
      <p>
        <span className={`ch-head__change ch-head__change--${kind}`}>
          {way !== 0 && <span aria-hidden="true">{way > 0 ? '▲ ' : '▼ '}</span>}
          {change}
        </span>{' '}
        <span className="ch-head__note">{note}</span>
      </p>
    </div>
  );
}

/** A few figures side by side, each with its name, and a short note under it if it has one. A
 *  signed one can be green or calm purple. */
export function ChartFigures({
  items,
}: {
  items: { name: string; value: string; way?: -1 | 0 | 1; note?: string }[];
}) {
  return (
    <div className="ch-figures__box">
      <dl className="ch-figures">
        <ChartStyles />
        {items.map(({ name, value, way, note }) => (
          <div key={name}>
            <dt>{name}</dt>
            <dd
              className={`ch-figures__value${way ? (way > 0 ? ' ch-figures--up' : ' ch-figures--down') : ''}`}
            >
              {value}
            </dd>
            {note && <dd className="ch-figures__note">{note}</dd>}
          </div>
        ))}
      </dl>
    </div>
  );
}

/** A row of buttons where one is chosen; the chosen one is raised. */
export function Pills<K extends string>({
  label,
  options,
  value,
  onChange,
}: {
  label: string;
  options: { key: K; short: string; long: string }[];
  value: K;
  onChange: (k: K) => void;
}) {
  return (
    <div className="ch-pills" role="group" aria-label={label}>
      <ChartStyles />
      {options.map((o) => (
        <button
          key={o.key}
          type="button"
          className="ch-pill"
          aria-pressed={o.key === value}
          aria-label={o.short === o.long ? undefined : o.long}
          onClick={() => onChange(o.key)}
        >
          {o.short}
        </button>
      ))}
    </div>
  );
}

export interface Series {
  key: string;
  colour: string;
  /** Its line pattern, if it isn't SERIES' own ('' is solid). */
  dash?: string;
}

/** A small sample of a series' mark: a line (with its pattern) or a filled square. */
export function Swatch({ o, kind }: { o: Series; kind: 'line' | 'fill' }) {
  const fill = seriesColour(o.key, o.colour);
  const outline = needsOutline(o.key);
  const dash = o.dash ?? seriesDash(o.key);
  return (
    <svg className="ch-swatch" width="28" height="14" viewBox="0 0 28 14" aria-hidden="true">
      {kind === 'fill' ? (
        <rect
          x="7"
          y="1"
          width="13"
          height="12"
          rx="4"
          fill={fill}
          stroke={outline ? chartColour('outline') : 'none'}
        />
      ) : (
        <>
          {outline && (
            <line
              x1="2"
              y1="7"
              x2="26"
              y2="7"
              stroke={chartColour('outline')}
              strokeWidth="5"
              strokeLinecap="round"
            />
          )}
          <line
            x1="2"
            y1="7"
            x2="26"
            y2="7"
            stroke={fill}
            strokeWidth="3"
            strokeLinecap={dash ? 'butt' : 'round'}
            strokeDasharray={dash || undefined}
          />
        </>
      )}
    </svg>
  );
}
/** The dashed grey line's own sample, for the key. */
export function GuideSwatch() {
  return (
    <svg className="ch-swatch" width="28" height="14" viewBox="0 0 28 14" aria-hidden="true">
      <line
        x1="1"
        y1="7"
        x2="27"
        y2="7"
        stroke={chartColour('guide')}
        strokeWidth="2"
        strokeDasharray="6 4"
      />
    </svg>
  );
}

/** The dark box on a tapped day: a big value if there's one, the day, then lines of text. */
export function ChartTip({
  title,
  big,
  lines,
}: {
  title: string;
  big?: string;
  lines: { name: string; value: string; o?: Series }[];
}) {
  return (
    <div className="ch-tip">
      {big && <p className="ch-tip__big">{big}</p>}
      <p className={big ? undefined : 'ch-tip__title'}>{title}</p>
      {lines.map((l) => (
        <p key={l.name} className="ch-tip__line">
          {l.o && <Swatch o={l.o} kind="line" />}
          <span>{l.name}</span> <strong>{l.value}</strong>
        </p>
      ))}
    </div>
  );
}

// ---------------------------------------------------------------- donut

export interface Slice extends Series {
  name: string;
  /** For drawing only. */
  size: number;
  amount: string;
  percent: number;
}

/** A thin ring with the total in the middle. Pointing at or tapping a slice or its row shows it there. */
export function Donut({
  slices,
  label,
  totalName,
  total,
  legendClass = '',
  rowClass = '',
}: {
  slices: Slice[];
  label: string;
  totalName: string;
  total: string;
  /** Extra class names, for a project's own tests or styles. */
  legendClass?: string;
  rowClass?: string;
}) {
  const [on, setOn] = useState<string | null>(null);
  const picked = slices.find((s) => s.key === on);
  const dim = (key: string): CSSProperties => ({ opacity: on !== null && on !== key ? 0.35 : 1 });
  const ways = (key: string) => ({
    onMouseEnter: () => setOn(key),
    onMouseLeave: () => setOn(null),
    onClick: () => setOn(key),
  });
  return (
    <div className="ch-donut">
      <div style={{ position: 'relative' }}>
        <ChartFigure label={label} height={240}>
          <PieChart>
            <Pie
              data={slices.map((s) => ({ name: s.name, key: s.key, size: s.size }))}
              dataKey="size"
              nameKey="name"
              innerRadius={86}
              outerRadius={115}
              startAngle={90}
              endAngle={-270}
              paddingAngle={slices.length > 1 ? 1.2 : 0}
              cornerRadius={4}
              isAnimationActive={false}
            >
              {slices.map((s) => (
                <Cell
                  key={s.key}
                  fill={seriesColour(s.key, s.colour)}
                  stroke={chartColour(needsOutline(s.key) ? 'outline' : 'card')}
                  strokeWidth={needsOutline(s.key) ? 1.25 : 2}
                  style={dim(s.key)}
                  {...ways(s.key)}
                />
              ))}
            </Pie>
          </PieChart>
        </ChartFigure>
        <DonutMiddle name={picked?.name ?? totalName} amount={picked?.amount ?? total} />
      </div>
      <ul className={`ch-legend ${legendClass}`}>
        {slices.map((s) => {
          const edge = needsOutline(s.key) ? ' ch-legend__dot--outline' : '';
          const fill = { background: seriesColour(s.key, s.colour) };
          return (
            <li
              key={s.key}
              className={`ch-legend__row ${rowClass}`}
              style={dim(s.key)}
              {...ways(s.key)}
            >
              <span className={`ch-legend__dot${edge}`} style={fill} aria-hidden="true" />
              <span className="ch-legend__name">{s.name}</span>{' '}
              <span className="ch-legend__pct">{s.percent}%</span>{' '}
              <span className="ch-legend__money">{s.amount}</span>
              <span className="ch-legend__bar" aria-hidden="true">
                <i className={edge.trim()} style={{ ...fill, width: `${s.percent}%` }} />
              </span>
            </li>
          );
        })}
      </ul>
    </div>
  );
}
/** The middle of the ring: text grows with large text, but never past the ring. */
function DonutMiddle({ name, amount }: { name: string; amount: string }) {
  return (
    <div className="ch-donut__mid" aria-hidden="true">
      <span style={{ maxWidth: 130, fontSize: 'min(0.85rem, 17px)', lineHeight: 1.2 }}>{name}</span>
      <strong style={{ fontSize: `min(1.6rem, ${Math.floor(150 / (amount.length * 0.58))}px)` }}>
        {amount}
      </strong>
    </div>
  );
}

// ---------------------------------------------------------------- small pieces

/** Text that belongs to a chart's key, with any mark beside it. */
export function ChartKey({
  items,
}: {
  items: { id: string; mark: ReactNode; name: string; value?: string }[];
}) {
  return (
    <ul className="ch-key key">
      <ChartStyles />
      {items.map((i) => (
        <li key={i.id} className="ch-key__item key__item">
          {i.mark}
          <span className="ch-key__text">
            <span className="ch-key__name">{i.name}</span> {i.value && <span>{i.value}</span>}
          </span>
        </li>
      ))}
    </ul>
  );
}

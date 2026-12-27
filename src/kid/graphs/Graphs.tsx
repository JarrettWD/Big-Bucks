// The Graphs tab: one row of four tabs (Dad, 2026-12-18). Total worth also holds "How each option
// grew", and Funds holds "Compare the markets", each in its own card. Each graph has one sentence on what it shows,
// a ? for its key words, names beside every colour (never colour alone), and
// "Show as a table" so every number can be read without seeing the graph.
//
//   graph_ranges(account)                 today, and where each range starts
//   daily_balances(account, from, to)     Total worth over time: worth, and its parts
//   money_in_vs_earned(account)           Total worth over time: put in, and earned
//   growth_by_option(account, from, to)   How each option grew ($ or %)
//   my_mix(account)                       My mix today
//   gic_ladder(account)                   GIC ladder
//   fund_chart(account, fund, from)       Stock fund detail ($ or %)
//   kid_market_compare(account, range)    Compare the markets (when its switch is on)
//
// Every figure and date comes from the database. This file is loaded only when
// the Graphs tab opens, so Recharts never slows the other screens.
// Wording: docs/MESSAGES.md §10.

import { useEffect, useId, useRef, useState, type ReactNode } from 'react';
import { Navigate, useLocation, useSearchParams } from 'react-router-dom';
import { Area, ComposedChart, Line, LineChart, ReferenceLine, Tooltip } from 'recharts';
import {
  ACTIVE_DOT,
  CHART_MARGIN,
  chartColour,
  ChartFigure,
  ChartFigures,
  ChartGrid,
  ChartHeadline,
  ChartKey,
  ChartStyles,
  ChartTip,
  DayAxis,
  Donut,
  EarnedLine,
  fadeArea,
  FillFade,
  FlowMark,
  GapSwatch,
  GuideLine,
  guideRoom,
  guideTop,
  GuideSwatch,
  LatestDot,
  LINE,
  needsOutline,
  niceTicks,
  OUTLINE_LINE,
  Pills,
  SERIES,
  seriesColour,
  seriesDash,
  Swatch,
  TIP,
  TradeMark,
  useFillId,
  ValueAxis,
  WorthGap,
  ZERO_LINE,
  type MarkKind,
} from '../../charts/chartStyle';
import { Explain } from '../../components/Glossary';
import { Updating } from '../../components/Updating';
import { daysBetween, formatDate, formatRate, termLabel } from '../../lib/format';
import { formatCents, toCents, type Cents } from '../../lib/money';
import { supabase } from '../../lib/supabase';
import { useKid } from '../KidShell';
import {
  visibleTabs,
  WORTH_RANGES,
  axisDollars,
  earnedDays,
  formatPrice,
  priceToCent,
  fundFrom,
  fundRanges,
  fundRows,
  growthRows,
  ladderWidth,
  lastPoints,
  optionList,
  plot,
  signedPct,
  worthFrom,
  worthRows,
  type DailyBalance,
  type FundChart,
  type FundPaid,
  type FundInfo,
  type FundRange,
  type FundRow,
  type GraphName,
  type GraphTab,
  type GrowthPoint,
  type LadderRow,
  type MixRow,
  type MoneyInRow,
  type OptionInfo,
  type Ranges,
  type WorthRange,
} from './graphData';
import * as T from './graphText';
import { Failed, Loaded, useRpc } from './graphLoad';
import { TEXT as LEARN } from '../learn/learnText';
import '../learn/Learn.css';
import { fundLabel, optionName, unitPriceLine } from '../fundNames';
import '../home/Home.css';
import './Graphs.css';

interface Base {
  accountId: string;
  ranges: Ranges;
  options: OptionInfo[];
  funds: FundInfo[];
  year: number;
}

export default function Graphs() {
  const { view, summary } = useKid();
  const [params, setParams] = useSearchParams();
  const asked = params.get('g');
  const tabs = visibleTabs(summary.viewMode); // the simpler view has fewer (stage 11)
  const tab = tabs.find((t) => t === asked) ?? 'worth';
  const accountId = view.accountId;
  const ranges = useRpc<Ranges>('graph_ranges', accountId ? { p_account_id: accountId } : null);
  const [funds, setFunds] = useState<FundInfo[] | null>(null);
  const [fundsError, setFundsError] = useState(false);
  const tabRefs = useRef<Record<string, HTMLButtonElement | null>>({});
  const id = useId();

  useEffect(() => {
    let alive = true;
    supabase
      .from('funds')
      .select('id, name, colour, sort_order')
      .order('sort_order')
      .then(({ data, error }) => {
        if (!alive) return;
        if (error) setFundsError(true);
        else setFunds((data ?? []) as FundInfo[]);
      });
    return () => {
      alive = false;
    };
  }, []);

  const pick = (t: GraphTab, focus = false) => {
    setParams(t === 'worth' ? {} : { g: t }, { replace: true });
    if (focus) tabRefs.current[t]?.focus();
  };
  const onTabKey = (e: React.KeyboardEvent) => {
    const i = tabs.indexOf(tab);
    const go: Record<string, number> = {
      ArrowRight: i + 1,
      ArrowLeft: i - 1,
      Home: 0,
      End: tabs.length - 1,
    };
    if (!(e.key in go)) return;
    e.preventDefault();
    pick(tabs[(go[e.key] + tabs.length) % tabs.length], true);
  };

  // Graphs that moved: What's new, and any older link, still names them.
  if (asked === 'whatif') return <Navigate to={`${view.base}/whatif`} replace />;
  if (asked === 'growth' || asked === 'money')
    return <Navigate to={`${view.base}/graphs`} replace />;
  if (asked === 'markets') return <Navigate to={`${view.base}/graphs?g=funds#markets`} replace />;

  let body: ReactNode;
  const alone = (shown: ReactNode) => <GraphCard graph={tab}>{shown}</GraphCard>;
  if (summary.updating) body = alone(<Updating updating>{null}</Updating>);
  else if (ranges.error || fundsError) body = alone(<Failed retry={ranges.retry} />);
  else if (!accountId || !ranges.data || !funds)
    body = alone(<p className="muted graph__loading">{T.LOADING}</p>);
  else {
    const base: Base = {
      accountId,
      ranges: ranges.data,
      options: optionList(funds),
      funds,
      year: Number(ranges.data.today.slice(0, 4)),
    };
    body = (
      <>
        {tab === 'worth' && <WorthTab base={base} growth={summary.viewMode === 'detailed'} />}
        {tab === 'mix' && (
          <GraphCard graph="mix">
            <MixGraph base={base} />
          </GraphCard>
        )}
        {tab === 'gics' && (
          <GraphCard graph="gics">
            <LadderGraph base={base} />
          </GraphCard>
        )}
        {tab === 'funds' && <FundsTab base={base} markets={!!summary.features.markets} />}
      </>
    );
  }

  return (
    <div className="graphs">
      <h1 className="graphs__title">{T.TITLE}</h1>
      <div className="graphs__tabs" role="tablist" aria-label={T.TITLE} onKeyDown={onTabKey}>
        {tabs.map((t) => (
          <button
            key={t}
            ref={(el) => {
              tabRefs.current[t] = el;
            }}
            type="button"
            role="tab"
            id={`${id}-tab-${t}`}
            aria-selected={t === tab}
            aria-controls={`${id}-panel`}
            tabIndex={t === tab ? 0 : -1}
            className="graphs__tab"
            onClick={() => pick(t)}
          >
            {T.TAB_LABEL[t]}
          </button>
        ))}
      </div>
      <div
        className="graphs__panel"
        role="tabpanel"
        id={`${id}-panel`}
        aria-labelledby={`${id}-tab-${tab}`}
      >
        {body}
      </div>
    </div>
  );
}

/** One graph in its card: its name, a sentence on what it shows, and its **?** words. */
function GraphCard({ graph, children }: { graph: GraphName; children: ReactNode }) {
  const id = useId();
  return (
    <section className="card graph" aria-labelledby={id}>
      <div className="graph__head">
        <h2 className="graph__title" id={id}>
          {T.HEADING[graph]}
        </h2>
        <p className="muted">{T.WHAT[graph]}</p>
        <ul className="graph__terms" aria-label={T.WORDS}>
          {T.TERMS[graph].map((term) => (
            <li key={term}>
              {T.TERM_LABEL[term] ?? term}
              <Explain term={term} label={T.TERM_LABEL[term]} />
            </li>
          ))}
        </ul>
      </div>
      {children}
    </section>
  );
}

/** Total worth, then how each option grew; one set of time buttons moves both. */
function WorthTab({ base, growth }: { base: Base; growth: boolean }) {
  const [range, setRange] = useState<WorthRange>('3M');
  return (
    <>
      <RangeChoice ranges={WORTH_RANGES} value={range} onChange={setRange} />
      <GraphCard graph="worth">
        <WorthGraph base={base} range={range} />
      </GraphCard>
      {growth && (
        <GraphCard graph="growth">
          <GrowthGraph base={base} range={range} />
        </GraphCard>
      )}
    </>
  );
}

/** Her funds, then the three markets side by side when that switch is on. */
function FundsTab({ base, markets }: { base: Base; markets: boolean }) {
  const { hash } = useLocation();
  const [fundReady, setFundReady] = useState(false);
  const [marketsReady, setMarketsReady] = useState(false);
  const bottom = useRef<HTMLDivElement>(null);
  // A link to Compare the markets goes straight to it, once everything above it has its size.
  const go = hash === '#markets' && markets && fundReady && marketsReady;
  useEffect(() => {
    if (go) bottom.current?.scrollIntoView();
  }, [go]);
  return (
    <>
      <GraphCard graph="funds">
        <FundGraph base={base} onReady={setFundReady} />
      </GraphCard>
      {markets && (
        <div ref={bottom} className="graphs__markets">
          <GraphCard graph="markets">
            <MarketsGraph base={base} onReady={setMarketsReady} />
          </GraphCard>
        </div>
      )}
    </>
  );
}

// ---------------------------------------------------------------- shared pieces

function RangeChoice<K extends WorthRange | FundRange>({
  ranges,
  value,
  onChange,
}: {
  ranges: K[];
  value: K;
  onChange: (k: K) => void;
}) {
  return (
    <Pills
      label={T.RANGE_GROUP}
      options={ranges.map((r) => ({ key: r, ...T.RANGE_LABEL[r] }))}
      value={value}
      onChange={onChange}
    />
  );
}

type Unit = 'pct' | 'cents';
function UnitChoice({ value, onChange }: { value: Unit; onChange: (u: Unit) => void }) {
  return (
    <Pills
      label={T.UNIT_GROUP}
      options={[
        { key: 'cents' as Unit, ...T.UNIT_DOLLARS },
        { key: 'pct' as Unit, ...T.UNIT_PERCENT },
      ]}
      value={value}
      onChange={onChange}
    />
  );
}

/** The key: each series named beside its mark, with a figure. */
function Key({ items }: { items: { o: OptionInfo; kind: 'line' | 'fill'; value?: string }[] }) {
  return (
    <ChartKey
      items={items.map(({ o, kind, value }) => ({
        id: o.key,
        mark: <Swatch o={o} kind={kind} />,
        name: o.name,
        value,
      }))}
    />
  );
}

/** "Show as a table": the same numbers, readable without the graph. */
function TableToggle({
  caption,
  wide = false,
  children,
}: {
  caption: string;
  /** A column for every option: it turns into cards sooner. */
  wide?: boolean;
  children: ReactNode;
}) {
  const [open, setOpen] = useState(false);
  const id = useId();
  return (
    <div className="graph__table">
      <button
        type="button"
        className="btn btn--soft btn--small"
        aria-expanded={open}
        aria-controls={id}
        onClick={() => setOpen(!open)}
      >
        {open ? T.HIDE_TABLE : T.SHOW_TABLE}
      </button>
      {open && (
        <div id={id} className="gtable__wrap">
          <table className={wide ? 'gtable gtable--wide' : 'gtable'}>
            <caption>{caption}</caption>
            {children}
          </table>
        </div>
      )}
    </div>
  );
}

function Cells({ cells }: { cells: { label: string; value: ReactNode }[] }) {
  return (
    <>
      {cells.map((c, i) =>
        i === 0 ? (
          <th key={i} scope="row" data-label={c.label}>
            {c.value}
          </th>
        ) : (
          <td key={i} data-label={c.label}>
            {c.value}
          </td>
        ),
      )}
    </>
  );
}

function Head({ labels }: { labels: string[] }) {
  return (
    <thead>
      <tr>
        {labels.map((l) => (
          <th key={l} scope="col">
            {l}
          </th>
        ))}
      </tr>
    </thead>
  );
}

/** The chart area, with its sentence for screen readers (its look: src/charts/chartStyle.tsx). */
function Figure({
  label,
  children,
}: Pick<Parameters<typeof ChartFigure>[0], 'label' | 'children'>) {
  return (
    <ChartFigure className="graph__figure" label={label}>
      {children}
    </ChartFigure>
  );
}

/** A mark on a day money moved in (filled) or out (hollow). Where no mark means that, a dot on the
 *  latest value instead: never both on one chart, or the latest would read as money in. */
function flowDot(
  flowOf: (payload: unknown) => Cents | undefined,
  colour: string,
  latest?: { index: number; colour: string },
) {
  return (props: { cx?: number; cy?: number; payload?: unknown; index?: number }) => {
    const { cx, cy, payload, index } = props;
    if (payload === undefined || cx === undefined || cy === undefined || cy === null)
      return <g key={index} />;
    const f = toCents(flowOf(payload) ?? 0);
    if (f !== 0n) return <FlowMark key={index} cx={cx} cy={cy} into={f > 0n} colour={colour} />;
    if (latest && index === latest.index)
      return <LatestDot key={index} cx={cx} cy={cy} colour={latest.colour} />;
    return <g key={index} />;
  };
}

function FlowKey() {
  const colour = chartColour('ink');
  return (
    <p className="flowkey">
      <svg width="16" height="16" viewBox="0 0 16 16" aria-hidden="true">
        <FlowMark cx={8} cy={8} into colour={colour} />
      </svg>
      <span>{T.DOT_IN}</span>
      <svg width="16" height="16" viewBox="0 0 16 16" aria-hidden="true">
        <FlowMark cx={8} cy={8} into={false} colour={colour} />
      </svg>
      <span>{T.DOT_OUT}</span>
      <span className="flowkey__why">{T.DOT_KEY}</span>
    </p>
  );
}

// ---------------------------------------------------------------- 1. Total worth over time

const WORTH_LINE: OptionInfo = { key: 'total', name: T.LINE_TOTAL, colour: SERIES.total.colour };
const PUT_IN: OptionInfo = { key: 'put_in', name: T.PUT_IN, colour: SERIES.put_in.colour };

/** What it's worth next to what she put in; the gap is what her money earned (Dad, 2026-12-18). */
function WorthGraph({ base, range }: { base: Base; range: WorthRange }) {
  const q = useRpc<DailyBalance[]>('daily_balances', {
    p_account_id: base.accountId,
    p_from: worthFrom(base.ranges, range),
    p_to: base.ranges.today,
  });
  const money = useRpc<MoneyInRow[]>('money_in_vs_earned', { p_account_id: base.accountId });
  const accent = seriesColour(WORTH_LINE.key, WORTH_LINE.colour);
  const [line, setLine] = useState<'worth' | 'earned'>('worth');
  return (
    <>
      <Loaded q={q} empty={(d) => d.every((r) => toCents(r.total_cents) === 0n)}>
        {(d) => (
          <Loaded q={money} empty={() => false}>
            {(m) => {
              const { rows, shown } = worthRows(d, m, base.options);
              const last = rows[rows.length - 1];
              const data = rows.map((r) => ({
                day: r.day,
                worth: plot(r.total),
                putIn: plot(r.putIn),
                flow: plot(r.flow),
              }));
              const earned = earnedDays(rows);
              const worth = line === 'worth';
              const ticks = niceTicks(
                worth
                  ? data.flatMap((r, i) => [r.worth, r.putIn, ...(i ? [r.worth - r.flow] : [])])
                  : [0, ...earned.map((r) => r.earned)],
                100,
              );
              // Which shades are on the graph, so the key names only those.
              const below = data.some((r) => r.worth < r.putIn);
              const above = !below || data.some((r) => r.worth > r.putIn);
              const start = T.earnedStart(rows[0].earned, formatDate(rows[0].day, base.year));
              // The breakdown, for each kind of money she's had in this time.
              const parts = (
                [
                  ['Savings', 'savings'],
                  ['GICs', 'gics'],
                  [T.FUNDS, 'funds'],
                ] as const
              ).filter(([, k]) => rows.some((r) => toCents(r[k]) !== 0n));
              return (
                <>
                  <ChartFigures
                    items={[
                      { name: T.WORTH_NOW, value: formatCents(last.total) },
                      { name: T.PUT_IN, value: formatCents(last.putIn) },
                      {
                        name: T.MONEY_EARNED,
                        value: formatCents(last.earned, { sign: true }),
                        way: T.sign(toCents(last.earned)),
                        note: toCents(last.earned) > 0n ? T.CHEER : undefined,
                      },
                    ]}
                  />
                  {toCents(last.earned) < 0n && <p className="graph__headline">{T.BEHIND_NOTE}</p>}
                  <div className="graph__controls">
                    <Pills
                      label={T.LINE_GROUP}
                      options={[
                        { key: 'worth' as const, short: T.LINE_WORTH, long: T.LINE_WORTH },
                        { key: 'earned' as const, short: T.LINE_EARNED, long: T.LINE_EARNED },
                      ]}
                      value={line}
                      onChange={setLine}
                    />
                  </div>
                  {!worth && (
                    <p className="muted">
                      {T.EARNED_WHAT}
                      {start && ` ${start}`}
                    </p>
                  )}
                  <Figure
                    label={
                      worth
                        ? `${T.HEADING.worth}: ${formatCents(last.total)} today. ${T.earnedSentence(last.earned)}`
                        : `${T.MONEY_EARNED}: ${formatCents(last.earned, { sign: true })} today. ${T.EARNED_WHAT}`
                    }
                  >
                    <ComposedChart
                      data={data.map((r, i) => ({ ...r, earned: earned[i].earned }))}
                      margin={CHART_MARGIN}
                    >
                      <ChartGrid />
                      <DayAxis
                        {...T.dayAxis(
                          data.map((r) => r.day),
                          base.year,
                        )}
                      />
                      <ValueAxis ticks={ticks} format={axisDollars} />
                      <Tooltip
                        {...TIP}
                        content={({ active, label }) => {
                          const r = rows.find((x) => x.day === label);
                          if (!active || !r) return null;
                          const total = {
                            name: T.LINE_TOTAL,
                            value: formatCents(r.total),
                            o: worth ? WORTH_LINE : undefined,
                          };
                          const putIn = {
                            name: T.PUT_IN,
                            value: formatCents(r.putIn),
                            o: worth ? PUT_IN : undefined,
                          };
                          const made = {
                            name: T.MONEY_EARNED,
                            value: formatCents(r.earned, { sign: true }),
                            o: worth ? undefined : WORTH_LINE,
                          };
                          return (
                            <ChartTip
                              title={formatDate(r.day, base.year)}
                              lines={[
                                ...(worth
                                  ? [
                                      total,
                                      putIn,
                                      made,
                                      ...parts.map(([name, k]) => ({
                                        name,
                                        value: formatCents(r[k]),
                                      })),
                                    ]
                                  : [made, total, putIn]),
                                ...(toCents(r.flow) !== 0n
                                  ? [{ name: T.flowWords(r.flow), value: '' }]
                                  : []),
                              ]}
                            />
                          );
                        }}
                      />
                      {worth ? (
                        <WorthGap
                          days={data}
                          colour={accent}
                          ground={seriesColour(PUT_IN.key, PUT_IN.colour)}
                        />
                      ) : (
                        <EarnedLine days={earned} colour={accent} />
                      )}
                      <Line
                        key={line}
                        dataKey={line}
                        {...LINE}
                        stroke="none"
                        dot={
                          worth
                            ? flowDot((p) => (p as { flow: number }).flow, chartColour('ink'))
                            : flowDot(() => undefined, '', {
                                index: rows.length - 1,
                                colour: accent,
                              })
                        }
                        activeDot={{ ...ACTIVE_DOT, fill: accent }}
                      />
                    </ComposedChart>
                  </Figure>
                  {worth && (
                    <>
                      <ChartKey
                        items={[
                          {
                            id: 'worth',
                            mark: <Swatch o={WORTH_LINE} kind="line" />,
                            name: T.LINE_TOTAL,
                          },
                          { id: 'in', mark: <Swatch o={PUT_IN} kind="line" />, name: T.PUT_IN },
                          ...(above
                            ? [
                                {
                                  id: 'gap',
                                  mark: <GapSwatch colour={accent} />,
                                  name: T.MONEY_EARNED,
                                },
                              ]
                            : []),
                          ...(below
                            ? [{ id: 'below', mark: <GapSwatch />, name: T.BELOW_PUT_IN }]
                            : []),
                        ]}
                      />
                      <FlowKey />
                    </>
                  )}
                  <TableToggle caption={T.HEADING.worth} wide>
                    <Head
                      labels={[
                        T.COL_DAY,
                        T.COL_TOTAL,
                        T.PUT_IN,
                        T.COL_EARNED,
                        ...shown.map((o) => o.name),
                        T.COL_IN_OUT,
                      ]}
                    />
                    <tbody>
                      {[...rows].reverse().map((r) => (
                        <tr key={r.day}>
                          <Cells
                            cells={[
                              { label: T.COL_DAY, value: formatDate(r.day, base.year) },
                              { label: T.COL_TOTAL, value: formatCents(r.total) },
                              { label: T.PUT_IN, value: formatCents(r.putIn) },
                              { label: T.COL_EARNED, value: formatCents(r.earned, { sign: true }) },
                              ...shown.map((o) => ({
                                label: o.name,
                                value: formatCents(r.values[o.key] ?? 0),
                              })),
                              {
                                label: T.COL_IN_OUT,
                                value:
                                  toCents(r.flow) === 0n
                                    ? '—'
                                    : formatCents(r.flow, { sign: true }),
                              },
                            ]}
                          />
                        </tr>
                      ))}
                    </tbody>
                  </TableToggle>
                </>
              );
            }}
          </Loaded>
        )}
      </Loaded>
    </>
  );
}

// ---------------------------------------------------------------- 2. How each option grew

function GrowthGraph({ base, range }: { base: Base; range: WorthRange }) {
  const [unit, setUnit] = useState<Unit>('pct');
  const q = useRpc<GrowthPoint[]>('growth_by_option', {
    p_account_id: base.accountId,
    p_from: worthFrom(base.ranges, range),
    p_to: base.ranges.today,
  });
  return (
    <>
      <div className="graph__controls">
        <UnitChoice value={unit} onChange={setUnit} />
      </div>
      <Loaded q={q} empty={(d) => d.length === 0}>
        {(d) => {
          const { rows, shown } = growthRows(d, base.options);
          const last = lastPoints(d);
          const show = (p: GrowthPoint) => T.growthKey(p.growth_pct, p.earned_cents, unit);
          const pick = (o: OptionInfo) => (r: (typeof rows)[number]) =>
            unit === 'pct' ? r.pct[o.key] : r.cents[o.key];
          const ticks = niceTicks(
            [0, ...shown.flatMap((o) => rows.map(pick(o))).filter((v) => v !== undefined)],
            unit === 'pct' ? 0 : 100,
          );
          return (
            <>
              <p className="muted graph__since">{T.since(formatDate(rows[0].day, base.year))}</p>
              <Figure
                label={`${T.HEADING.growth}: ${shown.map((o) => `${o.name} ${show(last[o.key])}`).join(', ')}`}
              >
                <LineChart data={rows} margin={CHART_MARGIN}>
                  <ChartGrid />
                  <DayAxis
                    {...T.dayAxis(
                      rows.map((r) => r.day),
                      base.year,
                    )}
                  />
                  <ValueAxis
                    ticks={ticks}
                    format={(v) => (unit === 'pct' ? `${v}%`.replace('-', '−') : axisDollars(v))}
                  />
                  <ReferenceLine {...ZERO_LINE} />
                  <Tooltip
                    {...TIP}
                    content={({ active, label }) => {
                      const r = rows.find((x) => x.day === label);
                      if (!active || !r) return null;
                      return (
                        <ChartTip
                          title={formatDate(r.day, base.year)}
                          lines={shown
                            .filter((o) => r.points[o.key])
                            .map((o) => {
                              const p = r.points[o.key];
                              const moved =
                                toCents(p.flow_cents) !== 0n
                                  ? ` · ${T.flowWords(p.flow_cents)}`
                                  : '';
                              return { name: o.name + moved, value: show(p), o };
                            })}
                        />
                      );
                    }}
                  />
                  {shown
                    .filter((o) => needsOutline(o.key))
                    .map((o) => (
                      <Line key="savings-outline" dataKey={pick(o)} {...OUTLINE_LINE} />
                    ))}
                  {shown.map((o) => (
                    <Line
                      key={o.key}
                      dataKey={pick(o)}
                      name={o.name}
                      {...LINE}
                      stroke={seriesColour(o.key, o.colour)}
                      strokeDasharray={seriesDash(o.key) || undefined}
                      dot={flowDot(
                        (r) => (r as (typeof rows)[number]).points[o.key]?.flow_cents,
                        seriesColour(o.key, o.colour),
                      )}
                      activeDot={ACTIVE_DOT}
                    />
                  ))}
                </LineChart>
              </Figure>
              <Key items={shown.map((o) => ({ o, kind: 'line', value: show(last[o.key]) }))} />
              <FlowKey />
              {shown.some((o) => o.key === 'savings') && (
                <p className="muted savings-steps">{T.SAVINGS_STEPS}</p>
              )}
              <p className="graph__lesson">{T.LESSON.growth}</p>
              <TableToggle caption={T.HEADING.growth}>
                <Head labels={[T.COL_DAY, ...shown.map((o) => o.name)]} />
                <tbody>
                  {[...rows].reverse().map((r) => (
                    <tr key={r.day}>
                      <Cells
                        cells={[
                          { label: T.COL_DAY, value: formatDate(r.day, base.year) },
                          ...shown.map((o) => ({
                            label: o.name,
                            value: r.points[o.key] ? show(r.points[o.key]) : '—',
                          })),
                        ]}
                      />
                    </tr>
                  ))}
                </tbody>
              </TableToggle>
            </>
          );
        }}
      </Loaded>
    </>
  );
}

// ---------------------------------------------------------------- 3. My mix today

function MixGraph({ base }: { base: Base }) {
  const q = useRpc<MixRow[]>('my_mix', { p_account_id: base.accountId });
  return (
    <Loaded q={q} empty={(d) => d.length === 0}>
      {(raw) => {
        const d = raw.map((r) => ({ ...r, name: optionName(r.option, r.name) }));
        const opt = (k: string) => base.options.find((o) => o.key === k)!;
        return (
          <>
            <Donut
              label={`${T.HEADING.mix}: ${d.map((r) => `${r.name} ${r.mix_pct}%`).join(', ')}`}
              totalName={T.COL_TOTAL}
              total={formatCents(d.reduce((sum, r) => sum + toCents(r.value_cents), 0n))}
              legendClass="key--mix"
              rowClass="key__item"
              slices={d.map((r) => ({
                key: r.option,
                name: r.name,
                colour: opt(r.option).colour,
                size: plot(r.value_cents),
                amount: formatCents(r.value_cents),
                percent: r.mix_pct,
              }))}
            />
            <p className="graph__lesson">{d.length === 1 ? T.allIn(d[0].name) : T.LESSON.mix}</p>
            <TableToggle caption={T.HEADING.mix}>
              <Head labels={[T.COL_OPTION, T.COL_VALUE, T.COL_SHARE]} />
              <tbody>
                {d.map((r) => (
                  <tr key={r.option}>
                    <Cells
                      cells={[
                        { label: T.COL_OPTION, value: r.name },
                        { label: T.COL_VALUE, value: formatCents(r.value_cents) },
                        { label: T.COL_SHARE, value: `${r.mix_pct}%` },
                      ]}
                    />
                  </tr>
                ))}
              </tbody>
            </TableToggle>
          </>
        );
      }}
    </Loaded>
  );
}

// ---------------------------------------------------------------- 4. GIC ladder

function LadderGraph({ base }: { base: Base }) {
  const q = useRpc<LadderRow[]>('gic_ladder', { p_account_id: base.accountId });
  const { today, ladder_until: until } = base.ranges;
  if (q.data && q.data.length === 0) return <p className="graph__msg">{T.NO_GICS}</p>;
  return (
    <Loaded q={q} empty={() => false}>
      {(d) => (
        <>
          <ChartStyles />
          <ol className="ladder" aria-label={T.HEADING.gics}>
            {d.map((g) => (
              <li key={g.gic_id} className="ladder__row">
                <p className="ladder__label">
                  {T.ladderLine(g, termLabel(g.term_months), formatRate(g.rate))}
                </p>
                <div className="ladder__track" aria-hidden="true">
                  <div
                    className={g.ready ? 'ladder__bar ladder__bar--ready' : 'ladder__bar'}
                    style={{ width: `${ladderWidth(g.maturity_date, today, until, daysBetween)}%` }}
                  />
                </div>
                <p className="ladder__ready">
                  {T.ladderReady(g.maturity_date, g.ready, g.at_maturity_cents, base.year)}
                </p>
              </li>
            ))}
          </ol>
          <div className="ladder__axis" aria-hidden="true">
            <span>{T.LADDER_TODAY}</span>
            <span>{T.LADDER_1Y}</span>
            <span>{T.LADDER_2Y}</span>
          </div>
          <TableToggle caption={T.HEADING.gics}>
            <Head labels={[T.COL_GIC, T.COL_START, T.COL_READY, T.COL_AT_READY]} />
            <tbody>
              {d.map((g) => (
                <tr key={g.gic_id}>
                  <Cells
                    cells={[
                      {
                        label: T.COL_GIC,
                        value: T.ladderLine(g, termLabel(g.term_months), formatRate(g.rate)),
                      },
                      { label: T.COL_START, value: formatDate(g.start_date, base.year) },
                      {
                        label: T.COL_READY,
                        value: g.ready ? T.READY_NOW : formatDate(g.maturity_date, base.year),
                      },
                      { label: T.COL_AT_READY, value: formatCents(g.at_maturity_cents) },
                    ]}
                  />
                </tr>
              ))}
            </tbody>
          </TableToggle>
        </>
      )}
    </Loaded>
  );
}

// ---------------------------------------------------------------- 5. Stock fund detail

/** The fund's change and her money's change, labelled apart, and why they differ. */
function FundFiguresBlock({ figures }: { figures: T.FundFigures }) {
  if (figures.none) return <p className="graph__headline">{figures.none}</p>;
  return (
    <div className="figures">
      <dl className="figures__list">
        {figures.lines.map((l) => (
          <div key={l.label} className="figures__row">
            <dt>{l.label}</dt>
            <dd>{l.value}</dd>
          </div>
        ))}
      </dl>
      {figures.why && <p className="figures__why">{figures.why}</p>}
    </div>
  );
}

/** "▼ down 6.3%" as plain text, for the pop-up and the table. */
function bigDayText(move: string): string {
  const w = T.bigMoveWords(move);
  return `${w.arrow} ${w.text}`;
}

/** "▼ down 6.3%", the arrow in the calm down (or up) colour. */
function BigDay({ move }: { move: string }) {
  const w = T.bigMoveWords(move);
  return (
    <span className={w.up ? 'bigday--up' : 'bigday--down'}>
      <span aria-hidden="true">{w.arrow}</span> {w.text}
    </span>
  );
}

/** Her buys and sells and the big market days on the line, and a dot on the latest price. */
function tradeMark(last: number, colour: string) {
  return (props: { cx?: number; cy?: number; payload?: FundRow; index?: number }) => {
    const { cx, cy, payload: r, index } = props;
    if (cx === undefined || cy === undefined || !r) return <g key={index} />;
    return (
      <g key={index}>
        {index === last && <LatestDot cx={cx} cy={cy} colour={colour} />}
        {marksOn(r).map((kind) => (
          <TradeMark key={kind} cx={cx} cy={cy} kind={kind} />
        ))}
      </g>
    );
  };
}
const marksOn = (r: FundRow): MarkKind[] => [
  ...(r.move ? (['big'] as const) : []),
  ...(r.buy ? (['buy'] as const) : []),
  ...(r.sell ? (['sell'] as const) : []),
];

function FundGraph({ base, onReady }: { base: Base; onReady: (ready: boolean) => void }) {
  const [fund, setFund] = useState(base.funds[0]?.id ?? 'dow');
  const [rangeWanted, setRange] = useState<FundRange>('3M');
  const [unit, setUnit] = useState<Unit>('cents');
  const allowed = fundRanges(base.ranges, fund);
  const range = allowed.includes(rangeWanted) ? rangeWanted : '3M';
  const from = fundFrom(base.ranges, fund, range);
  const q = useRpc<FundChart>('fund_chart', {
    p_account_id: base.accountId,
    p_fund_id: fund,
    p_from: from,
  });
  // What she paid for one unit, on average (null if she holds none). The graph works without it.
  const paid = useRpc<FundPaid | null>('kid_fund_paid', {
    p_account_id: base.accountId,
    p_fund_id: fund,
  }).data;
  const ready = !!q.data;
  useEffect(() => {
    if (ready) onReady(true);
  }, [ready, onReady]);
  const fill = useFillId();
  const info = base.options.find((o) => o.key === fund)!;
  const colour = seriesColour(info.key, info.colour);
  return (
    <>
      <div className="graph__controls">
        <Pills
          label={T.FUND_GROUP}
          options={base.funds.map((f) => ({
            key: f.id,
            short: f.name,
            long: fundLabel(f.id, f.name),
          }))}
          value={fund}
          onChange={setFund}
        />
        <RangeChoice ranges={allowed} value={range} onChange={setRange} />
        <UnitChoice value={unit} onChange={setUnit} />
      </div>
      <Loaded q={q} empty={(c) => c.closes.length === 0}>
        {(c) => {
          const rows = fundRows(c);
          const value = (r: FundRow) => (unit === 'pct' ? r.pct : r.close);
          // The "You paid" line is a price, so it shows with the prices ($), not the percents.
          const line = unit === 'cents' && paid ? plot(paid.paid_cents) / 100 : null;
          const paidWords = line === null ? null : T.paidEach(paid!.paid_cents);
          const ticks = niceTicks([...rows.map(value), ...(line === null ? [] : [line])]);
          const cents = ticks.some((v) => !Number.isInteger(v));
          const floor = ticks[0];
          return (
            <>
              <p className="muted">{T.fundChange(info.name, c.change_pct)}</p>
              <p className="muted">
                {unitPriceLine(fund)} <Explain term={info.name} />
              </p>
              <ChartHeadline
                value={priceToCent(rows[rows.length - 1].closeText)}
                change={c.change_pct === null ? '' : signedPct(c.change_pct)}
                way={T.sign(c.change_pct ?? 0)}
                note={T.OVER_TIME}
              />
              <Figure label={`${info.name}: ${T.fundChange(info.name, c.change_pct)}`}>
                {(space) => (
                  <ComposedChart
                    data={rows}
                    margin={{
                      ...CHART_MARGIN,
                      top: Math.max(guideTop(paidWords, space), CHART_MARGIN.top),
                      right: Math.max(guideRoom(paidWords, space), CHART_MARGIN.right),
                    }}
                  >
                    <FillFade id={fill} colour={colour} />
                    <ChartGrid />
                    <DayAxis
                      {...T.dayAxis(
                        rows.map((r) => r.day),
                        base.year,
                      )}
                    />
                    <ValueAxis
                      ticks={ticks}
                      format={(v) =>
                        unit === 'pct' ? `${v}%`.replace('-', '−') : `$${cents ? v.toFixed(2) : v}`
                      }
                    />
                    {unit === 'pct' && <ReferenceLine {...ZERO_LINE} />}
                    <Tooltip
                      {...TIP}
                      content={({ active, label }) => {
                        const r = rows.find((x) => x.day === label);
                        if (!active || !r) return null;
                        return (
                          <ChartTip
                            big={priceToCent(r.closeText)}
                            title={`${formatDate(r.day, base.year)} · ${signedPct(r.pctText)}`}
                            lines={[
                              ...[r.buy, r.sell]
                                .filter((t) => t)
                                .map((t) => ({ name: T.tradeWords(t!, priceToCent), value: '' })),
                              ...(r.move ? [{ name: bigDayText(r.move), value: '' }] : []),
                            ]}
                          />
                        );
                      }}
                    />
                    <Area dataKey={value} baseValue={floor} {...fadeArea(fill)} />
                    {line !== null && paidWords !== null && (
                      <GuideLine
                        value={line}
                        label={paidWords}
                        room={guideRoom(paidWords, space)}
                        points={rows.map((r) => ({ day: r.day, value: value(r) }))}
                        marks={rows.flatMap((r) =>
                          marksOn(r).map((kind) => ({ day: r.day, value: value(r), kind })),
                        )}
                      />
                    )}
                    <Line
                      dataKey={value}
                      name={info.name}
                      type="linear"
                      {...LINE}
                      stroke={colour}
                      dot={tradeMark(rows.length - 1, colour)}
                      activeDot={ACTIVE_DOT}
                    />
                  </ComposedChart>
                )}
              </Figure>
              <FundFiguresBlock figures={T.fundFigures(info.name, range, c)} />
              <ChartKey
                items={[
                  ...(
                    [
                      ['buy', T.BUY],
                      ['sell', T.SELL],
                      ['big', T.NOTES_HEADING],
                    ] as [MarkKind, string][]
                  ).map(([kind, name]) => ({
                    id: kind,
                    name,
                    mark: (
                      <svg width="20" height="18" viewBox="0 0 20 18" aria-hidden="true">
                        <TradeMark cx={10} cy={kind === 'big' ? 22 : 10} kind={kind} />
                      </svg>
                    ),
                  })),
                  ...(line === null
                    ? []
                    : [{ id: 'paid', name: T.PAID_KEY, mark: <GuideSwatch /> }]),
                ]}
              />
              {c.trades.length > 0 && (
                <ul className="graph__list">
                  {c.trades.map((t, i) => (
                    <li key={i}>
                      <strong>{formatDate(t.d, base.year)}</strong> · {T.tradeWords(t)}
                      {t.fixed && (
                        <>
                          {' '}
                          <Explain term={T.PRICE_FIXED_TERM} />
                        </>
                      )}
                    </li>
                  ))}
                </ul>
              )}
              {c.big_days.length > 0 && (
                <>
                  <h3 className="graph__sub">{T.NOTES_HEADING}</h3>
                  <p className="graph__lesson">{T.BIG_DAYS_NOTE}</p>
                  <ul className="graph__list bigdays-list">
                    {rows
                      .filter((r) => r.move)
                      .map((r) => (
                        <li key={r.day}>
                          <strong>{formatDate(r.day, base.year)}</strong> ·{' '}
                          <BigDay move={r.move!} />
                        </li>
                      ))}
                  </ul>
                </>
              )}
              <p className="graph__lesson">{T.LESSON.funds}</p>
              <TableToggle caption={`${T.HEADING.funds}: ${info.name}`}>
                <Head labels={[T.COL_DAY, T.COL_PRICE, T.COL_CHANGE, T.COL_YOU]} />
                <tbody>
                  {[...rows].reverse().map((r) => (
                    <tr key={r.day}>
                      <Cells
                        cells={[
                          { label: T.COL_DAY, value: formatDate(r.day, base.year) },
                          { label: T.COL_PRICE, value: formatPrice(r.closeText) },
                          {
                            label: T.COL_CHANGE,
                            value: r.move
                              ? `${signedPct(r.pctText)} · ${bigDayText(r.move)}`
                              : signedPct(r.pctText),
                          },
                          {
                            label: T.COL_YOU,
                            value:
                              [r.buy, r.sell]
                                .filter((t) => t)
                                .map((t) => T.tradeWords(t!))
                                .join('; ') || '—',
                          },
                        ]}
                      />
                    </tr>
                  ))}
                </tbody>
              </TableToggle>
            </>
          );
        }}
      </Loaded>
    </>
  );
}

// ---------------------------------------------------------------- 6. Compare the markets (stage 11)

type MarketRange = '1M' | '3M' | '1Y' | '2Y' | 'start';
const MARKET_RANGES: MarketRange[] = ['1M', '3M', '1Y', '2Y', 'start'];
interface MarketCompare {
  on: boolean;
  range: string;
  from: string | null;
  funds: {
    fund: string;
    name: string;
    colour: string;
    last_pct: string | null;
    points: { day: string; pct: string }[] | null;
  }[];
}

function MarketsGraph({ base, onReady }: { base: Base; onReady: (ready: boolean) => void }) {
  const [range, setRange] = useState<MarketRange>('1Y');
  const q = useRpc<MarketCompare>('kid_market_compare', {
    p_account_id: base.accountId,
    p_range: range,
  });
  const ready = !!q.data;
  useEffect(() => {
    if (ready) onReady(true);
  }, [ready, onReady]);
  return (
    <>
      <div className="graph__controls">
        <Pills
          label={T.RANGE_GROUP}
          options={MARKET_RANGES.map((r) => ({
            key: r,
            short: LEARN.marketsRanges[r],
            long: LEARN.marketsRanges[r],
          }))}
          value={range}
          onChange={setRange}
        />
      </div>
      <Loaded q={q} empty={(d) => !d.on || d.funds.every((f) => !f.points?.length)}>
        {(raw) => {
          const d = {
            ...raw,
            funds: raw.funds.map((f) => ({ ...f, name: optionName(f.fund, f.name) })),
          };
          const days = new Map<string, Record<string, number | string>>();
          for (const f of d.funds)
            for (const p of f.points ?? []) {
              const row = days.get(p.day) ?? { day: p.day };
              row[f.fund] = Number(p.pct);
              days.set(p.day, row);
            }
          const rows = [...days.values()].sort((a, b) => (String(a.day) < String(b.day) ? -1 : 1));
          const ticks = niceTicks([
            0,
            ...rows.flatMap((r) =>
              d.funds.map((f) => r[f.fund]).filter((v): v is number => typeof v === 'number'),
            ),
          ]);
          const pct = (v: string | number | null) =>
            v === null
              ? '–'
              : `${Number(v) > 0 ? '+' : ''}${Number(v).toFixed(2)}%`.replace('-', '−');
          return (
            <>
              <Figure
                label={`${T.HEADING.markets}: ${d.funds.map((f) => `${f.name} ${pct(f.last_pct)}`).join(', ')}`}
              >
                <LineChart data={rows} margin={CHART_MARGIN}>
                  <ChartGrid />
                  <DayAxis
                    {...T.dayAxis(
                      rows.map((r) => String(r.day)),
                      base.year,
                    )}
                  />
                  <ValueAxis ticks={ticks} format={(v) => `${v}%`.replace('-', '−')} />
                  <ReferenceLine {...ZERO_LINE} />
                  <Tooltip
                    {...TIP}
                    content={({ active, label }) => {
                      const r = rows.find((x) => x.day === label);
                      if (!active || !r) return null;
                      return (
                        <ChartTip
                          title={formatDate(String(r.day), base.year)}
                          lines={d.funds
                            .filter((f) => r[f.fund] !== undefined)
                            .map((f) => ({
                              name: f.name,
                              value: pct(r[f.fund] as number),
                              o: { key: f.fund, colour: f.colour, dash: '' },
                            }))}
                        />
                      );
                    }}
                  />
                  {d.funds.map((f) => (
                    <Line
                      key={f.fund}
                      dataKey={f.fund}
                      name={f.name}
                      {...LINE}
                      stroke={seriesColour(f.fund, f.colour)}
                      dot={flowDot(() => undefined, '', {
                        index: rows.length - 1,
                        colour: seriesColour(f.fund, f.colour),
                      })}
                      activeDot={ACTIVE_DOT}
                      connectNulls
                    />
                  ))}
                </LineChart>
              </Figure>
              <ChartKey
                items={d.funds.map((f) => ({
                  id: f.fund,
                  mark: <Swatch o={{ key: f.fund, colour: f.colour }} kind="fill" />,
                  name: f.name,
                  value: pct(f.last_pct),
                }))}
              />
            </>
          );
        }}
      </Loaded>
    </>
  );
}

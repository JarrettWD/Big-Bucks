// The Graphs tab: six graphs, one at a time, picked with tabs at the top
// (Dad's decision, 2026-10-03). Each graph has one sentence on what it shows,
// a ? for its key words, names beside every colour (never colour alone), and
// "Show as a table" so every number can be read without seeing the graph.
//
//   graph_ranges(account)                 today, and where each range starts
//   daily_balances(account, from, to)     Total worth over time
//   growth_by_option(account, from, to)   Growth by option ($ or %)
//   money_in_vs_earned(account)           Money in vs money earned
//   my_mix(account)                       My mix today
//   gic_ladder(account)                   GIC ladder
//   fund_chart(account, fund, from)       Stock fund detail ($ or %)
//
// Every figure and date comes from the database. This file is loaded only when
// the Graphs tab opens, so Recharts never slows the other screens.
// Wording: docs/MESSAGES.md §10.

import { useCallback, useEffect, useId, useRef, useState, type ReactNode } from 'react';
import { useSearchParams } from 'react-router-dom';
import { Area, AreaChart, ComposedChart, Line, LineChart, ReferenceLine, Tooltip } from 'recharts';
import {
  ACTIVE_DOT,
  CHART_MARGIN,
  chartColour,
  ChartFigure,
  ChartGrid,
  ChartHeadline,
  ChartKey,
  ChartTip,
  DayAxis,
  Donut,
  FillFade,
  FlowMark,
  GuideLine,
  GuideSwatch,
  LatestDot,
  LINE,
  needsOutline,
  niceTicks,
  Pills,
  seriesColour,
  Swatch,
  TIP,
  TradeMark,
  useFillId,
  ValueAxis,
  type MarkKind,
} from '../../charts/chartStyle';
import { Explain } from '../../components/Glossary';
import { Updating } from '../../components/Updating';
import { INK } from '../../lib/colours';
import { daysBetween, formatDate, formatRate, termLabel } from '../../lib/format';
import { formatCents, toCents, type Cents } from '../../lib/money';
import { supabase } from '../../lib/supabase';
import { useKid } from '../KidShell';
import { kidRpc, useKidView } from '../kidView';
import {
  visibleTabs,
  WORTH_RANGES,
  axisDollars,
  formatPrice,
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
import { gicsGrowing, TEXT as LEARN } from '../learn/learnText';
import '../learn/Learn.css';
import { fundLabel, optionName, unitPriceLine } from '../fundNames';
import '../home/Home.css';
import './Graphs.css';

// ---------------------------------------------------------------- data loading

/** Calls a read function (through parent_view when Dad is viewing); reloads when its arguments change. */
function useRpc<R>(fn: string, args: Record<string, unknown> | null) {
  const view = useKidView();
  const [state, setState] = useState<{ key: string; data: R | null; error: boolean }>({
    key: '',
    data: null,
    error: false,
  });
  const [tick, setTick] = useState(0);
  const key = args ? `${fn}|${JSON.stringify(args)}|${tick}` : '';
  useEffect(() => {
    if (!args) return;
    let alive = true;
    kidRpc<R>(view, fn, args).then(({ data, error }) => {
      if (alive) setState({ key, data: error ? null : (data as R), error: !!error });
    });
    return () => {
      alive = false;
    };
    // `key` covers fn and args.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [key]);
  const retry = useCallback(() => setTick((t) => t + 1), []);
  const current = state.key === key;
  return {
    data: current ? state.data : null,
    error: current && state.error,
    loading: !current,
    retry,
  };
}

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
  const asked = params.get('g') as GraphTab | null;
  // Stage 11: the tabs depend on her view and the learning switches.
  const tabs = visibleTabs(summary.viewMode, summary.features);
  const tab: GraphTab = asked && tabs.includes(asked) ? asked : 'worth';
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

  let body: ReactNode;
  if (summary.updating) body = <Updating updating>{null}</Updating>;
  else if (ranges.error || fundsError) body = <Failed retry={ranges.retry} />;
  else if (!accountId || !ranges.data || !funds)
    body = <p className="muted graph__loading">{T.LOADING}</p>;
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
        {tab === 'worth' && <WorthGraph base={base} />}
        {tab === 'growth' && <GrowthGraph base={base} />}
        {tab === 'money' && <MoneyGraph base={base} />}
        {tab === 'mix' && <MixGraph base={base} />}
        {tab === 'gics' && <LadderGraph base={base} />}
        {tab === 'funds' && <FundGraph base={base} />}
        {tab === 'whatif' && <WhatIfGraph base={base} />}
        {tab === 'markets' && <MarketsGraph base={base} />}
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
      <section
        className="card graph"
        role="tabpanel"
        id={`${id}-panel`}
        aria-labelledby={`${id}-tab-${tab}`}
      >
        <div className="graph__head">
          <h2 className="graph__title">{T.HEADING[tab]}</h2>
          <p className="muted">{T.WHAT[tab]}</p>
          <ul className="graph__terms" aria-label={T.WORDS}>
            {T.TERMS[tab].map((term) => (
              <li key={term}>
                {term}
                <Explain term={term} />
              </li>
            ))}
          </ul>
        </div>
        {body}
      </section>
    </div>
  );
}

// ---------------------------------------------------------------- shared pieces

function Failed({ retry }: { retry: () => void }) {
  return (
    <div className="graph__msg">
      <p>{T.LOAD_FAILED}</p>
      <button type="button" className="btn btn--soft" onClick={retry}>
        {T.TRY_AGAIN}
      </button>
    </div>
  );
}

/** Loading, failed or empty; otherwise the graph. */
function Loaded<R>({
  q,
  empty,
  children,
}: {
  q: { data: R | null; error: boolean; loading: boolean; retry: () => void };
  empty: (d: R) => boolean;
  children: (d: R) => ReactNode;
}) {
  if (q.error) return <Failed retry={q.retry} />;
  if (q.loading || q.data === null) return <p className="muted graph__loading">{T.LOADING}</p>;
  if (empty(q.data)) return <p className="graph__msg">{T.NOTHING_YET}</p>;
  return <>{children(q.data)}</>;
}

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
function TableToggle({ caption, children }: { caption: string; children: ReactNode }) {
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
          <table className="gtable">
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
function Figure({ label, children }: { label: string; children: React.ReactElement }) {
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

function WorthGraph({ base }: { base: Base }) {
  const [range, setRange] = useState<WorthRange>('3M');
  const q = useRpc<DailyBalance[]>('daily_balances', {
    p_account_id: base.accountId,
    p_from: worthFrom(base.ranges, range),
    p_to: base.ranges.today,
  });
  return (
    <>
      <div className="graph__controls">
        <RangeChoice ranges={WORTH_RANGES} value={range} onChange={setRange} />
      </div>
      <Loaded q={q} empty={(d) => d.every((r) => toCents(r.total_cents) === 0n)}>
        {(d) => {
          const { rows, shown } = worthRows(d, base.options);
          const last = rows[rows.length - 1];
          const data = rows.map((r) => ({ day: r.day, ...r.plot, flow: r.flow }));
          const ticks = niceTicks([0, ...rows.map((r) => r.plot.total)], 100);
          return (
            <>
              <Figure label={`${T.HEADING.worth}: ${formatCents(last.total)} today`}>
                <AreaChart data={data} margin={CHART_MARGIN}>
                  <ChartGrid />
                  <DayAxis days={data.map((r) => r.day)} format={(d) => formatDate(d, base.year)} />
                  <ValueAxis ticks={ticks} format={axisDollars} />
                  <Tooltip
                    {...TIP}
                    content={({ active, label }) => {
                      const r = rows.find((x) => x.day === label);
                      if (!active || !r) return null;
                      return (
                        <ChartTip
                          title={formatDate(r.day, base.year)}
                          lines={[
                            ...shown.map((o) => ({
                              name: o.name,
                              value: formatCents(r.values[o.key] ?? 0),
                              o,
                            })),
                            { name: T.COL_TOTAL, value: formatCents(r.total) },
                            ...(toCents(r.flow) !== 0n
                              ? [{ name: T.flowWords(r.flow), value: '' }]
                              : []),
                          ]}
                        />
                      );
                    }}
                  />
                  {shown.map((o) => (
                    <Area
                      key={o.key}
                      type="linear"
                      dataKey={o.key}
                      name={o.name}
                      stackId="worth"
                      stroke={chartColour(needsOutline(o.key) ? 'outline' : 'card')}
                      strokeWidth={needsOutline(o.key) ? 1.5 : 2}
                      fill={seriesColour(o.key, o.colour)}
                      fillOpacity={0.9}
                      isAnimationActive={false}
                    />
                  ))}
                  <Line
                    dataKey="total"
                    stroke="none"
                    legendType="none"
                    tooltipType="none"
                    isAnimationActive={false}
                    dot={flowDot((p) => (p as { flow: Cents }).flow, chartColour('ink'))}
                    activeDot={false}
                  />
                </AreaChart>
              </Figure>
              <Key
                items={shown.map((o) => ({
                  o,
                  kind: 'fill',
                  value: formatCents(last.values[o.key] ?? 0),
                }))}
              />
              <FlowKey />
              <TableToggle caption={T.HEADING.worth}>
                <Head
                  labels={[T.COL_DAY, ...shown.map((o) => o.name), T.COL_TOTAL, T.COL_IN_OUT]}
                />
                <tbody>
                  {[...rows].reverse().map((r) => (
                    <tr key={r.day}>
                      <Cells
                        cells={[
                          { label: T.COL_DAY, value: formatDate(r.day, base.year) },
                          ...shown.map((o) => ({
                            label: o.name,
                            value: formatCents(r.values[o.key] ?? 0),
                          })),
                          { label: T.COL_TOTAL, value: formatCents(r.total) },
                          {
                            label: T.COL_IN_OUT,
                            value:
                              toCents(r.flow) === 0n ? '—' : formatCents(r.flow, { sign: true }),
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

// ---------------------------------------------------------------- 2. Growth by option

function GrowthGraph({ base }: { base: Base }) {
  const [range, setRange] = useState<WorthRange>('3M');
  const [unit, setUnit] = useState<Unit>('pct');
  const q = useRpc<GrowthPoint[]>('growth_by_option', {
    p_account_id: base.accountId,
    p_from: worthFrom(base.ranges, range),
    p_to: base.ranges.today,
  });
  return (
    <>
      <div className="graph__controls">
        <RangeChoice ranges={WORTH_RANGES} value={range} onChange={setRange} />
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
              <Figure
                label={`${T.HEADING.growth}: ${shown.map((o) => `${o.name} ${show(last[o.key])}`).join(', ')}`}
              >
                <LineChart data={rows} margin={CHART_MARGIN}>
                  <ChartGrid />
                  <DayAxis days={rows.map((r) => r.day)} format={(d) => formatDate(d, base.year)} />
                  <ValueAxis
                    ticks={ticks}
                    format={(v) => (unit === 'pct' ? `${v}%` : axisDollars(v))}
                  />
                  <ReferenceLine y={0} stroke={chartColour('guide')} />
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
                      <Line
                        key="savings-outline"
                        dataKey={pick(o)}
                        {...LINE}
                        stroke={chartColour('outline')}
                        strokeWidth={4}
                        dot={false}
                        activeDot={false}
                        legendType="none"
                        tooltipType="none"
                      />
                    ))}
                  {shown.map((o) => (
                    <Line
                      key={o.key}
                      dataKey={pick(o)}
                      name={o.name}
                      {...LINE}
                      stroke={seriesColour(o.key, o.colour)}
                      strokeDasharray={o.dash || undefined}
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

// ---------------------------------------------------------------- 3. Money in vs money earned

const MONEY_IN: OptionInfo = {
  key: 'money_in',
  name: T.LINE_MONEY_IN,
  colour: INK.inkSoft,
  dash: '7 5',
};
const TOTAL_LINE: OptionInfo = { key: 'total', name: T.LINE_TOTAL, colour: '#5B3FD1', dash: '' };

function MoneyGraph({ base }: { base: Base }) {
  const fill = useFillId();
  const q = useRpc<MoneyInRow[]>('money_in_vs_earned', { p_account_id: base.accountId });
  return (
    <Loaded q={q} empty={(d) => d.length === 0}>
      {(d) => {
        const last = d[d.length - 1];
        const data = d.map((r) => ({
          day: r.day,
          money_in: plot(r.net_deposits_cents),
          total: plot(r.total_cents),
        }));
        const ticks = niceTicks([0, ...data.flatMap((r) => [r.money_in, r.total])], 100);
        const total = seriesColour(TOTAL_LINE.key, TOTAL_LINE.colour);
        return (
          <>
            <div className="earned">
              <p className="earned__label">{T.EARNED_LABEL}</p>
              <p className="earned__amount">{formatCents(last.earned_cents, { sign: true })}</p>
              <p className="graph__headline">{T.earnedNote(last.earned_cents)}</p>
            </div>
            <Figure label={`${T.HEADING.money}: ${T.earnedSentence(last.earned_cents)}`}>
              <ComposedChart data={data} margin={CHART_MARGIN}>
                <ChartGrid />
                <FillFade id={fill} colour={total} />
                <DayAxis days={data.map((r) => r.day)} format={(d) => formatDate(d, base.year)} />
                <ValueAxis ticks={ticks} format={axisDollars} />
                <Tooltip
                  {...TIP}
                  content={({ active, label }) => {
                    const r = d.find((x) => x.day === label);
                    if (!active || !r) return null;
                    return (
                      <ChartTip
                        title={formatDate(r.day, base.year)}
                        lines={[
                          { name: T.LINE_TOTAL, value: formatCents(r.total_cents), o: TOTAL_LINE },
                          {
                            name: T.LINE_MONEY_IN,
                            value: formatCents(r.net_deposits_cents),
                            o: MONEY_IN,
                          },
                          {
                            name: T.COL_EARNED,
                            value: formatCents(r.earned_cents, { sign: true }),
                          },
                        ]}
                      />
                    );
                  }}
                />
                <Area
                  dataKey="total"
                  name={T.LINE_TOTAL}
                  type="linear"
                  {...LINE}
                  stroke={total}
                  fill={`url(#${fill})`}
                  fillOpacity={1}
                  activeDot={ACTIVE_DOT}
                  dot={flowDot(() => undefined, total, { index: data.length - 1, colour: total })}
                />
                <Line
                  dataKey="money_in"
                  name={T.LINE_MONEY_IN}
                  type="stepAfter"
                  {...LINE}
                  stroke={seriesColour(MONEY_IN.key, MONEY_IN.colour)}
                  strokeDasharray={MONEY_IN.dash}
                  dot={false}
                  activeDot={ACTIVE_DOT}
                />
              </ComposedChart>
            </Figure>
            <Key
              items={[
                { o: TOTAL_LINE, kind: 'line', value: formatCents(last.total_cents) },
                { o: MONEY_IN, kind: 'line', value: formatCents(last.net_deposits_cents) },
              ]}
            />
            <TableToggle caption={T.HEADING.money}>
              <Head labels={[T.COL_DAY, T.LINE_MONEY_IN, T.LINE_TOTAL, T.COL_EARNED]} />
              <tbody>
                {[...d].reverse().map((r) => (
                  <tr key={r.day}>
                    <Cells
                      cells={[
                        { label: T.COL_DAY, value: formatDate(r.day, base.year) },
                        { label: T.LINE_MONEY_IN, value: formatCents(r.net_deposits_cents) },
                        { label: T.LINE_TOTAL, value: formatCents(r.total_cents) },
                        { label: T.COL_EARNED, value: formatCents(r.earned_cents, { sign: true }) },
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

// ---------------------------------------------------------------- 4. My mix today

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

// ---------------------------------------------------------------- 5. GIC ladder

function LadderGraph({ base }: { base: Base }) {
  const q = useRpc<LadderRow[]>('gic_ladder', { p_account_id: base.accountId });
  const { today, ladder_until: until } = base.ranges;
  if (q.data && q.data.length === 0) return <p className="graph__msg">{T.NO_GICS}</p>;
  return (
    <Loaded q={q} empty={() => false}>
      {(d) => (
        <>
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

// ---------------------------------------------------------------- 6. Stock fund detail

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

function FundGraph({ base }: { base: Base }) {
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
                value={formatPrice(rows[rows.length - 1].closeText)}
                change={c.change_pct === null ? '' : signedPct(c.change_pct)}
                way={T.sign(c.change_pct ?? 0)}
                note={T.OVER_TIME}
              />
              <Figure label={`${info.name}: ${T.fundChange(info.name, c.change_pct)}`}>
                <ComposedChart data={rows} margin={CHART_MARGIN}>
                  <FillFade id={fill} colour={colour} />
                  <ChartGrid />
                  <DayAxis days={rows.map((r) => r.day)} format={(d) => formatDate(d, base.year)} />
                  <ValueAxis
                    ticks={ticks}
                    format={(v) =>
                      unit === 'pct' ? `${v}%`.replace('-', '−') : `$${cents ? v.toFixed(2) : v}`
                    }
                  />
                  {unit === 'pct' && <ReferenceLine y={0} stroke={chartColour('guide')} />}
                  <Tooltip
                    {...TIP}
                    content={({ active, label }) => {
                      const r = rows.find((x) => x.day === label);
                      if (!active || !r) return null;
                      return (
                        <ChartTip
                          big={formatPrice(r.closeText)}
                          title={`${formatDate(r.day, base.year)} · ${signedPct(r.pctText)}`}
                          lines={[
                            ...[r.buy, r.sell]
                              .filter((t) => t)
                              .map((t) => ({ name: T.tradeWords(t!), value: '' })),
                            ...(r.move ? [{ name: bigDayText(r.move), value: '' }] : []),
                          ]}
                        />
                      );
                    }}
                  />
                  <Area
                    dataKey={value}
                    type="linear"
                    baseValue={floor}
                    stroke="none"
                    fill={`url(#${fill})`}
                    fillOpacity={1}
                    activeDot={false}
                    isAnimationActive={false}
                  />
                  {line !== null && (
                    <GuideLine
                      value={line}
                      label={T.paidEach(paid!.paid_cents)}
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

// ---------------------------------------------------------------- 7. What if? (stage 11)

interface WhatIf {
  on: boolean;
  none?: boolean;
  actual_cents: Cents;
  savings_cents: Cents;
  gic_cents: Cents;
  gics_growing: number;
  nasdaq_cents: Cents;
}

function WhatIfGraph({ base }: { base: Base }) {
  const { summary } = useKid();
  const q = useRpc<WhatIf>('kid_what_if', { p_account_id: base.accountId });
  const basic = summary.viewMode === 'basic';
  return (
    <Loaded q={q} empty={(d) => !d.on}>
      {(d) =>
        d.none ? (
          <p className="graph__msg">{LEARN.whatIfNone}</p>
        ) : (
          <div className="whatif">
            <ul className="whatif__list">
              {(
                [
                  [LEARN.whatIfYours, d.actual_cents, true, null],
                  [LEARN.whatIfSavings, d.savings_cents, false, null],
                  [LEARN.whatIfGics, d.gic_cents, false, gicsGrowing(Number(d.gics_growing))],
                  [LEARN.whatIfNasdaq, d.nasdaq_cents, false, null],
                ] as [string, Cents, boolean, string | null][]
              ).map(([name, cents, yours, note]) => (
                <li key={name} className={yours ? 'whatif__row whatif__row--yours' : 'whatif__row'}>
                  <span className="whatif__name">{name}</span>
                  <span className="whatif__amount">{formatCents(cents)}</span>
                  {note && <p className="whatif__note">{note}</p>}
                </li>
              ))}
            </ul>
            <p>{LEARN.whatIfClose}</p>
            {!basic && (
              <details className="whatif__how">
                <summary>{LEARN.whatIfHow}</summary>
                <ul>
                  {LEARN.whatIfHowLines.map((l) => (
                    <li key={l}>{l}</li>
                  ))}
                </ul>
              </details>
            )}
          </div>
        )
      }
    </Loaded>
  );
}

// ---------------------------------------------------------------- 8. Compare the markets (stage 11)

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

function MarketsGraph({ base }: { base: Base }) {
  const [range, setRange] = useState<MarketRange>('1Y');
  const q = useRpc<MarketCompare>('kid_market_compare', {
    p_account_id: base.accountId,
    p_range: range,
  });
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
            v === null ? '–' : `${Number(v) > 0 ? '+' : ''}${Number(v).toFixed(2)}%`;
          return (
            <>
              <Figure
                label={`${T.HEADING.markets}: ${d.funds.map((f) => `${f.name} ${pct(f.last_pct)}`).join(', ')}`}
              >
                <LineChart data={rows} margin={CHART_MARGIN}>
                  <ChartGrid />
                  <DayAxis
                    days={rows.map((r) => String(r.day))}
                    format={(x) => formatDate(x, base.year)}
                  />
                  <ValueAxis ticks={ticks} format={(v) => `${v}%`.replace('-', '−')} />
                  <ReferenceLine y={0} stroke={chartColour('guide')} />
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
                              o: { key: f.fund, colour: f.colour },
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
              <ul className="graph__legend">
                {d.funds.map((f) => (
                  <li key={f.fund}>
                    <span
                      className="dot"
                      style={{ background: seriesColour(f.fund, f.colour) }}
                      aria-hidden="true"
                    />
                    {f.name}: {pct(f.last_pct)}
                  </li>
                ))}
              </ul>
            </>
          );
        }}
      </Loaded>
    </>
  );
}

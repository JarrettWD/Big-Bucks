// Stage 7 part 2c against the LOCAL Supabase (demo data): the Graphs tab. Each
// graph's figures are checked against the database's own read functions. These
// only read, so they run with the layout checks, before any test changes the demo.
import { expect, test, type Locator, type Page } from '@playwright/test';
import { LocalDb } from '../scripts/timemachine/db.ts';
import { formatDate } from '../src/lib/format.ts';
import { formatCents } from '../src/lib/money.ts';
import { signedPct } from '../src/kid/graphs/graphData.ts';
import { optionName } from '../src/kid/fundNames.ts';
import { downMonth, kid, kidSignIn } from './helpers';
import { TEXT } from './layoutCheck';

const ROBIN = `(select account_id from public.profiles where username = 'demo_robin')`;

async function rows<T = Record<string, string>>(sql: string): Promise<T[]> {
  const db = await LocalDb.connect();
  try {
    return (await db.q(sql)) as T[];
  } finally {
    await db.close();
  }
}
const one = async <T = Record<string, string>>(sql: string) => (await rows<T>(sql))[0];

async function signIn(page: Page) {
  const robin = kid('Robin');
  await kidSignIn(page, robin.username, robin.pin);
  await expect(page.getByText('Hi, Robin!')).toBeVisible();
}
async function openTab(page: Page, name: string) {
  await page.getByRole('tab', { name }).click();
  await expect(page.getByRole('tab', { name })).toHaveAttribute('aria-selected', 'true');
}
/** One graph's card, by its heading (Total worth has two). */
const card = (page: Page, heading: string | RegExp) =>
  page.locator('section.graph').filter({ has: page.getByRole('heading', { name: heading }) });
async function showTable(where: Locator) {
  await where.getByRole('button', { name: 'Show as a table' }).click();
  await expect(where.locator('.gtable')).toBeVisible();
}
const today = async () => (await one<{ d: string }>(`select public.app_today()::text as d`)).d;
const year = async () => Number((await today()).slice(0, 4));

test('total worth over time: the last point is Home’s total, with ranges and a table', async ({
  page,
}) => {
  const { total } = await one<{ total: string }>(
    `select total_worth_cents::text as total from public.account_balances where account_id = ${ROBIN}`,
  );
  await signIn(page);
  await expect(page.locator('.hero__amount')).toHaveText(formatCents(total));

  await page.getByRole('link', { name: 'Graphs' }).click();
  await expect(page.getByRole('heading', { name: 'Total worth over time' })).toBeVisible();
  // Her worth next to what she put in, and the gap: the database's own figures (Dad, 2026-12-18).
  const m = await one<{ put_in: string; earned: string }>(
    `select net_deposits_cents::text as put_in, earned_cents::text as earned
       from public.money_in_vs_earned(${ROBIN}) order by day desc limit 1`,
  );
  expect(BigInt(m.earned), 'earned is worth minus put in').toBe(BigInt(total) - BigInt(m.put_in));
  await expect(page.locator('.ch-figures__value')).toHaveText([
    formatCents(total),
    formatCents(m.put_in),
    formatCents(m.earned, { sign: true }),
  ]);
  await expect(page.locator('.ch-gap')).toHaveCount(1);

  const worthCard = card(page, 'Total worth over time');
  for (const [range, label] of [
    ['1M', '1 month'],
    ['All', 'All of it'],
  ] as const) {
    await page.getByRole('button', { name: label }).click();
    await expect(page.getByRole('button', { name: label })).toHaveAttribute('aria-pressed', 'true');
    const from = (
      await one<{ d: string }>(
        `select public.graph_ranges(${ROBIN}) -> 'worth' ->> '${range}' as d`,
      )
    ).d;
    const days = await rows<{ day: string; total: string; flow: string }>(
      `select balance_date::text as day, total_cents::text as total, net_flow_cents::text as flow
         from public.daily_balances(${ROBIN}, '${from}', public.app_today()) order by balance_date desc`,
    );
    if (!(await worthCard.locator('.gtable').isVisible())) await showTable(worthCard);
    const trs = worthCard.locator('.gtable tbody tr');
    await expect(trs).toHaveCount(days.length);
    // Every day shown: earned = worth − put in, to the cent.
    const cents = (t: string) => BigInt(t.replace(/[$,.+]/g, '').replace('−', '-'));
    const col = (name: string) =>
      worthCard.locator(`.gtable td[data-label="${name}"]`).allTextContents();
    const [worth, putIn, earned] = [
      await col('Total'),
      await col('You put in'),
      await col('Earned'),
    ];
    expect(worth.length).toBe(days.length);
    for (const [i, w] of worth.entries())
      expect(cents(earned[i]), `day ${i}`).toBe(cents(w) - cents(putIn[i]));
    // Newest first: today's total is Home's total.
    await expect(trs.first().locator('td[data-label="Total"]')).toHaveText(formatCents(total));
    await expect(trs.last().locator('th')).toHaveText(
      formatDate(days[days.length - 1].day, await year()),
    );
    // A day money came in shows it, so it isn't mistaken for growth.
    const flowDay = days.find((d) => d.flow !== '0');
    if (flowDay) {
      const i = days.indexOf(flowDay);
      await expect(trs.nth(i).locator('td[data-label="Money in or out"]')).toHaveText(
        formatCents(flowDay.flow, { sign: true }),
      );
    }
  }
});

const worthTab = async (page: Page) => {
  await page.goto('./kid/graphs');
  await expect(
    card(page, 'Total worth over time').locator('.ch-gap, .ch-gap-below').first(),
  ).toBeVisible();
};

test('Worth | Earned: Earned starts at $0, a deposit doesn’t move it, and the figures stay put', async ({
  page,
}) => {
  const days = await rows<{ day: string; earned: string; flow: string }>(
    `select b.balance_date::text as day, m.earned_cents::text as earned, b.net_flow_cents::text as flow
       from public.daily_balances(${ROBIN}, (public.graph_ranges(${ROBIN}) -> 'worth' ->> 'All')::date,
              public.app_today()) b
       join public.money_in_vs_earned(${ROBIN}) m on m.day = b.balance_date order by 1`,
  );
  expect(days[0].earned, 'her first day').toBe('0');
  await signIn(page);
  await worthTab(page);
  const worth = card(page, 'Total worth over time');
  const figures = await worth.locator('.ch-figures').textContent();
  await page.getByRole('button', { name: 'All of it' }).click();
  await expect(worth.getByRole('button', { name: 'Worth', exact: true })).toHaveAttribute(
    'aria-pressed',
    'true',
  );
  await worth.getByRole('button', { name: 'Earned', exact: true }).click();
  await expect(worth.locator('.ch-gap')).toHaveCount(0);
  await expect(worth.getByText(/^Only what your money earned\./)).toBeVisible();
  expect(await worth.locator('.ch-figures').textContent()).toBe(figures);

  // The drawn line, point by point: the database's earned, measured from the zero line.
  const drawn = await worth
    .locator('svg.recharts-surface')
    .first()
    .evaluate((svg) => ({
      zero: Number(svg.querySelector('.ch-zero')!.getAttribute('y1')),
      ys: svg
        .querySelector('.ch-earned__line')!
        .getAttribute('d')!
        .slice(1)
        .split('L')
        .map((p) => Number(p.split(',')[1])),
    }));
  expect(drawn.ys).toHaveLength(days.length);
  expect(drawn.ys[0], 'starts on the zero line').toBeCloseTo(drawn.zero, 3);
  const top = days.reduce(
    (a, d, i) => (Math.abs(Number(d.earned)) > Math.abs(Number(days[a].earned)) ? i : a),
    0,
  );
  const perCent = (drawn.zero - drawn.ys[top]) / Number(days[top].earned);
  expect(perCent).toBeGreaterThan(0);
  for (const [i, d] of days.entries())
    expect(drawn.ys[i], d.day).toBeCloseTo(drawn.zero - Number(d.earned) * perCent, 2);
  expect(
    days.slice(1).some((d) => Number(d.flow) !== 0),
    'money moved later on',
  ).toBe(true);

  // A shorter time starts wherever she already was, and says so.
  await page.getByRole('button', { name: '1 month' }).click();
  const { day, earned } = await one<{ day: string; earned: string }>(
    `select day::text as day, earned_cents::text as earned from public.money_in_vs_earned(${ROBIN})
      where day = (public.graph_ranges(${ROBIN}) -> 'worth' ->> '1M')::date`,
  );
  expect(BigInt(earned), 'the demo is ahead a month ago').toBeGreaterThan(0n);
  await expect(
    worth.getByText(
      `It starts at ${formatCents(earned, { sign: true })} because that’s what your money had already earned by ${formatDate(day, await year())}. Pick All to see it from $0.`,
    ),
  ).toBeVisible();
  await expect(worth.getByRole('button', { name: 'Earned', exact: true })).toHaveAttribute(
    'aria-pressed',
    'true',
  );
  await worth.getByRole('button', { name: 'Worth', exact: true }).click();
  await expect(worth.locator('.ch-gap')).toHaveCount(1);
});

test('ahead: the cheer sits under what her money earned; "You put in" is the ? word', async ({
  page,
}) => {
  await signIn(page);
  await worthTab(page);
  const worth = card(page, 'Total worth over time');
  await expect(worth.locator('.ch-figures > div').last()).toContainText(
    'That’s what your money has made for you. 🎉',
  );
  await expect(worth.getByText('Below what you put in')).toHaveCount(0);
  await expect(worth.getByText('Net deposits')).toHaveCount(0);
  await worth.getByRole('button', { name: 'What does "You put in" mean?' }).click();
  await expect(page.getByRole('dialog').getByRole('heading')).toHaveText('You put in');
});

test('a down month: grey below what she put in, named in the key, and no cheer', async ({
  page,
}) => {
  await signIn(page);
  await downMonth(page);
  await worthTab(page);
  const worth = card(page, 'Total worth over time');
  const below = worth.locator('.ch-gap-below');
  await expect(below).toHaveCount(1);
  await expect(worth.locator('.ch-key')).toContainText('Below what you put in');
  await expect(worth.locator('.ch-key')).toContainText('Your money earned');
  const fills = await worth
    .locator('svg.recharts-surface')
    .first()
    .evaluate((svg) => [
      svg.querySelector('.ch-gap')!.getAttribute('fill'),
      svg.querySelector('.ch-gap-below')!.getAttribute('fill'),
    ]);
  expect(fills[1]).toMatch(/^url\(#/); // hatched
  expect(fills[0]).not.toBe(fills[1]);
  await expect(worth.getByText(/That’s what your money has made/)).toHaveCount(0);
  await expect(worth.getByText(/^Right now your total worth is less than/)).toBeVisible();
  // Earned: under the zero line, in the same purple.
  await worth.getByRole('button', { name: 'Earned', exact: true }).click();
  const line = worth.locator('.ch-earned__line');
  await expect(line).toHaveCSS('stroke', 'rgb(91, 63, 209)');
  const under = await line.evaluate((p) => {
    const zero = Number(p.closest('svg')!.querySelector('.ch-zero')!.getAttribute('y1'));
    return Number(p.getAttribute('d')!.split(',').pop()) > zero;
  });
  expect(under, 'the latest day is under the zero line').toBe(true);
});

test('how each option grew: time-weighted %, the $ / % switch, and the shared time buttons', async ({
  page,
}) => {
  const from = (
    await one<{ d: string }>(`select public.graph_ranges(${ROBIN}) -> 'worth' ->> '3M' as d`)
  ).d;
  const last = await rows<{ option: string; pct: string; earned: string }>(
    `select option, growth_pct::text as pct, earned_cents::text as earned
       from public.growth_by_option(${ROBIN}, '${from}', public.app_today()) where day = public.app_today()`,
  );
  const names: Record<string, string> = {
    savings: 'Savings',
    gic: 'GICs',
    dow: 'Dow Jones fund (DIA)',
    nasdaq100: 'Nasdaq-100 fund (QQQ)',
    tsx: 'TSX fund (XIC)',
  };
  expect(last.length, 'Robin has several options').toBeGreaterThan(2);

  await signIn(page);
  await page.goto('./kid/graphs');
  const grew = card(page, 'How each option grew');
  await expect(grew).toBeVisible();
  await expect(grew.getByRole('button', { name: 'What does "Growth" mean?' })).toBeVisible();
  await expect(grew.getByRole('button', { name: 'What does "Risk" mean?' })).toBeVisible();
  await expect(grew.getByText(/^Savings interest arrives on the 1st/)).toBeVisible();
  await expect(grew.getByText(/^Savings grows slow and steady/)).toBeVisible();
  await expect(grew.getByRole('button', { name: 'Percent' })).toHaveAttribute(
    'aria-pressed',
    'true',
  );
  for (const p of last)
    await expect(grew.locator('.key__item', { hasText: names[p.option] })).toContainText(
      signedPct(p.pct),
    );

  await grew.getByRole('button', { name: 'Dollars' }).click();
  for (const p of last)
    await expect(grew.locator('.key__item', { hasText: names[p.option] })).toContainText(
      formatCents(p.earned, { sign: true }),
    );
  await showTable(grew);
  const first = grew.locator('.gtable tbody tr').first();
  for (const p of last)
    await expect(first.locator(`td[data-label="${names[p.option]}"]`)).toHaveText(
      formatCents(p.earned, { sign: true }),
    );
  // One set of time buttons moves both cards, and the second says which time it shows.
  await expect(page.getByRole('group', { name: 'Time range' })).toHaveCount(1);
  for (const [range, label] of [
    ['1M', '1 month'],
    ['All', 'All of it'],
  ] as const) {
    await page.getByRole('button', { name: label }).click();
    const r = await rows<{ option: string; pct: string; day: string }>(
      `with g as (select * from public.growth_by_option(${ROBIN},
             (public.graph_ranges(${ROBIN}) -> 'worth' ->> '${range}')::date, public.app_today()))
         select option, growth_pct::text as pct, (select min(day)::text from g) as day
           from g where day = public.app_today()`,
    );
    await expect(grew.locator('.graph__since')).toHaveText(
      `Since ${formatDate(r[0].day, await year())}, the same time as the graph above.`,
    );
    await grew.getByRole('button', { name: 'Percent' }).click();
    for (const p of r)
      await expect(grew.locator('.key__item', { hasText: names[p.option] })).toContainText(
        signedPct(p.pct),
      );
  }
});

test('my mix and the GIC ladder match the database', async ({ page }) => {
  const mix = await rows<{ option: string; name: string; mix_pct: number; value: string }>(
    `select option, name, mix_pct, value_cents::text as value from public.my_mix(${ROBIN})`,
  );
  const ladder = await rows<{ maturity: string; ready: boolean; at: string }>(
    `select maturity_date::text as maturity, ready, at_maturity_cents::text as at from public.gic_ladder(${ROBIN})`,
  );
  const y = await year();

  await signIn(page);
  await page.goto('./kid/graphs');
  await openTab(page, 'Mix');
  expect(mix.reduce((s, m) => s + m.mix_pct, 0)).toBe(100);
  const items = page.locator('.key--mix .key__item');
  await expect(items).toHaveCount(mix.length);
  for (const [i, m] of mix.entries()) {
    await expect(items.nth(i)).toContainText(`${optionName(m.option, m.name)} ${m.mix_pct}%`);
    await expect(items.nth(i)).toContainText(formatCents(m.value));
  }

  await openTab(page, 'GICs');
  const bars = page.locator('.ladder__row');
  await expect(bars).toHaveCount(ladder.length);
  for (const [i, g] of ladder.entries())
    await expect(bars.nth(i).locator('.ladder__ready')).toHaveText(
      g.ready
        ? `Ready now: ${formatCents(g.at)}`
        : `Ready ${formatDate(g.maturity, y)}: ${formatCents(g.at)}`,
    );
});

test('stock fund detail: her buys and sells, the big market days, and $ / %', async ({ page }) => {
  const from = (
    await one<{ d: string }>(`select public.graph_ranges(${ROBIN}) -> 'fund' ->> '3M' as d`)
  ).d;
  const chart = (
    await one<{
      c: {
        trades: { d: string }[];
        big_days: { d: string; pct: number }[];
        closes: { pct: number }[];
      };
    }>(`select public.fund_chart(${ROBIN}, 'nasdaq100', '${from}') as c`)
  ).c;
  expect(chart.big_days.length, 'the demo has a Nasdaq-100 big market day').toBeGreaterThan(0);
  const y = await year();

  await signIn(page);
  await page.goto('./kid/graphs?g=funds');
  await page.getByRole('button', { name: 'Nasdaq-100' }).click();
  await expect(page.getByRole('button', { name: 'Nasdaq-100' })).toHaveAttribute(
    'aria-pressed',
    'true',
  );
  // Big market days (block 2, S1): one general note, then one line per day with its move.
  await expect(page.getByText(/^Markets have big days in both directions/)).toBeVisible();
  await expect(page.locator('.bigdays-list li')).toHaveCount(chart.big_days.length);
  const b = chart.big_days[0];
  await expect(page.locator('.bigdays-list li').first()).toHaveText(
    `${formatDate(b.d, y)} · ${b.pct < 0 ? '▼ down' : '▲ up'} ${Math.abs(b.pct).toFixed(1)}%`,
  );
  // Her trades are listed (and marked on the line).
  for (const t of chart.trades)
    await expect(
      page.locator('.graph__list li', { hasText: formatDate(t.d, y) }).first(),
    ).toBeVisible();

  await showTable(card(page, 'Stock fund detail'));
  await page.getByRole('button', { name: 'Percent' }).click();
  await expect(
    page.locator('.gtable tbody tr').first().locator('td[data-label="Change"]'),
  ).toHaveText(signedPct(chart.closes[chart.closes.length - 1].pct));
  // The fund's change and her money's change, labelled apart (3M, the default range).
  const range = chart as unknown as { range_growth_pct: number; range_earned_cents: number };
  await expect(
    page.locator('.figures__row', { hasText: 'The fund’s change while you had it' }),
  ).toContainText(signedPct(range.range_growth_pct));
  await expect(page.locator('.figures__row', { hasText: 'Your money’s change' })).toContainText(
    formatCents(range.range_earned_cents, { sign: true }),
  );
  // "Since your first buy" is offered for a fund she has bought, with what she paid.
  await page.getByRole('button', { name: 'Since your first buy' }).click();
  await expect(page.locator('.figures__row', { hasText: 'You paid' })).toBeVisible();
});

test('the tabs work from the keyboard', async ({ page }) => {
  await signIn(page);
  await page.goto('./kid/graphs');
  await page.getByRole('tab', { name: 'Total worth' }).focus();
  await page.keyboard.press('ArrowRight');
  await expect(page.getByRole('tab', { name: 'Mix' })).toBeFocused();
  await expect(page.getByRole('tab', { name: 'Mix' })).toHaveAttribute('aria-selected', 'true');
  await page.keyboard.press('End');
  await expect(page.getByRole('tab', { name: 'Funds' })).toHaveAttribute('aria-selected', 'true');
  await expect(page.getByRole('tabpanel')).toContainText('Stock fund detail');
});

// One row of four tabs, down to a 360px phone with large text, in the app's font and a wide one.
for (const text of TEXT)
  test(`the four tabs stay on one row at 360px, ${text.name} text`, async ({ page }) => {
    await page.setViewportSize({ width: 360, height: 780 });
    await signIn(page);
    await page.goto('./kid/graphs');
    await expect(page.getByRole('tab')).toHaveText(['Total worth', 'Mix', 'GICs', 'Funds']);
    for (const font of [
      '',
      `:root { --bb-font-heading: Verdana, 'DejaVu Sans', sans-serif !important; }`,
    ]) {
      await page.addStyleTag({
        content: `html { font-size: ${text.scale * 100}% !important; } ${font}`,
      });
      const tabs = await page.getByRole('tab').evaluateAll((els) =>
        els.map((e) => {
          const r = e.getBoundingClientRect();
          const t = e.firstChild!;
          const lines = (from: number, to: number) => {
            const range = document.createRange();
            range.setStart(t, from);
            range.setEnd(t, to);
            return new Set([...range.getClientRects()].map((x) => Math.round(x.top))).size;
          };
          return {
            name: t.textContent!,
            top: Math.round(r.top),
            left: r.left,
            right: r.right,
            height: r.height,
            width: r.width,
            lines: lines(0, t.textContent!.length),
            split: [...t.textContent!.matchAll(/\S+/g)].some(
              (m) => lines(m.index, m.index + m[0].length) > 1,
            ),
            over: e.scrollWidth > e.clientWidth,
          };
        }),
      );
      expect(new Set(tabs.map((t) => t.top)).size, 'one row').toBe(1);
      for (const [i, t] of tabs.entries()) {
        expect(t.split || t.over, `${t.name}: no word split or cut off`).toBe(false);
        expect(Math.min(t.height, t.width), `${t.name}: big enough to tap`).toBeGreaterThanOrEqual(
          44,
        );
        expect(t.left).toBeGreaterThanOrEqual(i ? tabs[i - 1].right : 0);
        expect(t.right).toBeLessThanOrEqual(360);
        if (!font) expect(t.lines, `${t.name}: on one line`).toBe(1);
      }
    }
    await page.screenshot({ path: `test-results/layout/graph-tabs-${text.name}.png` });
  });

test('old links to Growth and Money in open Total worth', async ({ page }) => {
  await signIn(page);
  for (const g of ['growth', 'money']) {
    await page.goto(`./kid/graphs?g=${g}`);
    await expect(page).toHaveURL(/\/kid\/graphs$/);
    await expect(page.getByRole('tab', { name: 'Total worth' })).toHaveAttribute(
      'aria-selected',
      'true',
    );
    await expect(card(page, 'Total worth over time')).toBeVisible();
  }
  // Markets moved to Funds. Its switch is off for her, so there's no card, and no gap in the page.
  await page.goto('./kid/graphs?g=markets');
  await expect(page.getByRole('tab', { name: 'Funds' })).toHaveAttribute('aria-selected', 'true');
  await expect(card(page, 'Stock fund detail')).toBeVisible();
  await expect(page.getByRole('heading', { name: /^Compare the markets/ })).toHaveCount(0);
});

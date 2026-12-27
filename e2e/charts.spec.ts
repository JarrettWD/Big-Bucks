// The charts' look (src/charts/chartStyle.tsx) against the LOCAL Supabase (demo data): every
// label stays on its chart and clear of the others, the price line never crosses the "You paid"
// label, each thing keeps its colour, and the figures are the database's. Read-only, so it runs
// with the layout checks.
import { expect, test, type Page } from '@playwright/test';
import { LocalDb } from '../scripts/timemachine/db.ts';
import { formatCents } from '../src/lib/money.ts';
import { formatPrice, priceToCent, signedPct } from '../src/kid/graphs/graphData.ts';
import { downMonth, kid, kidSignIn } from './helpers';
import { check, SIZES, TEXT } from './layoutCheck';

const ROBIN = `(select account_id from public.profiles where username = 'demo_robin')`;
async function one<T>(sql: string): Promise<T> {
  const db = await LocalDb.connect();
  try {
    return ((await db.q(sql)) as T[])[0];
  } finally {
    await db.close();
  }
}
async function signIn(page: Page) {
  const robin = kid('Robin');
  await kidSignIn(page, robin.username, robin.pin);
  await expect(page.getByText('Hi, Robin!')).toBeVisible();
}

/** What's wrong inside each chart: words off the edge, on top of each other, or under the line. */
async function chartProblems(page: Page): Promise<string[]> {
  return page.evaluate(() => {
    const out: string[] = [];
    const figures = [...document.querySelectorAll('.ch-figure')];
    if (figures.length === 0) out.push('no chart to check');
    // No amount or word in a table is split over two lines.
    for (const cell of document.querySelectorAll('.gtable th, .gtable td')) {
      const text = cell.firstChild;
      // (As cards, the header row is only there for screen readers.)
      if (
        text?.nodeType !== 3 ||
        getComputedStyle(cell.closest('tr')!.parentElement!).position === 'absolute'
      )
        continue;
      for (const m of text.textContent!.matchAll(/\S+/g)) {
        const range = document.createRange();
        range.setStart(text, m.index);
        range.setEnd(text, m.index + m[0].length);
        if (new Set([...range.getClientRects()].map((r) => Math.round(r.top))).size > 1)
          out.push(`"${m[0]}" is split in the table`);
      }
    }
    for (const f of figures) {
      const svg = f.querySelector('svg.recharts-surface');
      if (!svg) {
        out.push('no drawing');
        continue;
      }
      const box = svg.getBoundingClientRect();
      const words = [...svg.querySelectorAll('text')].map((t) => ({
        what: t.textContent ?? '',
        paid: t.classList.contains('ch-label--paid'),
        r: t.getBoundingClientRect(),
      }));
      for (const w of words)
        if (
          w.r.left < box.left - 1 ||
          w.r.right > box.right + 1 ||
          w.r.top < box.top - 1 ||
          w.r.bottom > box.bottom + 1
        )
          out.push(`"${w.what}" is cut off`);
      for (const m of svg.querySelectorAll('.ch-mark, .ch-latest')) {
        const r = m.getBoundingClientRect();
        if (r.left < box.left - 1 || r.right > box.right + 1 || r.top < box.top - 1)
          out.push('a mark is cut off');
      }
      words.forEach((a, i) =>
        words.slice(i + 1).forEach((b) => {
          if (
            a.r.left < b.r.right - 1 &&
            b.r.left < a.r.right - 1 &&
            a.r.top < b.r.bottom - 2 &&
            b.r.top < a.r.bottom - 2
          )
            out.push(`"${a.what}" is on top of "${b.what}"`);
        }),
      );
      // Walk along the price line and look for a point inside the "You paid" label.
      const paid = words.find((w) => w.paid);
      const line = svg.querySelector<SVGPathElement>('path.recharts-line-curve');
      if (paid && line) {
        const m = line.getScreenCTM()!;
        for (let d = 0; d <= line.getTotalLength(); d += 1) {
          const p = line.getPointAtLength(d).matrixTransform(m);
          if (
            p.x > paid.r.left &&
            p.x < paid.r.right &&
            p.y > paid.r.top + 1 &&
            p.y < paid.r.bottom - 1
          ) {
            out.push('the price line crosses "You paid"');
            break;
          }
        }
      }
    }
    return out;
  });
}

for (const size of SIZES)
  test(`charts: words stay put at ${size.name}, normal and large text`, async ({ page }) => {
    test.setTimeout(120_000);
    await page.setViewportSize({ width: size.width, height: size.height });
    await signIn(page);
    for (const text of TEXT) {
      const look = async (name: string) => {
        await expect(page.locator('.ch-figure svg.recharts-surface').first()).toBeVisible();
        await check(page, `charts-${name}-${size.name}-${text.name}`, text.scale);
        expect(await chartProblems(page), `${name}, ${text.name}`).toEqual([]);
      };
      for (const g of ['worth', 'mix']) {
        await page.goto(`./kid/graphs?g=${g}`);
        await expect(page.locator('.ch-figure svg').first()).toBeVisible();
        await look(g);
      }
      await page.goto('./kid/graphs?g=worth');
      await page.getByRole('button', { name: '1 year' }).click();
      await look('worth-1y');
      await page.getByRole('button', { name: '1 month' }).click();
      await look('worth-1m');
      await page.getByRole('button', { name: 'Show as a table' }).first().click();
      await look('worth-table');
      for (const range of ['1 month', '3 months', 'All of it']) {
        await page.goto('./kid/graphs?g=worth');
        await page.getByRole('button', { name: range }).click();
        await page.getByRole('button', { name: 'Earned', exact: true }).click();
        await expect(page.locator('.ch-earned__line')).toHaveCount(1);
        await look(`earned-${range}`.replace(/ /g, '-'));
      }
      await downMonth(page);
      await page.goto('./kid/graphs?g=worth');
      await expect(page.locator('.ch-gap-below')).toHaveCount(1);
      await look('worth-down');
      await page.getByRole('button', { name: 'Earned', exact: true }).click();
      await look('earned-down');
      await page.unrouteAll({ behavior: 'wait' });
      await page.goto('./kid/graphs?g=funds');
      for (const fund of ['Dow Jones', 'Nasdaq-100', 'TSX']) {
        await page.locator('.ch-pill', { hasText: fund }).click();
        for (const range of ['1 month', '3 months', '6 months', 'Since your first buy']) {
          const button = page.getByRole('button', { name: range });
          if (!(await button.isVisible())) continue;
          await button.click();
          await expect(page.locator('.ch-head__value')).toBeVisible();
          await look(`fund-${fund}-${range}`.replace(/ /g, '-'));
        }
      }
    }
  });

test('a fund: the latest price big, its change, and what she paid per unit', async ({ page }) => {
  await signIn(page);
  await page.goto('./kid/graphs?g=funds');
  for (const [name, id] of [
    ['Dow Jones', 'dow'],
    ['Nasdaq-100', 'nasdaq100'],
    ['TSX', 'tsx'],
  ]) {
    const { c, paid } = await one<{
      c: { closes: { c: number; pct: number }[]; change_pct: number };
      paid: { paid_cents: number } | null;
    }>(`select public.fund_chart(${ROBIN}, '${id}',
          (public.graph_ranges(${ROBIN}) -> 'fund' ->> '3M')::date) as c,
        public.kid_fund_paid(${ROBIN}, '${id}') as paid`);
    await page.locator('.ch-pill', { hasText: name }).click();
    await expect(page.locator('.ch-head__value')).toHaveText(
      priceToCent(c.closes[c.closes.length - 1].c),
    );
    await expect(page.locator('.ch-head__change')).toContainText(signedPct(c.change_pct));
    const label = page.locator('.ch-label--paid');
    if (paid) await expect(label).toHaveText(`You paid ${formatCents(paid.paid_cents)} a unit`);
    else await expect(label).toHaveCount(0);
    // Every decimal is still in the table.
    await page.getByRole('button', { name: 'Show as a table' }).click();
    await expect(
      page.locator('.gtable tbody tr').first().locator('td[data-label="Unit price"]'),
    ).toHaveText(formatPrice(c.closes[c.closes.length - 1].c));
    await page.getByRole('button', { name: 'Hide the table' }).click();
    // It's a price, so it isn't drawn on the percent chart.
    await page.getByRole('button', { name: 'Percent' }).click();
    await expect(label).toHaveCount(0);
    await page.getByRole('button', { name: 'Dollars' }).click();
  }
});

test('on a wide screen "You paid" sits at the right end of its own line', async ({ page }) => {
  await page.setViewportSize({ width: 1280, height: 900 });
  await signIn(page);
  await page.goto('./kid/graphs?g=funds');
  for (const name of ['Dow Jones', 'Nasdaq-100', 'TSX']) {
    await page.locator('.ch-pill', { hasText: name }).click();
    await expect(page.locator('.ch-label--paid')).toBeVisible();
    await expect
      .poll(async () => {
        const label = (await page.locator('.ch-label--paid').boundingBox())!;
        const line = (await page.locator('.ch-guide').boundingBox())!;
        return (
          label.x - (line.x + line.width) > 0 &&
          label.x - (line.x + line.width) < 20 &&
          Math.abs(label.y + label.height / 2 - line.y) < 4
        );
      }, name)
      .toBe(true);
  }
});

test('if what she paid can’t load, the chart still shows, without the line', async ({ page }) => {
  await page.route('**/rest/v1/rpc/kid_fund_paid', (r) => r.fulfill({ status: 500, body: '{}' }));
  await signIn(page);
  await page.goto('./kid/graphs?g=funds');
  await expect(page.locator('.ch-head__value')).toBeVisible();
  await expect(page.locator('.recharts-line-curve')).toHaveCount(1);
  await expect(page.locator('.ch-label--paid')).toHaveCount(0);
});

test('each thing keeps its colour in every range and on every chart', async ({ page }) => {
  await signIn(page);
  await page.goto('./kid/graphs');
  const colours = () =>
    page.evaluate(() =>
      Object.fromEntries(
        [...document.querySelectorAll('section.graph:last-child .key .key__item')].map((li) => [
          li.querySelector('.ch-key__name')!.textContent,
          getComputedStyle(li.querySelector('svg > :last-child')!).stroke,
        ]),
      ),
    );
  const seen: Record<string, string> = {};
  for (const range of ['1 month', '3 months', '1 year', 'All of it']) {
    await page.getByRole('button', { name: range }).click();
    await expect(page.locator('section.graph:last-child .key__item').first()).toBeVisible();
    for (const [name, colour] of Object.entries(await colours())) {
      expect(colour, `${name}, ${range}`).toBe(seen[name] ?? colour);
      seen[name] = colour;
    }
  }
  expect(new Set(Object.values(seen)).size, 'no two the same').toBe(Object.keys(seen).length);
  await page.goto('./kid/graphs?g=mix');
  const rows = page.locator('.ch-legend__row');
  await expect(rows.first()).toBeVisible();
  for (const row of await rows.all()) {
    const name = (await row.locator('.ch-legend__name').textContent())!;
    const dot = await row
      .locator('.ch-legend__dot')
      .evaluate((e) => getComputedStyle(e).backgroundColor);
    expect(dot, name).toBe(seen[name]);
  }
});

test('the donut: tapping a row shows it in the middle and dims the rest', async ({ page }) => {
  await signIn(page);
  await page.goto('./kid/graphs?g=mix');
  const rows = page.locator('.ch-legend__row');
  await expect(page.locator('.ch-donut__mid')).toContainText('Total');
  await rows.nth(1).click();
  const name = (await rows.nth(1).locator('.ch-legend__name').textContent())!;
  const money = (await rows.nth(1).locator('.ch-legend__money').textContent())!;
  await expect(page.locator('.ch-donut__mid')).toHaveText(`${name}${money}`);
  await expect(rows.first()).toHaveCSS('opacity', '0.35');
  await expect(rows.nth(1)).toHaveCSS('opacity', '1');
});

test('tapping a chart shows that day at the top, in a dark box', async ({ page }) => {
  await signIn(page);
  await page.goto('./kid/graphs?g=funds');
  const chart = page.locator('.ch-figure');
  await expect(page.locator('.recharts-line-curve')).toBeVisible();
  await chart.scrollIntoViewIfNeeded();
  const b = (await chart.boundingBox())!;
  await page.touchscreen.tap(b.x + b.width / 3, b.y + b.height / 2);
  await expect(page.locator('.ch-tip')).toBeVisible();
  await expect(page.locator('.ch-tip__big')).toHaveText(/^\$[\d,]+\.\d\d$/);
  const t = (await page.locator('.ch-tip').boundingBox())!;
  expect(t.y - b.y).toBeLessThan(6);
  await expect(page.locator('.ch-tip')).toHaveCSS('background-color', 'rgb(31, 22, 64)');
  // No browser outline where she tapped, on the shape or beside it (it drew a black box).
  const outline = () =>
    page.evaluate(() => {
      const e = document.activeElement!;
      const c = getComputedStyle(e);
      return e.closest('.ch-figure') ? `${c.outlineStyle} ${c.outlineColor}` : 'not in the chart';
    });
  expect(await outline()).toMatch(/^none|^not in/);
  await page.touchscreen.tap(b.x + b.width * 0.5, b.y + 8);
  expect(await outline()).toMatch(/^none|^not in/);
  // From the keyboard there's a clear gold one.
  await page.locator('.ch-pill').last().focus();
  await page.keyboard.press('Tab'); // the fund's ?
  await page.keyboard.press('Tab');
  expect(await outline()).toBe('solid rgb(255, 209, 102)');
});

test('total worth: a tap says what it’s worth, what went in, what it earned, and where it is', async ({
  page,
}) => {
  await page.setViewportSize({ width: 360, height: 780 });
  await signIn(page);
  for (const text of TEXT) {
    await page.goto('./kid/graphs?g=worth');
    await page.addStyleTag({ content: `html { font-size: ${text.scale * 100}% !important; }` });
    await expect(page.locator('.ch-gap')).toHaveCount(1);
    const chart = page.locator('.ch-figure').first();
    await chart.scrollIntoViewIfNeeded();
    const b = (await chart.boundingBox())!;
    await page.touchscreen.tap(b.x + b.width * 0.8, b.y + b.height / 2);
    const tip = page.locator('.ch-tip');
    await expect(tip.locator('.ch-tip__line')).toHaveText([
      /^Total worth \$/,
      /^You put in \$/,
      /^Your money earned [+−]?\$/,
      /^Savings \$/,
      /^GICs \$/,
      /^Funds \$/,
    ]);
    const t = (await tip.boundingBox())!;
    expect(t.x, text.name).toBeGreaterThanOrEqual(0);
    expect(t.x + t.width, text.name).toBeLessThanOrEqual(360);
    expect(t.y + t.height, `${text.name}: inside the chart`).toBeLessThanOrEqual(b.y + b.height);
    await page.screenshot({ path: `test-results/layout/worth-tapped-${text.name}.png` });
  }
});

// The hardest type on the smallest phone (2026-12-19): dates from last year used to land on top of
// each other ("Nov 23, 2026" on "Dec 10, 2026"). Kept from a one-time sweep of every dated chart at
// all six sizes.
test('150% text with extra letter spacing: no date or "You paid" touches another word', async ({
  page,
}) => {
  await page.setViewportSize({ width: 360, height: 780 });
  // Early next year: every date on the fund chart is last year's, so its full form has the year.
  await page.route('**/rest/v1/rpc/graph_ranges', async (route) => {
    if (route.request().method() !== 'POST') return route.continue();
    const response = await route.fetch();
    const ranges = (await response.json()) as { today: string };
    const today = `${Number(ranges.today.slice(0, 4)) + 1}${ranges.today.slice(4)}`;
    await route.fulfill({ response, json: { ...ranges, today } });
  });
  await signIn(page);
  await page.goto('./kid/graphs?g=funds');
  await page.addStyleTag({
    content: `html { font-size: 150% !important; }
      * { letter-spacing: 0.12em !important; word-spacing: 0.16em !important; }`,
  });
  const dates = page
    .locator('.ch-figure text:not(.ch-label--paid)')
    .filter({ hasText: /^[A-Z][a-z]{2}( |$)/ });
  for (const range of ['1 month', '3 months', '6 months']) {
    await page.getByRole('button', { name: range }).click();
    await expect(page.locator('.ch-label--paid')).toHaveText(/^You paid \$[\d,.]+ a unit$/);
    // At least two dates, so "no overlap" can't pass by showing none.
    await expect.poll(() => dates.count(), range).toBeGreaterThanOrEqual(2);
    await expect.poll(() => chartProblems(page), range).toEqual([]);
  }
});

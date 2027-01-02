// The learning features (Stage 11) against the LOCAL Supabase (demo data). Sky is the demo's test
// account; all six switches are on for test accounts only. These change Sky's view mode and sell a
// little of a fund, so they run in order, last:
//   - detailed: "🛒 Will my money buy as much next year?" (Show / Hide) adds 🛒 lines, her own
//     Total card and the Inflation ?'s gap line; What if? and Markets on Graphs;
//   - statements: a ready month adds up and ends at the Total worth graph's figure; print layout;
//   - "Why did you sell?" after a real sell, with "Mom and Dad can see this.", then in her history;
//   - basic: big numbers, every graph all the same, the simple statement; and back again;
//   - Dad's "View as" reads her statements read-only;
//   - every new screen fits each screen size, in both views, with large text too.
import { expect, test, type Page } from '@playwright/test';
import { LocalDb } from '../scripts/timemachine/db.ts';
import { formatRate } from '../src/lib/format';
import { formatCents } from '../src/lib/money';
import { kid, kidSignIn, parentSignIn } from './helpers';
import { check, SIZES, TEXT } from './layoutCheck';

test.describe.configure({ mode: 'serial' });

async function sql<T = Record<string, string>>(q: string): Promise<T[]> {
  const db = await LocalDb.connect();
  try {
    return (await db.q(q)) as T[];
  } finally {
    await db.close();
  }
}
const SKY = `(select account_id from public.profiles where username = '${kid('Sky').username}')`;

async function signInSky(page: Page) {
  const sky = kid('Sky');
  await kidSignIn(page, sky.username, sky.pin);
  await expect(page.getByText('Hi, Sky!')).toBeVisible();
}

test('detailed: "Will my money buy as much next year?" adds the 🛒 lines', async ({ page }) => {
  await signInSky(page);
  // The button's name stays the question; the Show / Hide tag says what a tap does (block 1, item 3).
  const toggle = page.getByRole('button', { name: '🛒 Will my money buy as much next year?' });
  await expect(toggle).toHaveAttribute('aria-pressed', 'false');
  await expect(toggle.locator('.infl__tag')).toHaveText('Show');
  await expect(page.locator('.infl__hint')).toHaveCount(0);
  await toggle.click();
  await expect(toggle).toHaveAttribute('aria-pressed', 'true');
  await expect(toggle.locator('.infl__tag')).toHaveText('Hide');
  await expect(page.locator('.infl__hint')).toHaveText(
    'The 🛒 lines on your cards show what your money could buy later on. Tap again to hide them.',
  );
  const savingsLine = page.locator('.home__savings .infl__line');
  await expect(savingsLine).toContainText(/^🛒 In a year, at today's \d+\.\d+% savings rate/);
  await expect(savingsLine).toContainText(/about \d+\.\d+% a year right now/);
  await expect(savingsLine).toContainText('so it would buy about what');
  // The Total card, with her own figures from the database (block 1, item 3).
  const [t] = await sql<{ t: { now_cents: number; buys_like_cents: number }; r: string }>(
    `select public.kid_inflation(${SKY}) -> 'total' as t, public.kid_inflation(${SKY}) ->> 'inflation_rate' as r`,
  );
  await expect(page.locator('.infl__total')).toHaveText(
    `🛒 Prices go up about ${formatRate(t.r)} a year, so if it didn't grow at all, next year your ${formatCents(t.t.now_cents)} would buy about what ${formatCents(t.t.buys_like_cents)} buys today. Growing your money is how you keep up. That's why GICs and funds matter.`,
  );
  // The Inflation ? ends with where her savings get to and the gap to prices (Dad, 2026-11-08).
  const [h] = await sql<{ h: { year_total_cents: number; gap_cents: number } }>(
    `select public.kid_rate_help(${SKY}) as h`,
  );
  await savingsLine.getByRole('button', { name: 'What does "Inflation" mean?' }).click();
  const gap = Number(h.h.gap_cents);
  const compare =
    gap > 0 ? 'behind prices' : gap < 0 ? 'ahead of prices' : 'keeping up with prices';
  const gapLine = page.locator('.explain__live').last();
  await expect(gapLine).toHaveText(/^At \d+\.\d+%, your savings (grow to about|stay at) \$/);
  await expect(gapLine).toContainText(`${formatCents(h.h.year_total_cents)}, `);
  await expect(gapLine).toContainText(`${compare}.`);
  await page.getByRole('dialog').getByRole('button', { name: 'Got it' }).click();
  // One card for her funds, a line per fund she owns, and a closing line (Dad, 2026-11-03).
  const [owns] = await sql<{ n: number }>(
    `select jsonb_array_length(public.kid_inflation(${SKY}) -> 'funds') as n`,
  );
  const card = page.locator('.infl__funds');
  await expect(card).toHaveCount(1);
  await expect(card).toContainText(
    "Funds don't have a set rate. They go up and down. Over the past year:",
  );
  await expect(card.locator('li')).toHaveCount(owns.n);
  await expect(card.locator('li').first()).toHaveText(
    /fund \([A-Z]{3}\): (up|down) \d+\.\d%$|: no change$|: not a full year of prices yet$/,
  );
  await expect(page.locator('.home__funds .infl__line')).toHaveCount(1);
  await toggle.click(); // off again for the next tests
});

test('What if? shows her total, then the three cases, gently', async ({ page }) => {
  await signInSky(page);
  // Its own tab at the bottom (Dad, 2026-12-18), and no longer one of the graphs.
  await page.getByRole('link', { name: 'Graphs' }).click();
  await expect(page.getByRole('tab', { name: 'Total worth' })).toBeVisible();
  await expect(page.getByRole('tab', { name: 'What if?' })).toHaveCount(0);
  await page.getByRole('link', { name: 'What if?' }).click();
  await expect(page).toHaveURL(/\/kid\/whatif$/);
  await expect(page.getByRole('heading', { name: 'What if? 🤔' })).toBeVisible();
  const [w] = await sql<{ w: { actual_cents: number } }>(`select public.kid_what_if(${SKY}) as w`);
  const rows = page.locator('.whatif__row');
  await expect(rows).toHaveCount(4);
  await expect(rows.first()).toContainText('What you have');
  await expect(rows.first()).toContainText(formatCents(w.w.actual_cents));
  await expect(page.getByText('Nobody can know ahead of time.')).toBeVisible();
  await expect(page.locator('.whatif')).not.toContainText(/\blost\b|could have|wrong/i);
  await page.getByText('How was this calculated?').click();
  await expect(page.getByText('Each case uses your real deposits and withdrawals')).toBeVisible();
  // What's new still links to where it used to be.
  await page.goto('./kid/graphs?g=whatif');
  await expect(page).toHaveURL(/\/kid\/whatif$/);
  await expect(page.locator('.whatif__row')).toHaveCount(4);
});

test('Dad sees her What if? tab in "View as", with the same total', async ({ page }) => {
  await parentSignIn(page);
  const [{ id }] = await sql<{ id: string }>(`select ${SKY}::text as id`);
  const [w] = await sql<{ w: { actual_cents: number } }>(`select public.kid_what_if(${SKY}) as w`);
  await page.goto(`./parent/view/${id}`);
  await page.getByRole('link', { name: 'What if?' }).click();
  await expect(page.locator('.whatif__row').first()).toContainText(formatCents(w.w.actual_cents));
});

test('every kid gets What if? once its switch says Everyone, not only test accounts', async ({
  page,
}) => {
  const turn = (to: string) =>
    sql(
      `insert into public.settings (key, value, effective_date) values ('feature:whatif', '${to}', public.app_today())`,
    );
  const robin = kid('Robin'); // a real kid's account, not a test one
  await turn('everyone'); // as on launch day (stage-12-plan.md, step 6)
  try {
    await kidSignIn(page, robin.username, robin.pin);
    await page.getByRole('link', { name: 'What if?' }).click();
    await expect(page.locator('.whatif__row')).toHaveCount(4);
  } finally {
    await turn('test');
  }
});

test('Compare the markets: three lines from the same start', async ({ page }) => {
  await signInSky(page);
  // At the bottom of Funds (Dad, 2026-12-18). What's new still links to where it used to be.
  await page.goto('./kid/graphs?g=markets');
  await expect(page.getByRole('tab', { name: 'Funds' })).toHaveAttribute('aria-selected', 'true');
  await expect(page.locator('section.graph h2')).toHaveText([
    'Stock fund detail',
    'Compare the markets 🌎',
  ]);
  await expect(page.getByRole('heading', { name: 'Compare the markets 🌎' })).toBeInViewport();
  await expect(page.locator('.graphs__markets .ch-key__item')).toHaveCount(3);
  await page.getByRole('button', { name: '1M' }).click();
  await expect(page.locator('.graphs__markets .ch-key__item')).toHaveCount(3);
});

test("statements: a ready month adds up and ends at the graph's figure", async ({ page }) => {
  await signInSky(page);
  await page.getByRole('link', { name: '📄 Your statements' }).click();
  await expect(page.getByRole('heading', { name: 'Your statements 📄' })).toBeVisible();
  const [m] = await sql<{ month: string }>(
    `select (x ->> 'month') as month from jsonb_array_elements(public.kid_statement_months(${SKY}) -> 'months') x
      where (x ->> 'ready')::boolean order by 1 desc limit 1`,
  );
  const [s] = await sql<{ s: Record<string, string> }>(
    `select public.kid_statement(${SKY}, '${m.month}') as s`,
  );
  const [g] = await sql<{ total: string }>(
    `select total_cents::text as total from public.daily_balances(${SKY}, '${s.s.to}', '${s.s.to}')`,
  );
  expect(String(s.s.end_cents)).toBe(g.total);
  const lines = page.locator('.stmt__line');
  await expect(lines.filter({ hasText: 'Ending balance' })).toContainText(formatCents(g.total));
  await expect(lines.filter({ hasText: 'Fund gains or losses' })).toHaveCount(1);
  await expect(page.getByRole('button', { name: '🖨️ Print or save as PDF' })).toBeVisible();
  await page.emulateMedia({ media: 'print' });
  await expect(page.locator('.kid__tabs')).toBeHidden();
  await expect(page.locator('.stmt__line').first()).toBeVisible();
  await page.emulateMedia({ media: 'screen' });
});

test('"Why did you sell?" after a real sell, then in her history', async ({ page }) => {
  const [f] = await sql<{ fund_id: string }>(
    `select fund_id from public.fund_positions where account_id = ${SKY} and value_cents >= 3000 order by fund_id limit 1`,
  );
  test.skip(!f, 'Sky holds no fund worth $30 or more');
  await signInSky(page);
  await page
    .getByRole('navigation', { name: 'Main' })
    .getByRole('link', { name: 'Buy / Sell' })
    .click();
  await page.getByRole('button', { name: 'Sell', exact: true }).click();
  await page.getByLabel('From').selectOption(`fund:${f.fund_id}`);
  await page.getByLabel('How much?').fill('10');
  // Block 2, S4: about how many units that is, from the database, rounded down as a sale settles.
  const [u] = await sql<{ u: string }>(
    `select trim_scale(public.round_down_units(10.0 / fp.close))::text as u from public.fund_prices fp
      where fp.fund_id = '${f.fund_id}' and fp.price_date <= public.app_today()
      order by fp.price_date desc limit 1`,
  );
  const [w, d = ''] = u.u.split('.');
  await expect(
    page.getByText(
      w === '0' && (d + '00').slice(0, 2) === '00'
        ? 'That’s less than 0.01 units at the latest price.'
        : `That’s about ${w}.${(d + '00').slice(0, 2)} units at the latest price.`,
    ),
  ).toBeVisible();
  await page.getByRole('button', { name: 'Next', exact: true }).click();
  await page.getByRole('button', { name: /^Yes/ }).click();
  await expect(page.getByRole('heading', { name: 'Why did you sell? ✏️' })).toBeVisible();
  await expect(page.getByText('Mom and Dad can see this.')).toBeVisible();
  // Block 2, S4: a reason to tap, then her own words.
  await page.getByRole('radio', { name: 'I want the money for something' }).check();
  await page
    .getByRole('textbox', { name: 'In your own words (if you like)' })
    .fill('I wanted some money for my goal.');
  await page.getByRole('button', { name: 'Save', exact: true }).click();
  await expect(page.getByText('Saved. You can find it in your history.')).toBeVisible();
  const [r] = await sql<{ n: string }>(
    `select count(*)::text as n from public.sell_reflections where account_id = ${SKY}
       and reflection = 'I wanted some money for my goal.' and reason = 'need_money'`,
  );
  expect(r.n).toBe('1');
  await page.goto('./kid/history');
  await expect(page.getByText('Why I sold: I wanted some money for my goal.')).toBeVisible();
  await expect(page.getByText('You sold because: I want the money for something.')).toBeVisible();
});

test('basic: big numbers, every graph, the simple statement; then back', async ({ page }) => {
  await signInSky(page);
  await page.getByRole('button', { name: '👀 Simpler view' }).click();
  await expect(page.getByRole('heading', { name: 'Your money' })).toBeVisible();
  await expect(
    page.getByRole('button', { name: '🛒 Will my money buy as much next year?' }),
  ).toHaveCount(0);
  const [v] = await sql<{ m: string }>(
    `select view_mode::text as m from public.accounts where id = ${SKY}`,
  );
  expect(v.m).toBe('basic');
  await page.goto('./kid/graphs');
  // Home's switch never changes Graphs (Dad, 2027-01-02).
  await expect(page.getByRole('tab')).toHaveText(['Total worth', 'Mix', 'GICs', 'Funds']);
  await expect(page.locator('section.graph h2')).toHaveText([
    'Total worth over time',
    'How each option grew',
  ]);
  await page.goto('./kid/graphs?g=markets');
  await expect(page.getByRole('tab', { name: 'Funds' })).toHaveAttribute('aria-selected', 'true');
  await expect(page.locator('section.graph h2')).toHaveCount(2);
  await expect(page.getByRole('link', { name: 'What if?' })).toBeVisible();
  await page.goto('./kid/statements');
  await expect(page.locator('.stmt__line').filter({ hasText: 'Earned' })).toHaveCount(1);
  await expect(page.locator('.stmt__line').filter({ hasText: 'Dividends' })).toHaveCount(0);
  await page.goto('./kid');
  await page.getByRole('button', { name: '🔎 More detail' }).click();
  await expect(
    page.getByRole('button', { name: '🛒 Will my money buy as much next year?' }),
  ).toBeVisible();
});

test('Dad\'s "View as" reads her statements, read-only', async ({ page }) => {
  await parentSignIn(page);
  const [{ id }] = await sql<{ id: string }>(`select ${SKY}::text as id`);
  await page.goto(`./parent/view/${id}/statements`);
  await expect(page.getByRole('heading', { name: 'Your statements 📄' })).toBeVisible();
  await expect(page.locator('.stmt__line').filter({ hasText: 'Ending balance' })).toHaveCount(1);
  await page.goto(`./parent/view/${id}`);
  await expect(page.getByRole('button', { name: '👀 Simpler view' })).toHaveAttribute(
    'aria-disabled',
    'true',
  );
});

for (const mode of ['detailed', 'basic'] as const)
  for (const size of SIZES) {
    test(`the learning screens fit at ${size.name} in the ${mode} view, normal and large text`, async ({
      page,
    }) => {
      test.setTimeout(120_000);
      await sql(`update public.accounts set view_mode = '${mode}' where id = ${SKY}`);
      await signInSky(page);
      await page.setViewportSize({ width: size.width, height: size.height });
      for (const text of TEXT)
        for (const [path, name] of [
          ['./kid', 'home'],
          ['./kid/statements', 'statements'],
          ['./kid/whatif', 'whatif'],
          ['./kid/graphs', 'worth'],
          ['./kid/graphs?g=gics', 'gics'],
          ['./kid/graphs?g=markets', 'markets'],
        ] as const) {
          await page.goto(path);
          await page.waitForLoadState('networkidle');
          await check(page, `learn-${mode}-${name}-${size.name}-${text.name}`, text.scale);
        }
      // Home with the 🛒 lines showing (block 1, item 3): the tag, the hint and her Total card fit.
      if (mode === 'detailed') {
        await page.evaluate(() => localStorage.setItem('bb:what-will-it-buy', 'on'));
        for (const text of TEXT) {
          await page.goto('./kid');
          await expect(page.locator('.infl__total')).toBeVisible();
          await page.waitForLoadState('networkidle');
          await check(page, `learn-${mode}-home-whatbuy-${size.name}-${text.name}`, text.scale);
        }
        await page.evaluate(() => localStorage.removeItem('bb:what-will-it-buy'));
      }
      await sql(`update public.accounts set view_mode = 'detailed' where id = ${SKY}`);
    });
  }

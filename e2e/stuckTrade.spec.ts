// R1 (review fixes, docs/plans/review-fixes-plan.md) against the LOCAL Supabase: a trade that
// couldn't settle shows on Dad's Dashboard with the kid, the fund and the reason, and Dad cancels it
// there with a reason she reads. Afterwards her hold is released, she has a notice with his reason,
// the alert is cleared (resolved, like a trade that settles), and the parent log has one row. Before
// that, Acknowledge is refused while the trade waits (Fable review 3, F1).
//
// How settlement records a stuck trade is tested in supabase/tests/stuck_trade_test.sql. Here the
// stuck trade is planted directly (a pending Dow buy for Robin, recorded with record_stuck_trade),
// so the test is about the screen. Runs last: it changes Robin's requests.
import { expect, test } from '@playwright/test';
import { LocalDb } from '../scripts/timemachine/db.ts';
import { parentSignIn } from './helpers';
import { layoutProblems, SIZES } from './layoutCheck';

async function withDb<T>(run: (db: LocalDb) => Promise<T>): Promise<T> {
  const db = await LocalDb.connect();
  try {
    return await run(db);
  } finally {
    await db.close();
  }
}

const REASON = 'The money for it isn’t there, so we’ll try again next week.';

test('Dad cancels a stuck trade from the Dashboard', async ({ page }) => {
  // A stuck $50.00 Dow buy for Robin: pending, $50.00 held, recorded as stuck with its alert.
  const planted = await withDb(async (db) => {
    const [before] = await db.q<{ held: string }>(
      `select b.held_cents::text as held from public.account_balances b
         join public.accounts a on a.id = b.account_id where a.name = 'Robin'`,
    );
    const [r] = await db.q<{ id: string }>(
      `insert into public.requests (account_id, type, from_vehicle, to_vehicle, fund_id, amount_cents,
                                    held_cents, status, created_at)
       select a.id, 'move', 'savings', 'stock', 'dow', 5000, 5000, 'pending', public.app_now()
         from public.accounts a where a.name = 'Robin'
       returning id::text`,
    );
    await db.q(
      `select public.record_stuck_trade($1::bigint, public.app_today(),
                'Request ' || $1 || ': savings has less than the $50.00 held for this buy.', 'P0001')`,
      [r.id],
    );
    return { id: r.id, heldBefore: before.held };
  });

  await parentSignIn(page);
  const alerts = page.getByRole('region', { name: 'Alerts' });
  const item = alerts.locator('li.dash__alert', { hasText: `request #${planted.id}` });
  await expect(item).toContainText('Robin');
  await expect(item).toContainText('Dow Jones');
  await expect(item).toContainText('savings has less than the $50.00 held for this buy');

  // Fable review 3, F1: while the trade waits, its alert can't be acknowledged (that would take the
  // Cancel button away for good). Dad is told, in plain words, and the alert stays.
  await item.getByRole('button', { name: 'Acknowledge' }).click();
  const ack = item.getByRole('group', { name: 'Mark this alert as dealt with?' });
  await ack.getByRole('button', { name: 'Yes, mark it dealt with' }).click();
  await expect(ack.getByRole('alert')).toHaveText(
    'This trade is still waiting. Cancel the trade or let it settle first.',
  );
  await ack.getByRole('button', { name: 'Back' }).click();
  await expect(item.getByRole('button', { name: 'Cancel this trade' })).toBeVisible();
  const [still] = await withDb((db) =>
    db.q<{ open: boolean }>(
      `select bool_and(al.resolved_at is null) as open from public.alerts al
        where al.kind::text = 'trade_failed' and al.details ->> 'request_id' = $1`,
      [planted.id],
    ),
  );
  expect(still.open, 'the alert is still open').toBe(true);

  // Cancel → the reason (she sees it) → confirm.
  await item.getByRole('button', { name: 'Cancel this trade' }).click();
  const confirm = item.getByRole('group', { name: 'Cancel Robin’s trade?' });
  await expect(confirm).toBeVisible();
  const yes = confirm.getByRole('button', { name: 'Yes, cancel the trade' });
  await expect(yes).toBeDisabled(); // no reason yet
  await confirm.getByLabel('Reason (Robin sees this)').fill(REASON);
  await expect(yes).toBeEnabled();

  // The alert and its confirm fit at a small phone, a tablet and a desktop.
  for (const size of SIZES.filter((s) =>
    ['small-phone', 'tablet-portrait', 'desktop'].includes(s.name),
  )) {
    await page.setViewportSize({ width: size.width, height: size.height });
    await item.scrollIntoViewIfNeeded();
    expect(await layoutProblems(page), `layout problems at ${size.name}`).toEqual([]);
    await item.screenshot({ path: `test-results/layout/cancel-stuck-trade-${size.name}.png` });
  }

  await yes.click();
  await expect(page.getByText(/Done\. Robin’s trade is cancelled\. Recorded: /)).toBeVisible();
  await expect(alerts.locator('li.dash__alert', { hasText: `request #${planted.id}` })).toHaveCount(
    0,
  );

  // As the database has it.
  const [after] = await withDb((db) =>
    db.q<{
      status: string;
      note: string;
      held: string;
      resolved: boolean;
      logged: string;
      notice: boolean;
    }>(
      `select r.status::text as status, r.parent_note as note,
              (select b.held_cents::text from public.account_balances b where b.account_id = r.account_id) as held,
              (select bool_and(al.resolved_at is not null) from public.alerts al
                where al.kind::text = 'trade_failed' and al.details ->> 'request_id' = r.id::text) as resolved,
              (select count(*)::text from public.parent_actions pa
                where pa.action = 'cancel_stuck_trade' and pa.target_id = r.id) as logged,
              exists (select 1 from public.notifications n where n.account_id = r.account_id
                       and n.related_request_id = r.id and n.body like '%' || r.parent_note || '%') as notice
         from public.requests r where r.id = $1::bigint`,
      [planted.id],
    ),
  );
  expect(after.status).toBe('declined');
  expect(after.note).toBe(REASON);
  expect(after.held, 'her hold is released').toBe(planted.heldBefore);
  expect(after.resolved, 'the alert is cleared (resolved)').toBe(true);
  expect(after.logged, 'one parent log row').toBe('1');
  expect(after.notice, 'she has a notice with the reason').toBe(true);
});

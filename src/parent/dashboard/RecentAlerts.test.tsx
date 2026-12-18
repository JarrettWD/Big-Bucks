// Recent alerts (block 2, S3): the summary's words for each case, and the details a tap away.
import { act, render, screen } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

const rpc = vi.fn();
vi.mock('../../lib/supabase', () => ({ supabase: { rpc: (...a: unknown[]) => rpc(...a) } }));

import RecentAlerts from './RecentAlerts';
import { RECENT_TEXT, type RecentAlert, type RecentAlerts as Recent } from './recentAlertsText';

const alert = (o: Partial<RecentAlert>): RecentAlert => ({
  id: 1,
  kind: 'missing_price',
  kid: null,
  is_test: false,
  message: 'The Dow close for Nov 27 is missing.',
  raised: 'Nov 27 at 9:00 pm',
  resolved: 'Nov 27 at 9:00 pm',
  open: false,
  ...o,
});
const recent = (o: Partial<Recent>): Recent => ({ hours: 24, alerts: [], screens: [], ...o });

beforeEach(() => rpc.mockReset());

describe('recent alerts: the words', () => {
  it('sums up the last 24 hours', () => {
    expect(RECENT_TEXT.summary(recent({}))).toBe('No alerts in the last 24 hours.');
    expect(RECENT_TEXT.summary(recent({ alerts: [alert({})] }))).toBe(
      '1 alert in the last 24 hours, resolved.',
    );
    expect(
      RECENT_TEXT.summary(recent({ alerts: [alert({}), alert({ id: 2 }), alert({ id: 3 })] })),
    ).toBe('3 alerts in the last 24 hours, all resolved.');
    expect(
      RECENT_TEXT.summary(
        recent({ alerts: [alert({}), alert({ id: 2, open: true, resolved: null })] }),
      ),
    ).toBe('2 alerts in the last 24 hours, 1 still open.');
  });
  it('counts the safety net only when it fired', () => {
    expect(RECENT_TEXT.screens(recent({}))).toBeNull();
    const s = { screen: '/kid/graphs', who: 'Robin', is_test: false, at: 'Nov 27 at 8:00 pm' };
    expect(RECENT_TEXT.screens(recent({ screens: [s] }))).toBe(
      '“Something went wrong on this screen” showed once in the last 24 hours.',
    );
    expect(RECENT_TEXT.screens(recent({ screens: [s, s] }))).toBe(
      '“Something went wrong on this screen” showed 2 times in the last 24 hours.',
    );
    expect(RECENT_TEXT.screenLine(s)).toBe('Robin · Graphs · Nov 27 at 8:00 pm');
    expect(RECENT_TEXT.screenLine({ ...s, screen: '/parent/approvals', who: null })).toBe(
      'Your screen · Approvals · Nov 27 at 8:00 pm',
    );
  });
  it('names each screen as the menus do (Dad, 2026-12-05)', () => {
    const n = RECENT_TEXT.screenName;
    expect(n('/kid')).toBe('Home');
    expect(n('/kid/')).toBe('Home');
    expect(n('/kid/graphs?g=funds')).toBe('Graphs');
    expect(n('/kid/whatif')).toBe('What if?');
    expect(n('/kid/trade')).toBe('Buy / Sell');
    expect(n('/kid/wishlist')).toBe('Wish List');
    expect(n('/kid/gic/12')).toBe('GIC choice');
    expect(n('/kid/look')).toBe('Make it yours');
    expect(n('/parent')).toBe('Dashboard');
    expect(n('/parent/wishlists')).toBe('Wish lists');
    expect(n('/parent/fix-close')).toBe('Fix a close');
    expect(n('/parent/record-closure')).toBe('Record a market closure');
    expect(n('/parent/fix/4f1c')).toBe('Fix a mistake');
    expect(n('/parent/view/4f1c/graphs')).toBe('Graphs (viewing her app)');
    expect(n('/parent/view/4f1c')).toBe('Home (viewing her app)');
    expect(n('/login')).toBe('Kid login');
    // Anything new or unknown shows as it is, never blank.
    expect(n('/kid/someday')).toBe('/kid/someday');
  });
  it('says when each was raised and resolved', () => {
    expect(RECENT_TEXT.alertLine(alert({}))).toBe(
      'Raised Nov 27 at 9:00 pm · resolved Nov 27 at 9:00 pm',
    );
    expect(RECENT_TEXT.alertLine(alert({ open: true, resolved: null }))).toBe(
      'Raised Nov 27 at 9:00 pm · still open',
    );
  });
});

describe('recent alerts: the card', () => {
  it('shows the summary and the details, from the database', async () => {
    rpc.mockResolvedValue({ data: recent({ alerts: [alert({})] }), error: null });
    render(<RecentAlerts />);
    await act(async () => {});
    expect(rpc).toHaveBeenCalledWith('parent_recent_alerts');
    expect(screen.getByText('1 alert in the last 24 hours, resolved.')).toBeTruthy();
    expect(screen.getByText(RECENT_TEXT.details)).toBeTruthy();
    expect(screen.getByText('The Dow close for Nov 27 is missing.')).toBeTruthy();
    // No screen errors, so no heading for them.
    expect(screen.queryByText(RECENT_TEXT.screensHeading)).toBeNull();
  });
  it('says Hide once open, and heads the screen errors with their names', async () => {
    const s = { screen: '/kid/graphs', who: 'Robin', is_test: false, at: 'Nov 27 at 8:00 pm' };
    rpc.mockResolvedValue({ data: recent({ screens: [s] }), error: null });
    render(<RecentAlerts />);
    await act(async () => {});
    expect(RECENT_TEXT.screensHeading).toBe('Screens that showed an error');
    expect(screen.getByRole('heading', { name: RECENT_TEXT.screensHeading })).toBeTruthy();
    expect(screen.getByText('Robin · Graphs · Nov 27 at 8:00 pm')).toBeTruthy();
    const toggle = screen.getByText('See them');
    const details = toggle.closest('details')!;
    await act(async () => {
      details.open = true;
      details.dispatchEvent(new Event('toggle'));
    });
    expect(screen.getByText('Hide')).toBeTruthy();
    expect(screen.queryByText('See them')).toBeNull();
  });
  it('shows nothing if it can’t load', async () => {
    rpc.mockResolvedValue({ data: null, error: { message: 'no' } });
    const { container } = render(<RecentAlerts />);
    await act(async () => {});
    expect(container.textContent).toBe('');
  });
});

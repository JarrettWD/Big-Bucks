// Recent alerts on the Dashboard (block 2, S3; Dad, 2026-10-29): every alert raised in the last
// 24 hours, open or resolved, and every time the safety net fired, so nothing that clears quickly
// is invisible. The database lists them (parent_recent_alerts); this only chooses words.

export interface RecentAlert {
  id: number;
  kind: string;
  kid: string | null;
  is_test: boolean;
  message: string;
  raised: string;
  resolved: string | null;
  open: boolean;
}

export interface RecentScreen {
  screen: string;
  /** Her name, or null when it was Dad's screen. */
  who: string | null;
  is_test: boolean;
  at: string;
}

export interface RecentAlerts {
  hours: number;
  alerts: RecentAlert[];
  screens: RecentScreen[];
}

const plural = (n: number, one: string, many: string) => `${n} ${n === 1 ? one : many}`;

export const RECENT_TEXT = {
  heading: 'In the last 24 hours',
  /** "No alerts in the last 24 hours." · "3 alerts in the last 24 hours, all resolved." */
  summary(r: RecentAlerts): string {
    const n = r.alerts.length;
    const open = r.alerts.filter((a) => a.open).length;
    if (n === 0) return 'No alerts in the last 24 hours.';
    const tail = open === 0 ? (n === 1 ? 'resolved' : 'all resolved') : `${open} still open`;
    return `${plural(n, 'alert', 'alerts')} in the last 24 hours, ${tail}.`;
  },
  /** "“Something went wrong” showed 2 times in the last 24 hours." (only when it did) */
  screens(r: RecentAlerts): string | null {
    const n = r.screens.length;
    if (n === 0) return null;
    return `“Something went wrong on this screen” showed ${n === 1 ? 'once' : `${n} times`} in the last 24 hours.`;
  },
  details: 'See them',
  alertLine: (a: RecentAlert) =>
    a.resolved === null
      ? `Raised ${a.raised} · still open`
      : `Raised ${a.raised} · resolved ${a.resolved}`,
  screenLine: (s: RecentScreen) => `${s.who ?? 'Your screen'} · ${s.screen} · ${s.at}`,
  testTag: 'Test',
  bigBucks: 'Big Bucks',
};

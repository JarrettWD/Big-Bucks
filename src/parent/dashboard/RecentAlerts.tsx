// Recent alerts (block 2, S3): under the Dashboard's open alerts, a one-line summary of the last
// 24 hours ("3 alerts in the last 24 hours, all resolved"), with the details a tap away. Read-only.
// If it can't load, it shows nothing: the open alerts above are what need Dad.

import { useEffect, useState } from 'react';
import { supabase } from '../../lib/supabase';
import { RECENT_TEXT, type RecentAlerts as Recent } from './recentAlertsText';

export default function RecentAlerts() {
  const [r, setR] = useState<Recent | null>(null);
  const [open, setOpen] = useState(false);
  useEffect(() => {
    let alive = true;
    void Promise.resolve(supabase.rpc('parent_recent_alerts')).then(
      ({ data, error }) => {
        if (alive && !error && data) setR(data as Recent);
      },
      () => undefined,
    );
    return () => {
      alive = false;
    };
  }, []);
  if (!r) return null;
  const screens = RECENT_TEXT.screens(r);
  const any = r.alerts.length > 0 || r.screens.length > 0;
  return (
    <div className="dash__recent">
      <p className="dash__muted">{RECENT_TEXT.summary(r)}</p>
      {screens && <p className="dash__muted">{screens}</p>}
      {any && (
        <details
          className="dash__fold dash__recent-fold"
          onToggle={(e) => setOpen(e.currentTarget.open)}
        >
          <summary>{open ? RECENT_TEXT.hide : RECENT_TEXT.details}</summary>
          {r.alerts.length > 0 && (
            <ul className="dash__plain dash__stack">
              {r.alerts.map((a) => (
                <li key={`a${a.id}`} className="dash__recent-item">
                  <span className="dash__who">
                    {a.kid ?? RECENT_TEXT.bigBucks}
                    {a.is_test && <span className="dash__test">{RECENT_TEXT.testTag}</span>}
                  </span>
                  <span>{a.message}</span>
                  <span className="dash__muted">{RECENT_TEXT.alertLine(a)}</span>
                </li>
              ))}
            </ul>
          )}
          {r.screens.length > 0 && (
            <>
              <h3 className="dash__recent-heading">{RECENT_TEXT.screensHeading}</h3>
              <ul className="dash__plain dash__stack">
                {r.screens.map((s, i) => (
                  <li key={`s${i}`} className="dash__recent-item">
                    <span>
                      {RECENT_TEXT.screenLine(s)}
                      {s.is_test && <span className="dash__test">{RECENT_TEXT.testTag}</span>}
                    </span>
                  </li>
                ))}
              </ul>
            </>
          )}
        </details>
      )}
    </div>
  );
}

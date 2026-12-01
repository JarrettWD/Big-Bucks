// Record a market closure (Stage 12 block 1, item 6): Dad picks the market, the day, closed all day
// or closed early (and when, Toronto time), and says why. The preview is the real action, run by
// the database and rolled back (parent_change_preview): the trades that move to the next close,
// each girl's notice word for word, and the log line. Then one button does it for real
// (record_market_closure or record_early_close). Opened from the Dashboard, under the alerts.

import { useEffect, useId, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import { runAction, usePreview } from '../settings/usePreview';
import {
  MARKETS,
  TEXT,
  clockWords,
  closureArgs,
  tradeLine,
  type ClosureKind,
  type ClosurePreview,
  type ClosureTrade,
} from './closureText';
import '../settings/Settings.css';
import './Fix.css';

export default function RecordClosure() {
  const id = useId();
  const [market, setMarket] = useState('');
  const [day, setDay] = useState('');
  const [kind, setKind] = useState<ClosureKind>('closed');
  const [time, setTime] = useState('');
  const [note, setNote] = useState('');
  const [saving, setSaving] = useState(false);
  const [failed, setFailed] = useState<string | null>(null);
  const [done, setDone] = useState<string | null>(null);
  const [version, setVersion] = useState(0);
  const doneRef = useRef<HTMLParagraphElement>(null);

  const args = closureArgs({ market, day, kind, time, note });
  const action = kind === 'early' ? 'record_early_close' : 'record_market_closure';
  // `version` asks again after a save, so the preview never shows a day as it was before.
  const preview = usePreview(action, args ? { ...args, version } : null) as ClosurePreview | null;
  const problem = failed ?? preview?.problem ?? null;
  const ready = args !== null && preview !== null && preview.problem === null && !saving;

  useEffect(() => {
    if (done) doneRef.current?.focus();
  }, [done]);

  const change = (f: () => void) => {
    f();
    setFailed(null);
    setDone(null);
  };

  const save = async () => {
    if (!args || !preview?.summary) return;
    setSaving(true);
    setFailed(null);
    const message =
      kind === 'early'
        ? await runAction('record_early_close', {
            p_market: market,
            p_date: day,
            p_closes_at: time,
            p_note: note,
          })
        : await runAction('record_market_closure', { p_market: market, p_date: day, p_note: note });
    setSaving(false);
    if (message) {
      setFailed(message);
      return;
    }
    setDone(TEXT.done(preview.summary));
    setDay('');
    setTime('');
    setNote('');
    setVersion((v) => v + 1);
  };

  const moving = preview?.facts?.moving ?? [];
  const staying = preview?.facts?.staying ?? [];

  return (
    <div className="set fix">
      <h1 className="set__title">{TEXT.title}</h1>
      <p className="set__muted">{TEXT.intro}</p>

      {done && (
        <p className="set__done" role="status" tabIndex={-1} ref={doneRef}>
          {done}
        </p>
      )}

      <section className="set__card" aria-labelledby={`${id}-which`}>
        <h2 id={`${id}-which`}>{TEXT.which}</h2>
        <div className="set__change">
          <label htmlFor={`${id}-market`}>{TEXT.market}</label>
          <select
            id={`${id}-market`}
            value={market}
            aria-describedby={`${id}-market-help`}
            disabled={saving}
            onChange={(e) => change(() => setMarket(e.target.value))}
          >
            <option value="">{TEXT.chooseMarket}</option>
            {MARKETS.map((m) => (
              <option key={m.id} value={m.id}>
                {m.name}
              </option>
            ))}
          </select>
          <p id={`${id}-market-help`} className="set__muted">
            {TEXT.marketHelp}
          </p>
          <label htmlFor={`${id}-day`}>{TEXT.day}</label>
          <input
            id={`${id}-day`}
            type="date"
            value={day}
            disabled={saving}
            onChange={(e) => change(() => setDay(e.target.value))}
          />
          <fieldset className="set__choices">
            <legend>{TEXT.what}</legend>
            {(
              [
                ['closed', TEXT.closedAllDay],
                ['early', TEXT.closedEarly],
              ] as const
            ).map(([k, label]) => (
              <label key={k} className="set__choice">
                <input
                  type="radio"
                  name={`${id}-kind`}
                  value={k}
                  checked={kind === k}
                  disabled={saving}
                  onChange={() => change(() => setKind(k))}
                />
                {label}
              </label>
            ))}
          </fieldset>
          {kind === 'early' && (
            <>
              <label htmlFor={`${id}-time`}>{TEXT.time}</label>
              <input
                id={`${id}-time`}
                type="time"
                min="09:31"
                max="15:59"
                value={time}
                disabled={saving}
                aria-describedby={`${id}-time-help`}
                onChange={(e) => change(() => setTime(e.target.value))}
              />
              <p id={`${id}-time-help`} className="set__muted">
                {TEXT.timeHelp}
              </p>
            </>
          )}
          <label htmlFor={`${id}-note`}>{TEXT.note}</label>
          <input
            id={`${id}-note`}
            autoComplete="off"
            maxLength={200}
            value={note}
            disabled={saving}
            aria-describedby={`${id}-note-help`}
            onChange={(e) => change(() => setNote(e.target.value))}
          />
          <p id={`${id}-note-help`} className="set__muted">
            {TEXT.noteHelp}
          </p>
        </div>
      </section>

      <section className="set__card" aria-labelledby={`${id}-changes`}>
        <h2 id={`${id}-changes`}>{TEXT.changes}</h2>
        <div className="set__sees" aria-live="polite">
          {problem ? (
            <p className="set__error" role="alert">
              {problem}
            </p>
          ) : args === null ? (
            <p className="set__muted">{TEXT.waiting}</p>
          ) : preview === null ? (
            <p className="set__muted">{TEXT.checking}</p>
          ) : (
            <>
              {moving.length === 0 ? (
                <p className="set__muted">
                  {kind === 'early' ? TEXT.noMovingEarly : TEXT.noMoving}
                </p>
              ) : (
                <>
                  <p className="set__sees-label">{TEXT.moving}</p>
                  <ul className="fix__adjustments">
                    {moving.map((t) => (
                      <li key={t.request_id}>
                        <TradeWho t={t} />
                        <p className="set__sees-label">{TEXT.sees(t.kid)}</p>
                        <div className="set__notice">
                          <p className="set__notice-title">{t.title}</p>
                          <p>{t.body}</p>
                        </div>
                      </li>
                    ))}
                  </ul>
                </>
              )}
              {kind === 'early' && staying.length > 0 && (
                <>
                  <p className="set__sees-label">{TEXT.staying(clockWords(time))}</p>
                  <ul className="fix__adjustments">
                    {staying.map((t) => (
                      <li key={t.request_id}>
                        <TradeWho t={t} />
                      </li>
                    ))}
                  </ul>
                </>
              )}
              {preview.summary && (
                <p className="set__record">
                  {TEXT.willRecord} <strong>{preview.summary}</strong>
                </p>
              )}
            </>
          )}
        </div>
        <div className="set__actions">
          <button type="button" className="set__btn" disabled={!ready} onClick={() => void save()}>
            {saving ? TEXT.saving : TEXT.yes}
          </button>
        </div>
      </section>

      <p>
        <Link to="/parent">{TEXT.back}</Link>
      </p>
    </div>
  );
}

function TradeWho({ t }: { t: ClosureTrade }) {
  return (
    <p>
      <strong>{t.kid}</strong>
      {t.is_test && <span className="dash__test">{TEXT.testTag}</span>}: {tradeLine(t)}
    </p>
  );
}

// "Why did you sell?" (stage 11): shown on Buy / Sell's Done step after a fund sale. It's a
// separate call (kid_save_reflection) made only after the sell request has succeeded, so
// skipping it, or a failed save, never touches the sale. A reason to tap (block 2, S4), her words
// (at most 300 letters), or both.

import { useId, useState } from 'react';
import { supabase } from '../../lib/supabase';
import { TEXT } from './learnText';
import { REASONS, type Reason } from './sellText';
import './Learn.css';

export function Reflection({ requestId }: { requestId: number }) {
  const id = useId();
  const [text, setText] = useState('');
  const [reason, setReason] = useState<Reason | null>(null);
  const [state, setState] = useState<'open' | 'saving' | 'saved' | 'skipped'>('open');
  const [error, setError] = useState('');
  if (state === 'skipped') return null;
  if (state === 'saved')
    return (
      <p className="reflect" role="status">
        {TEXT.reflectSaved}
      </p>
    );
  const save = async () => {
    setState('saving');
    setError('');
    const { error: e } = await supabase.rpc('kid_save_reflection', {
      p_request_id: requestId,
      p_text: text,
      p_reason: reason,
    });
    if (e) {
      setError(e.message);
      setState('open');
    } else setState('saved');
  };
  return (
    <section className="reflect" aria-labelledby={`${id}-h`}>
      <h2 id={`${id}-h`}>{TEXT.reflectTitle}</h2>
      <p className="muted">
        {TEXT.reflectNote} {TEXT.reflectSkipNote}
      </p>
      <fieldset className="reflect__reasons">
        <legend className="reflect__legend">{TEXT.reflectReasons}</legend>
        {REASONS.map((r) => (
          <label key={r.id} className="reflect__reason">
            <input
              type="radio"
              name={`${id}-reason`}
              value={r.id}
              checked={reason === r.id}
              onChange={() => setReason(r.id)}
            />
            <span>{r.label}</span>
          </label>
        ))}
      </fieldset>
      <label className="reflect__words" htmlFor={`${id}-t`}>
        {TEXT.reflectWords}
      </label>
      <textarea
        id={`${id}-t`}
        maxLength={300}
        value={text}
        onChange={(e) => setText(e.target.value)}
      />
      <p className="muted" aria-live="polite">
        {300 - text.length} letters left
      </p>
      {error && (
        <p className="reflect__err" role="alert">
          {error}
        </p>
      )}
      <div className="reflect__buttons">
        <button type="button" className="btn" onClick={save} disabled={state === 'saving'}>
          {TEXT.reflectSave}
        </button>
        <button type="button" className="btn btn--soft" onClick={() => setState('skipped')}>
          {TEXT.reflectSkip}
        </button>
      </div>
    </section>
  );
}

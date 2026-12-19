// The **?** next to any money word: tap it for a short kid-friendly explanation
// from the glossary table (Dad edits the wording; nothing is hard-coded here).

import {
  createContext,
  useContext,
  useEffect,
  useId,
  useRef,
  useState,
  type ReactNode,
} from 'react';
import { useAuth } from '../auth/AuthProvider';
import { supabase } from '../lib/supabase';
import { paragraphs } from './paragraphs';
import './Glossary.css';

type Glossary = Map<string, { term: string; text: string }>;
const GlossaryContext = createContext<Glossary | null>(null);

// The glossary is readable only when signed in, so it loads (again) once someone is.
export function GlossaryProvider({ children }: { children: ReactNode }) {
  const userId = useAuth().session?.user.id;
  const [glossary, setGlossary] = useState<Glossary | null>(null);
  useEffect(() => {
    if (!userId) return;
    let alive = true;
    supabase
      .from('glossary')
      .select('term, kid_text')
      .then(({ data }) => {
        if (!alive || !data) return;
        setGlossary(
          new Map(data.map((g) => [g.term.toLowerCase(), { term: g.term, text: g.kid_text }])),
        );
      });
    return () => {
      alive = false;
    };
  }, [userId]);
  return <GlossaryContext.Provider value={glossary}>{children}</GlossaryContext.Provider>;
}

/** Cards shown one at a time from a ? (block 2, S2): a link under the explanation opens them. */
export interface ExplainCards {
  /** The link under the explanation, for example "Why save? Why invest? →". */
  label: string;
  /** Each card is a glossary entry, so Dad can reword it in Settings. */
  terms: string[];
}

/** A small "?" that explains a glossary term. Renders nothing if the term isn't in the glossary.
 * `live` adds lines worked out for her by the database (her own rate and figures), after the
 * glossary's words (Dad, 2026-10-26). `label` is the name this screen uses for the term. `cards` adds a link to a few cards, one at a time. */
export function Explain({
  term,
  label,
  light = false,
  live = [],
  cards,
}: {
  term: string;
  label?: string;
  light?: boolean;
  live?: string[];
  cards?: ExplainCards;
}) {
  const glossary = useContext(GlossaryContext);
  const [open, setOpen] = useState(false);
  // Which card is showing, or null for the explanation itself.
  const [card, setCard] = useState<number | null>(null);
  const id = useId();
  const closeRef = useRef<HTMLButtonElement>(null);
  const cardRef = useRef<HTMLHeadingElement>(null);
  const entry = glossary?.get(term.toLowerCase());
  // The cards only show once every one of them is in the glossary.
  const deck = cards?.terms.map((t) => glossary?.get(t.toLowerCase()));
  const ready = deck !== undefined && deck.every((c) => c !== undefined);

  const close = () => {
    setOpen(false);
    setCard(null);
  };

  useEffect(() => {
    if (!open) return;
    closeRef.current?.focus();
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        setOpen(false);
        setCard(null);
      }
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open]);

  // Each new card's title takes the focus, so a screen reader reads it from the top.
  useEffect(() => {
    if (card !== null) cardRef.current?.focus();
  }, [card]);

  if (!entry) return null;
  const name = label ?? entry.term;
  return (
    <>
      <button
        type="button"
        className={light ? 'explain explain--light' : 'explain'}
        aria-label={`What does "${name}" mean?`}
        aria-haspopup="dialog"
        onClick={() => setOpen(true)}
      >
        ?
      </button>
      {open && (
        <div className="explain__backdrop" onClick={close}>
          <div
            className="explain__card"
            role="dialog"
            aria-modal="true"
            aria-labelledby={`${id}-t`}
            onClick={(e) => e.stopPropagation()}
          >
            {card !== null && ready ? (
              <>
                <h2 id={`${id}-t`} ref={cardRef} tabIndex={-1}>
                  {deck[card]!.term}
                </h2>
                {paragraphs(deck[card]!.text).map((p) => (
                  <p key={p}>{p}</p>
                ))}
                {card < deck.length - 1 ? (
                  <button
                    type="button"
                    className="explain__close"
                    onClick={() => setCard(card + 1)}
                  >
                    Next
                  </button>
                ) : (
                  <button type="button" className="explain__close" onClick={close}>
                    Done
                  </button>
                )}
              </>
            ) : (
              <>
                <h2 id={`${id}-t`}>{name}</h2>
                <p>{entry.text}</p>
                {live.map((line) => (
                  <p key={line} className="explain__live">
                    {line}
                  </p>
                ))}
                {cards && ready && (
                  <button type="button" className="explain__more" onClick={() => setCard(0)}>
                    {cards.label}
                  </button>
                )}
                <button ref={closeRef} type="button" className="explain__close" onClick={close}>
                  Got it
                </button>
              </>
            )}
          </div>
        </div>
      )}
    </>
  );
}

// What if? (stage 11; its own tab since Dad, 2026-12-18): her total beside what the same money
// would be in one place. A look back, not a scorecard. Every figure comes from kid_what_if.
// It shows only while its switch is on (a link to it when it's off goes Home).
// Wording: docs/MESSAGES.md, "What if?".

import { Navigate } from 'react-router-dom';
import { Explain } from '../../components/Glossary';
import { Updating } from '../../components/Updating';
import { formatCents, type Cents } from '../../lib/money';
import { Loaded, useRpc } from '../graphs/graphLoad';
import { WORDS } from '../graphs/graphText';
import { useKid } from '../KidShell';
import { gicsGrowing, TEXT as LEARN } from '../learn/learnText';
import '../learn/Learn.css';
import '../home/Home.css';
import '../graphs/Graphs.css';

interface WhatIf {
  on: boolean;
  none?: boolean;
  actual_cents: Cents;
  savings_cents: Cents;
  gic_cents: Cents;
  gics_growing: number;
  nasdaq_cents: Cents;
}

export default function WhatIfPage() {
  const { view, summary } = useKid();
  return (
    <div className="graphs">
      <h1 className="graphs__title">{LEARN.whatIfTitle}</h1>
      <section className="card graph">
        <div className="graph__head">
          <p className="muted">{LEARN.whatIfIntro}</p>
          <ul className="graph__terms" aria-label={WORDS}>
            {LEARN.whatIfTerms.map((term) => (
              <li key={term}>
                {term}
                <Explain term={term} />
              </li>
            ))}
          </ul>
        </div>
        {summary.updating ? (
          <Updating updating>{null}</Updating>
        ) : (
          view.accountId && <Choices accountId={view.accountId} />
        )}
      </section>
    </div>
  );
}

function Choices({ accountId }: { accountId: string }) {
  const { view, summary } = useKid();
  const q = useRpc<WhatIf>('kid_what_if', { p_account_id: accountId });
  const basic = summary.viewMode === 'basic';
  return (
    <Loaded q={q} empty={() => false}>
      {(d) =>
        !d.on ? (
          <Navigate to={view.base} replace />
        ) : d.none ? (
          <p className="graph__msg">{LEARN.whatIfNone}</p>
        ) : (
          <div className="whatif">
            <ul className="whatif__list">
              {(
                [
                  [LEARN.whatIfYours, d.actual_cents, true, null],
                  [LEARN.whatIfSavings, d.savings_cents, false, null],
                  [LEARN.whatIfGics, d.gic_cents, false, gicsGrowing(Number(d.gics_growing))],
                  [LEARN.whatIfNasdaq, d.nasdaq_cents, false, null],
                ] as [string, Cents, boolean, string | null][]
              ).map(([name, cents, yours, note]) => (
                <li key={name} className={yours ? 'whatif__row whatif__row--yours' : 'whatif__row'}>
                  <span className="whatif__name">{name}</span>
                  <span className="whatif__amount">{formatCents(cents)}</span>
                  {note && <p className="whatif__note">{note}</p>}
                </li>
              ))}
            </ul>
            <p>{LEARN.whatIfClose}</p>
            {!basic && (
              <details className="whatif__how">
                <summary>{LEARN.whatIfHow}</summary>
                <ul>
                  {LEARN.whatIfHowLines.map((l) => (
                    <li key={l}>{l}</li>
                  ))}
                </ul>
              </details>
            )}
          </div>
        )
      }
    </Loaded>
  );
}

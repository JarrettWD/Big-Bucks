// Home: what she has, what needs her, and what happened lately.
//
//   hero        total worth
//   banner      a matured GIC to choose for, and the newest unread notice ("Got it")
//   me          her avatar, "Make it yours" and her badges (Stage 10, when switched on)
//   goal        her savings goal from the Wish List, when she has one (Stage 9)
//   savings     with what's on hold and free to use, and today's rate
//   GICs        each one, with its locked rate and when it's ready
//   funds       her mix and all three funds' last market day, with sparklines
//   activity    the last 5 lines, and "See all"
//
// All wording is in docs/MESSAGES.md §7. One column on phones, two from 840 px.

import { useState } from 'react';
import { Link } from 'react-router-dom';
import { Explain } from '../../components/Glossary';
import { WHY_CARDS } from './whyCards';
import { fundLabel } from '../fundNames';
import { daysBetween, formatDate, formatPct, formatRate, termLabel } from '../../lib/format';
import { formatCents } from '../../lib/money';
import { useKid } from '../KidShell';
import { kidMarkRead, useKidView } from '../kidView';
import { interestLines, useRateHelp } from '../rateHelp';
import { SetupBanner, WhatsNew } from '../onboarding/HomeOnboarding';
import { MeCard } from '../look/MeCard';
import { GoalCard } from '../wishlist/GoalCard';
import {
  FundsInflation,
  GicInflation,
  InflationProvider,
  SavingsInflation,
  TotalInflation,
} from '../learn/Inflation';
import { TEXT as LEARN } from '../learn/learnText';
import { ModeSwitch } from '../learn/ModeSwitch';
import { GIC_TIME_UP, gicGoesToSavings } from '../deadlineText';
import { ActivityList } from './ActivityList';
import { Sparkline } from './Sparkline';
import { isWaiting, useHome, type Cents, type Fund, type Gic, type HomeData } from './useHome';
import './Home.css';

export default function Home() {
  const { view, summary } = useKid();
  const { data, error, reload } = useHome(view);

  if (error && !data)
    return (
      <div className="home">
        <section className="card">
          <p>Big Bucks couldn't load your money just now. Please try again in a minute.</p>
          <button type="button" className="btn" onClick={reload}>
            Try again
          </button>
        </section>
      </div>
    );
  if (!data) return <div className="home" aria-busy="true" aria-label="Loading your money" />;

  const refreshAll = () => {
    reload();
    summary.reload();
  };
  const year = Number(data.today.slice(0, 4));

  // Stage 11: the simpler view (big numbers, fewer cards), when she has chosen it.
  if (summary.viewMode === 'basic')
    return <BasicHome data={data} year={year} refreshAll={refreshAll} />;

  return (
    <InflationProvider year={year}>
      {(toggle) => (
        <div className="home">
          <section className="hero" aria-labelledby="h-total">
            <h1 id="h-total" className="hero__label">
              Total worth <Explain term="Total worth" light cards={WHY_CARDS} />
            </h1>
            <Money
              cents={data.balances.total_worth_cents}
              updating={data.updating}
              className="hero__amount"
            />
            <p className="hero__tag">Watch your bucks grow.</p>
            {toggle}
            <TotalInflation />
          </section>
          {/* Everything that needs her, stacked in the banner's place. */}
          <div className="home__top">
            <SetupBanner />
            <WhatsNew />
            <Banner data={data} year={year} onChange={refreshAll} />
          </div>
          <MeCard />
          {data.goal && <GoalCard goal={data.goal} />}
          <SavingsCard data={data} year={year} />
          <GicCard data={data} year={year} />
          <FundsCard data={data} year={year} />
          <section className="card home__activity" aria-labelledby="h-activity">
            <div className="card__head">
              <h2 id="h-activity" className="card__title">
                Recent activity
              </h2>
            </div>
            <ActivityList rows={data.activity} thisYear={year} />
            {data.activity.length > 0 && (
              <Link className="btn btn--soft" to={`${view.base}/history`}>
                See all
              </Link>
            )}
          </section>
          <LearnFooter />
        </div>
      )}
    </InflationProvider>
  );
}

/** Stage 11: her statements link and the view switch, at the bottom of Home (both modes). */
function LearnFooter() {
  const { view, summary } = useKid();
  if (!summary.features.statements && !summary.features.viewmodes) return null;
  return (
    <div className="home__learn">
      {summary.features.statements && (
        <Link className="btn btn--soft" to={`${view.base}/statements`}>
          {LEARN.statementsLink}
        </Link>
      )}
      <ModeSwitch />
    </div>
  );
}

/** Stage 11: the simpler view. Big numbers, her three options as three big lines, fewer cards. */
function BasicHome({
  data,
  year,
  refreshAll,
}: {
  data: HomeData;
  year: number;
  refreshAll: () => void;
}) {
  const view = useKidView();
  const b = data.balances;
  const lines: [string, string, Cents][] = [
    ['🐷', 'Savings', b.savings_cents],
    ['🔒', 'GICs', b.gic_cents],
    ['📈', 'Stock funds', b.stock_value_cents],
  ];
  return (
    <div className="home home--single home--basic">
      <section className="hero hero--basic" aria-labelledby="h-total">
        <h1 id="h-total" className="hero__label">
          Total worth <Explain term="Total worth" light cards={WHY_CARDS} />
        </h1>
        <Money cents={b.total_worth_cents} updating={data.updating} className="hero__amount" />
      </section>
      <div className="home__top">
        <SetupBanner />
        <WhatsNew />
        <Banner data={data} year={year} onChange={refreshAll} />
      </div>
      <MeCard />
      {data.goal && <GoalCard goal={data.goal} />}
      <section className="card" aria-labelledby="h-basic-money">
        <h2 id="h-basic-money" className="card__title">
          Your money
        </h2>
        <ul className="basic__lines">
          {lines.map(([icon, name, cents]) => (
            <li key={name} className="basic__line">
              <span className="basic__name">
                <span aria-hidden="true">{icon} </span>
                {name}
              </span>
              <span className="basic__amount">
                {data.updating ? 'Updating…' : formatCents(cents)}
              </span>
            </li>
          ))}
        </ul>
      </section>
      <section className="card" aria-labelledby="h-activity">
        <h2 id="h-activity" className="card__title">
          Recent activity
        </h2>
        <ActivityList rows={data.activity.slice(0, 3)} thisYear={year} />
        {data.activity.length > 0 && (
          <Link className="btn btn--soft" to={`${view.base}/history`}>
            See all
          </Link>
        )}
      </section>
      <LearnFooter />
    </div>
  );
}

/** An amount, or "Updating…" while the nightly check is fixing something. */
function Money({
  cents,
  updating,
  className,
}: {
  cents: Cents;
  updating: boolean;
  className?: string;
}) {
  if (updating)
    return (
      <p className={`${className ?? ''} money--updating`} role="status">
        Updating…
        <span className="money__why">
          Your numbers are being double-checked. They'll be back soon.
        </span>
      </p>
    );
  return <p className={className}>{formatCents(cents)}</p>;
}

function OptionIcon({ colour, icon }: { colour: string; icon: string }) {
  return (
    <span className="opt-icon" style={{ background: colour }} aria-hidden="true">
      {icon}
    </span>
  );
}

// ---------------------------------------------------------------- banner

function Banner({ data, year, onChange }: { data: HomeData; year: number; onChange: () => void }) {
  const view = useKidView();
  const waiting = data.gics.filter(isWaiting);
  // A GIC's "ready" notice isn't repeated here: a waiting GIC has its own card,
  // and one already chosen for needs nothing. Newest notice first, one at a time.
  const notices = data.notices.filter((n) => n.type !== 'gic_maturity');
  const shown = notices.slice(0, 1);
  const [busy, setBusy] = useState<number | null>(null);

  if (waiting.length === 0 && shown.length === 0) return null;

  const gotIt = async (id: number) => {
    setBusy(id);
    await kidMarkRead(view, [id]);
    setBusy(null);
    onChange();
  };

  return (
    <section className="banner" aria-label="Things for you">
      {waiting.map((g) =>
        g.choice_over ? (
          // Block 1, item 4: her days to choose are over; the card stays until the run moves it.
          <div key={g.gic_id} className="banner__card banner__card--over">
            <p className="banner__title" id={`gic-over-${g.gic_id}`}>
              <span aria-hidden="true">⏰ </span>
              {GIC_TIME_UP}
            </p>
            <p>{gicGoesToSavings(g.balance_cents)}</p>
            <button
              type="button"
              className="btn btn--gold"
              disabled
              aria-describedby={`gic-over-${g.gic_id}`}
            >
              Choose what's next
            </button>
          </div>
        ) : (
          <div key={g.gic_id} className="banner__card banner__card--celebrate">
            <p className="banner__title">
              <span aria-hidden="true">🎉 </span>Your GIC grew!
            </p>
            <p>
              Your {termLabel(g.term_months)} GIC earned {formatCents(g.interest_at_maturity_cents)}
              , so you now have <strong>{formatCents(g.balance_cents)}</strong>. Choose what happens
              next by <strong>{formatDate(g.choose_by!, year)}</strong>.
            </p>
            {view.viewing ? (
              <button
                type="button"
                className="btn btn--gold"
                disabled
                aria-describedby="viewing-banner"
              >
                Choose what's next
              </button>
            ) : (
              <Link className="btn btn--gold" to={`/kid/gic/${g.gic_id}`}>
                Choose what's next
              </Link>
            )}
          </div>
        ),
      )}
      {shown.map((n) => (
        <div key={n.id} className="banner__card">
          <p className="banner__title">{n.title}</p>
          {n.body && <p>{n.body}</p>}
          <button
            type="button"
            className="btn btn--soft"
            onClick={() => gotIt(n.id)}
            disabled={view.viewing || busy === n.id}
            aria-describedby={view.viewing ? 'viewing-banner' : undefined}
          >
            Got it
          </button>
        </div>
      ))}
      {notices.length > shown.length && (
        <Link className="banner__more" to={`${view.base}/notices`}>
          {notices.length - shown.length === 1
            ? '1 more new notice'
            : `${notices.length - shown.length} more new notices`}
        </Link>
      )}
    </section>
  );
}

// ---------------------------------------------------------------- savings

function SavingsCard({ data, year }: { data: HomeData; year: number }) {
  const b = data.balances;
  const rate = data.rates.find((r) => r.vehicle === 'savings');
  const help = useRateHelp(useKidView(), b.savings_cents);
  const held = Number(b.held_cents) > 0;
  return (
    <section className="card home__savings" aria-labelledby="h-savings">
      <div className="card__head">
        <OptionIcon colour="var(--opt-savings)" icon="🐷" />
        <h2 id="h-savings" className="card__title">
          Savings <Explain term="Savings account" />
        </h2>
      </div>
      <Money cents={b.savings_cents} updating={data.updating} className="card__amount" />
      {held && !data.updating && (
        <dl className="pairs">
          <div>
            <dt>
              On hold <Explain term="On hold" />
            </dt>
            <dd>{formatCents(b.held_cents)}</dd>
          </div>
          <div>
            <dt>
              Free to use <Explain term="Available" />
            </dt>
            <dd>{formatCents(b.available_cents)}</dd>
          </div>
        </dl>
      )}
      <SavingsInflation />
      {rate && (
        <p className="card__note">
          Earning <strong>{formatRate(rate.rate)}</strong> a year{' '}
          <Explain term="Interest rate" live={interestLines(help)} />
          {rate.next_rate && rate.next_effective && (
            <>
              <br />
              Changing to {formatRate(rate.next_rate)} on {formatDate(rate.next_effective, year)}
            </>
          )}
        </p>
      )}
    </section>
  );
}

// ---------------------------------------------------------------- GICs

function GicCard({ data, year }: { data: HomeData; year: number }) {
  return (
    <section className="card home__gics" aria-labelledby="h-gics">
      <div className="card__head">
        <OptionIcon colour="var(--opt-gic)" icon="🔒" />
        <h2 id="h-gics" className="card__title">
          GICs <Explain term="GIC" />
        </h2>
      </div>
      <Money cents={data.balances.gic_cents} updating={data.updating} className="card__amount" />
      {data.gics.length === 0 ? (
        <p className="muted">
          No GICs right now. A GIC locks your money away for a while and pays more interest than
          savings.
        </p>
      ) : (
        <ul className="gics">
          {data.gics.map((g) => (
            <GicRow key={g.gic_id} g={g} today={data.today} year={year} updating={data.updating} />
          ))}
        </ul>
      )}
    </section>
  );
}

function GicRow({
  g,
  today,
  year,
  updating,
}: {
  g: Gic;
  today: string;
  year: number;
  updating: boolean;
}) {
  const view = useKidView();
  const waiting = isWaiting(g);
  const total = daysBetween(g.start_date, g.maturity_date);
  const done = Math.min(Math.max(daysBetween(g.start_date, today), 0), total);
  const left = total - done;
  const pct = total > 0 ? Math.round((done / total) * 100) : 100;
  return (
    <li className="gic">
      <div className="gic__top">
        <span className="gic__amount">{updating ? 'Updating…' : formatCents(g.balance_cents)}</span>
        <span className="gic__terms">
          {termLabel(g.term_months)} at {formatRate(g.rate)}
        </span>
      </div>
      {waiting && g.choice_over ? (
        // Block 1, item 4: her days to choose are over; tonight's run moves it to savings.
        <div className="gic__ready gic__ready--over">
          <span id={`gic-row-over-${g.gic_id}`}>
            <span aria-hidden="true">⏰ </span>
            {GIC_TIME_UP} {gicGoesToSavings(g.balance_cents)}
          </span>
          <button
            type="button"
            className="btn btn--small"
            disabled
            aria-describedby={`gic-row-over-${g.gic_id}`}
          >
            Choose
          </button>
        </div>
      ) : waiting ? (
        <div className="gic__ready">
          <span>
            <span aria-hidden="true">🎉 </span>Ready now!
          </span>
          {view.viewing ? (
            <button
              type="button"
              className="btn btn--small"
              disabled
              aria-describedby="viewing-banner"
            >
              Choose
            </button>
          ) : (
            <Link className="btn btn--small" to={`/kid/gic/${g.gic_id}`}>
              Choose
            </Link>
          )}
        </div>
      ) : (
        <>
          <div
            className="progress"
            role="progressbar"
            aria-label={`${termLabel(g.term_months)} GIC`}
            aria-valuemin={0}
            aria-valuemax={100}
            aria-valuenow={pct}
            aria-valuetext={`${left} days to go`}
          >
            <span style={{ width: `${pct}%` }} />
          </div>
          <p className="gic__when">
            Ready {formatDate(g.maturity_date, year)} · {left === 1 ? '1 day' : `${left} days`} to
            go
            <br />
            Earns {formatCents(g.interest_at_maturity_cents)} by then
          </p>
          <GicInflation gicId={g.gic_id} />
        </>
      )}
    </li>
  );
}

// ---------------------------------------------------------------- funds

function FundsCard({ data, year }: { data: HomeData; year: number }) {
  const owned = data.funds.filter((f) => f.owned && f.mix_pct !== null);
  // The day all her funds have (the price fix, 2c), so the funds switch to a new day together.
  const lastDay =
    data.closeDays.last_market_day ?? data.funds.map((f) => f.latest_close_date).find(Boolean);
  return (
    <section className="card home__funds" aria-labelledby="h-funds">
      <div className="card__head">
        <OptionIcon colour="var(--bb-purple)" icon="📈" />
        <h2 id="h-funds" className="card__title">
          Stock funds <Explain term="Stock fund" />
        </h2>
      </div>
      <Money
        cents={data.balances.stock_value_cents}
        updating={data.updating}
        className="card__amount"
      />
      {owned.length > 0 && !data.updating && (
        <div className="mix">
          <p className="mix__label">
            Your mix <Explain term="Diversification" />
          </p>
          <div className="mix__bar" aria-hidden="true">
            {owned.map((f) => (
              <span key={f.fund_id} style={{ width: `${f.mix_pct}%`, background: f.colour }} />
            ))}
          </div>
          <ul className="mix__legend">
            {owned.map((f) => (
              <li key={f.fund_id}>
                <span className="dot" style={{ background: f.colour }} aria-hidden="true" />
                {fundLabel(f.fund_id, f.name)} {f.mix_pct}%
              </li>
            ))}
          </ul>
        </div>
      )}
      {lastDay && (
        <p className="funds__day">
          Last market day, {formatDate(lastDay, year)} <Explain term="Daily change" />
        </p>
      )}
      <ul className="funds">
        {data.funds.map((f) => (
          <FundRow
            key={f.fund_id}
            f={f}
            updating={data.updating}
            year={year}
            later={data.closeDays.later[f.fund_id] ?? null}
          />
        ))}
      </ul>
      <FundsInflation />
    </section>
  );
}

function FundRow({
  f,
  updating,
  year,
  later,
}: {
  f: Fund;
  updating: boolean;
  year: number;
  /** "Today's TSX close comes in later" (the price fix, 2c), or null. */
  later: string | null;
}) {
  const pct = f.day_change_pct === null ? null : String(f.day_change_pct);
  // Which day the change is for (Dad, 2026-11-03): "Up 0.62% on Nov 3".
  const on = f.latest_close_date ? ` on ${formatDate(f.latest_close_date, year)}` : '';
  const dir =
    pct === null ? null : pct.startsWith('-') ? 'down' : /^0(\.0+)?$/.test(pct) ? 'flat' : 'up';
  return (
    <li className="fund">
      <span className="dot dot--big" style={{ background: f.colour }} aria-hidden="true" />
      <span className="fund__text">
        <span className="fund__name">
          {fundLabel(f.fund_id, f.name)} <Explain term={fundLabel(f.fund_id, f.name)} />
        </span>
        <span className="fund__mine">
          {!f.owned
            ? "You don't own any yet"
            : updating
              ? 'Updating…'
              : `Yours: ${formatCents(f.value_cents)}`}
        </span>
        {later && <span className="fund__later">{later}</span>}
      </span>
      {dir && pct !== null && (
        <span className={`move move--${dir}`}>
          {dir === 'up' && (
            <>
              <span aria-hidden="true">▲ </span>Up {formatPct(pct, 2)}
              {on}
            </>
          )}
          {dir === 'down' && (
            <>
              <span aria-hidden="true">▼ </span>Down {formatPct(pct, 2)}
              {on}
            </>
          )}
          {dir === 'flat' && (
            <>
              <span aria-hidden="true">● </span>No change
              {on}
            </>
          )}
        </span>
      )}
      <Sparkline points={f.spark} colour={f.colour} />
    </li>
  );
}

# Big Bucks — Product Spec

The source of truth for what to build. Written by Dad as the app's framework; the final section, Build decisions, settles details for the builder.

## Purpose & learning goals

The app is a pretend bank and brokerage where Dad holds the real cash. It lets the two girls practise the trade-off between safety, patience and risk with money they actually care about.

By using it, each girl should be able to explain:

- **Liquidity:** savings is always available but pays the least.
- **Commitment:** a GIC pays more because you promise not to touch it, and a longer promise pays more still.
- **Risk and reward:** the stock fund can grow the most, but it can also lose money, and short-term swings are normal.
- **Compounding:** interest earns interest, so time matters as much as the amount.
- **Diversification:** splitting money across options smooths out the ride.

Success test: after 6 months, each girl can say why she picked her mix and what she would change.

## App layout & screens

Each girl's app has four tabs. It should look colourful and fun, with icons and badges, and be easy to navigate.

**App name and icon (decided): Big Bucks.** The icon is a gold dollar sign wearing moose antlers, with a pink zig-zag arrow climbing to the top right, on a purple rounded square with small sparkles. The pun: a buck has antlers, and bucks are dollars. Brand colours: purple #5B3FD1, gold #FFD166, pink #FF4F87, white, with Fredoka as the display font. Tagline: "Watch your bucks grow."

**Look and feel**

- Colourful, visually pleasing icons and badges.
- Every financial term has a small **?** that opens a brief, accurate, kid-friendly explanation (rate of return, interest, term, compounding frequency, index, GIC, and so on).
- Same colour for each option everywhere: savings, GICs and each of the three stock funds.
- **Make it hers:** each girl picks her own theme colour (from a set that keeps text readable) and a cute animal avatar, and can change them any time. The option colours (savings, GICs, each fund) stay fixed so graphs always read the same.
- **Animal avatars:** about 16 cute animals to choose from (fox, panda, koala, bunny, cat, puppy, owl, penguin, unicorn, tiger, frog, hedgehog and more), each on a circle in her theme colour. The set comes from Microsoft's free Fluent Emoji illustrations (MIT licence, bundled with the app). It includes a **moose** as a nod to the app's antlers, drawn in the Big Bucks style if the set doesn't have one.
- **Accessories unlocked by badges:** each badge unlocks something her avatar can wear, such as a party hat for her first GIC, sunglasses for holding a fund through a drop, a crown for reaching a goal, or a graduation cap for a GIC held to maturity. The fun is tied directly to good decisions.
- Her avatar appears on Home, on her badges and next to her questions to Dad.

**1. Home**

- Total worth at the top.
- Savings total.
- GIC total, with a breakdown of each GIC held (amount, rate, maturity date).
- Stock market total, with:
  - Investment mix across the Dow, Nasdaq-100 and TSX funds
  - Daily % change for each fund
  - A sparkline of the past 30 days for each fund
- **Action banner** when something needs her: a GIC has matured and she must choose what's next, or a request was approved or declined.
- **Recent activity:** a list of her deposits, trades, interest and approvals, newest first, with a "See all" link to her full history.

**2. Graphs**

- The graphs listed under Graphs & dashboards.

**3. Buy / Sell**

- Dropdowns to choose which option to move money *from* and *to*.
- Buy or sell selection.
- Amount entry, showing how much is available (money held by pending requests is excluded).
- Warnings based on the house rules, for example "Moving money out of this GIC before it matures means you lose all $4.20 of interest earned so far."
- A confirmation screen with a summary before she submits. Moves go through automatically; deposits and withdrawals go to Dad for approval.

**4. Wish List**

- She adds things she'd love to have: a name, rough price, an optional link and photo, and how much she wants it (1 to 5 stars). She can reorder the list any time.
- **Keep your eye on the prize:** each item shows how close her total worth is ("You're 40% of the way there") and, at current rates, roughly when she could afford it.
- **Still want it?** An item can become a savings goal only after it has been on the list for 7 days. The app asks "Still want this?", a gentle lesson in wants versus impulses.
- **Mom and Dad can see it**, and the tab says so plainly ("Mom and Dad can see your wish list"), so it's never a secret. That gives you birthday and Christmas ideas without asking.
- **Parent-only "Got it" marker:** you can quietly mark an item as bought, so the other parent doesn't buy it too. The girl never sees the marker, and she can still save for or remove the item.
- When she deletes an item or marks it "I got this", it moves to a Done list rather than disappearing.

**Parent view** is a separate screen set, only for the parent login (see Graphs & dashboards).

**Admin (parent) account: rate settings**

- **One simple screen** lists the current savings rate and every GIC term's rate (1M to 2Y). Tap a rate, type the new one, and save. No other screens or steps.
- **Effective date:** defaults to 7 days from today so the girls have time to react. A raise can start any day, including today; a cut can't start sooner than 7 days from today (decided 2026-10-04, see Build decisions).
- **Optional note** explaining why ("The Bank of Canada cut rates"), shown to the girls with the change.
- **Specials:** a toggle to make a rate limited-time, with a start and end date; it reverts to the regular rate automatically.
- **Preview before saving:** shows the old and new rate, the effective date, and a reminder that existing GICs keep their locked-in rate.
- **History:** every past change is listed with its date and note.
- **Deposit cap:** the same settings screen shows the cap (starting at $1,000 in net deposits per girl). Dad can raise or lower it for both girls at once, which keeps the rules fair. A raise can start right away; a lower cap needs 7 days' notice (decided 2026-10-04). Lowering it below what a girl has already deposited never takes money away; it only blocks new deposits until she is back under the cap. The girls get an in-app notice when the cap changes.
- **Inflation rate:** a setting (starting at 2.0%, the Bank of Canada's target) used by the inflation view. Dad can update it now and then to match the news.
- **Time to answer a request:** how long Dad has to say yes or no to a deposit or withdrawal before it's cancelled (7 days to start, 3 to 30). A change applies to new requests only, and the girls are told when it takes effect (see Build decisions).

**How the girls are notified (in the app)**

- As soon as Dad saves, each girl gets an in-app notice: a banner on her Home tab plus a badge on a notifications bell. It shows the old and new rate, when it takes effect and Dad's note. For example: "Savings rate drops from 2.0% to 1.5% on Nov 1. Tip: GICs bought before then keep today's rates."
- On the effective date, a second notice says the new rate is now live.
- Notices stay in her notifications list until she opens them, so none are missed.
- The parent dashboard shows whether each girl has seen the notice.
- Phone push notifications are a version 3 idea; in version 1, notices appear inside the app.

**Onboarding (first use, about 30 minutes together)**

1. A short, skippable tour of the four tabs and the three options, using the **?** explanations.
2. She picks her theme colour and avatar.
3. She adds a first wish-list item or goal.
4. **Account agreement:** the house rules shown in kid-friendly words; she and Dad both tap to sign, and the signed copy stays in her history.
5. **First real decision:** her first deposit lands in savings, and she chooses what to do with it, with Dad beside her.

New features added later get a one-screen "What's new" tour the first time she opens the app.

## Users, accounts & privacy

There are three roles, and each girl sees only her own money. The database enforces this with Supabase row-level security, not just the screens.

| Role | Who | Can see | Can do |
|---|---|---|---|
| Parent (admin) | Dad (Mom joins in version 2) | Every account, all history, all settings | Approve or reject requests, record cash in/out, change rates, correct mistakes |
| Investor | Older daughter | Her own balances, history and graphs | Request deposits, withdrawals, GIC purchases and moves between options |
| Investor | Younger daughter | Her own balances, history and graphs | Same as her sister |

- **Login (decided): username + PIN** for each girl. Supabase Auth doesn't offer this directly, so each username maps to a hidden, random email (for example kid-3f9a…@kids.local; real usernames are set at runtime, never in the repo), and her password is worked out from her PIN on the server (pre-launch audit: never the PIN itself; see Build decisions). Supabase needs at least 6 characters, so use 6-digit PINs.
- **Isolation:** every table row carries an `account_id`. RLS policies allow an investor to read only rows where `account_id` matches her own; the parent role reads everything.
- **No sibling comparison by default:** there is no leaderboard or shared view. If you ever want one (for example, a family "market day" review), it would be a parent-only screen.
- **Test accounts and feature switches:** Dad keeps a test-kid account that is marked as a test. It's invisible to the girls, left out of the liability total and never triggers alerts. Each new feature has an on/off switch that can be turned on for test accounts only, so Dad can try it on his phone before the girls see it.
- **Adding people later:** the model should allow more investor accounts (a cousin, for instance) without code changes.

## The three vehicles

Each option trades access for reward: savings is always available, GICs pay more for a promise not to touch the money, and the stock funds can grow the most but can also fall. The starting rates below are set so each option wins in some situations and loses in others: savings < GICs < the stock funds' long-run average. They are boosted above real bank rates so growth is visible on small balances. Dad can change them any time (see Rates & rate changes).

### 1. Savings account

- All new money lands here first, like a real bank.
- Withdraw or move out any time (after parent approval).
- Interest is calculated daily on the balance and paid monthly, shown as an "Interest paid" line.
- Starting rate: 2.0% per year (variable: Dad raises or cuts it occasionally).

### 2. GICs (the girls pick the term)

Each GIC is its own holding with a fixed rate locked in on the day it is bought. A girl can hold several at once, which naturally teaches laddering.

| Term | Starting rate (%/yr) | Early withdrawal |
|---|---|---|
| 1 month | 2.5 | Principal back, interest forfeited |
| 3 months | 3.0 | Principal back, interest forfeited |
| 6 months | 4.0 | Principal back, interest forfeited |
| 9 months | 4.5 | Principal back, interest forfeited |
| 1 year | 5.0 | Principal back, interest forfeited |
| 2 years | 6.0 | Principal back, interest forfeited |

- **Minimum purchase:** $10, so they can't scatter coins across 20 GICs.
- **Interest:** simple interest, paid at maturity.
- **At maturity**, the girl picks one of three: renew at the *current* rate for the same term, move to savings, or choose a new term. If she doesn't choose within 7 days, it moves to savings automatically.
- **Early withdrawal** is allowed for the whole GIC only (no partial breaks) and costs all interest earned. This is the lesson: breaking a promise has a price.

### 3. Stock market funds

Three funds to choose from: **Dow Jones** (steady: 30 big US companies), **Nasdaq-100** (the thrill ride: mostly big tech, with bigger ups and downs) and **TSX** (Canada's market). A girl can hold any mix of them.

**Expected return:** about 8–10% a year on average over the long run, but a fund can drop 20% or more in a bad stretch. The longest GIC (6%) is deliberately kept well below this, so choosing stocks is a real trade of safety for a higher expected reward. The Nasdaq-100 is the most tempting and the most volatile of the three: it has beaten the other two over long stretches, but it can fall much further (about a third in 2022, and about 80% in the 2000–02 dot-com crash).

- **Unit pricing:** each fund has a unit price that follows its index. Buying $100 when the fund's price is 420 buys 100 ÷ 420 = 0.238 units; value = units × today's close. Partial sells are allowed.
- **Settlement:** buys and sells price at the next market close, which teaches that markets aren't open 24/7. A request made Friday evening settles at Monday's close.
- **Sale proceeds** go to savings.
- **Price source:** use the ETFs that mirror each index, since free data plans often don't include the index values themselves: DIA (Dow), QQQ (Nasdaq-100) and XIC (TSX). Their returns are almost identical to the index.
- **Currency:** balances are always in Canadian dollars. For the Dow and Nasdaq-100 funds, the app uses only the % change, so there is no exchange-rate effect. The TSX is already in Canadian dollars.
- **Holidays:** the TSX closes on Canadian holidays and the US markets on US holidays, so each fund handles its own closed days.
- **Dividends:** all three indexes track price only and ignore dividends, so they understate real returns by roughly 1.5–3% a year. Decided: each fund pays a dividend every quarter as a "Dividend" line into savings, at a yearly yield Dad sets per fund (starting roughly Nasdaq-100 0.6%, Dow 1.8%, TSX 2.8%). This makes returns realistic and shows that the TSX pays more income.
- The value can and will fall below what was put in. That is the point.

## Rates & rate changes

Rates are stored as dated records, never overwritten, so history is always correct and the girls can see rates move like a real bank's.

- **Savings:** a new rate applies from its effective date onward. Interest before that date uses the old rate.
- **GICs:** a rate change affects only *new* purchases and renewals. Existing GICs keep the rate they were bought at. That is a key lesson: locking in a good rate protects you when rates drop.
- **Notice:** give 7 days' notice of a change as an in-app message (a raise can start sooner; a cut never can; see Build decisions) ("Savings rate drops to 1.5% on Nov 1"), so the girls can react, for example by buying a GIC before rates fall.
- **Who changes rates:** parent only, from a settings screen, with an effective date and an optional note explaining why ("The Bank of Canada cut rates").
- **Optional realism:** peg rates loosely to real Canadian bank rates each quarter, so rate changes line up with the news they may hear about.
- **Specials:** now and then, offer a limited-time rate (for example, a 1-year GIC at 6% for one week) so the girls learn to spot and weigh an offer.
- **Inverted-curve month:** rarely, make short terms pay more than long ones, as real markets sometimes do. It rewards reading the rate table instead of always picking the longest term.

**What the boosted rates cost Dad:** because the rates beat real banks, Dad pays the difference out of pocket. At $1,000 each with average returns of 3–5%, that's roughly $60–100 a year for both girls, more in a strong stock year (and less, or even a gain, in a bad one). The parent dashboard's liability total shows the running figure.

## Money flow: deposits, withdrawals, approvals

The girls request and Dad approves, because real cash is behind every number. The ledger only changes once money has actually changed hands.

**Request and approval flow:** the girl submits a request → the amount is held so it can't be used twice → Dad reviews it on the parent dashboard → Dad approves (and hands over or receives the cash) or declines with a reason → the ledger is updated.

A declined request keeps its reason ("Wait until after Christmas") so the girl learns why.

**Request types**

- **Deposit** (cash in): always into savings.
- **Withdrawal** (cash out): from savings only. To cash out of a GIC or stock fund, she first moves it to savings.
- **Move** between options, with no cash involved: savings → GIC, savings → stock fund, fund → savings, GIC → savings, and so on. Moves are approved automatically (stock moves still settle at the next close), and Dad is notified on the parent dashboard. Only deposits and withdrawals, where real cash changes hands, wait for Dad.

**Rules (decided)**

- Minimum amounts: $5 for savings, $10 for GICs and stock funds.
- **Deposit cap:** starts at $1,000 per girl in net deposits (deposits minus withdrawals), and Dad can change it from the admin account. Interest and gains can take her balance above it. The Buy / Sell screen shows how much room is left.
- New money lands in savings first.
- **Pending requests hold the money.** Money in a pending request can't be used for another one, so she can't request the same $50 twice.
- **Stock trading limit:** one trade per fund per day, buy or sell. She can act on each of the Dow, Nasdaq-100 and TSX funds once a day.
- **Cooling-off delay:** withdrawals wait 24 hours before Dad can approve them, to teach "sleep on it" before spending. Stock sells aren't delayed; they already wait for the next market close.
- **Warnings** on the Buy / Sell screen before she confirms: interest lost when breaking a GIC early, a stock fund worth less than she paid, or a trade that exceeds her available balance.

## Graphs & dashboards

The Graphs tab shows how each option has grown and teaches risk against reward. The Home tab's totals and sparklines are covered under App layout & screens.

**One row of four tabs** (Dad, 2026-12-18): Total worth, Mix, GICs and Funds. Growth by option is the card "How each option grew" on Total worth, sharing its time buttons. Money in vs money earned is part of Total worth. Compare the markets is at the bottom of Funds. Every kid sees all four, whatever her view on Home (Dad, 2027-01-02; the basic view had only Total worth and Mix).

| Graph | Type | What it teaches | Time ranges |
|---|---|---|---|
| Total worth over time | Her total worth (line) next to what she's put in, deposits minus withdrawals (grey step line), with the gap shaded (Dad, 2026-12-18; it was a stacked area, one colour per option). Grey stripes where it's below what she put in. A Worth / Earned switch shows just what her money earned, around a $0 line, which money in or out never moves | The gap is what her money earned | 1M, 3M, 1Y, All |
| Growth by option | One line per option (savings, GICs, each stock fund), % gain since first deposit | Risk vs reward side by side: smooth savings, stepped GICs, bumpy stocks | 1M, 3M, 1Y, All |
| Money in vs money earned | Part of Total worth over time since 2026-12-18 (it was two lines: total deposited vs current value) | The gap between them is what investing earned | All |
| My mix today | Donut: % in savings, GICs, Dow, Nasdaq-100, TSX | Diversification | Now |
| GIC ladder | Timeline bars, one per GIC, to its maturity date | When money unlocks | Next 24 months |
| Stock fund detail | Line of each fund's unit value, with her buy and sell points marked | Buying low and selling high is hard to time | 1M, 3M, 6M, since first purchase |

**Rate of return on stock funds** (1M, 3M, 6M, since first purchase) counts only gains and losses, not money deposited. Decided: her gain divided by what she paid for the units she holds, shown as both $ and %. The fund's own performance still shows on the fund charts.

**Growth by option** (decided 2026-10-03): time-weighted. Each day's change leaves out money moved in or out, so a deposit, a buy or a GIC bought from savings is never growth. Growth is interest for savings and GICs (a penalty counts as a loss), and for a fund its change in value plus the dividends it paid into savings. Each day is measured against the value at the end of the day before; on an option's first day, against the money that came in. A range starts at 0%. The fund detail's "1M, 3M, 6M" return uses the same measure; "since first purchase" stays as decided above (gain ÷ what she paid for the units she holds).

**Design notes**

- Use the same colour for each option everywhere.
- Show deposits and withdrawals as dots on the lines, so a jump from new money isn't mistaken for growth.
- Keep percentage and dollar views switchable: the younger girl may relate more to dollars, the older one to percentages.
- **Parent dashboard:** both girls' totals, pending requests to approve, upcoming GIC maturities, rate settings, and the total real cash you owe them (your "liability").

## Learning features

These turn a ledger into a teacher. The **?** explanations (App layout & screens) are in version 1, along with every feature below except the Rule of 72 calculator and market news cards, which wait for version 2.

- **What-if comparison:** "If you had put everything in savings / a 1-year GIC / the Nasdaq-100, you'd have $X today." It has its own tab at the bottom, What if? (Dad, 2026-12-18).
- **Market moves explained:** when any fund moves more than 2% in a day, show a one-line note that Dad can edit ("Big drop today. This happens a few times a year. Long-term, markets have recovered.").
- **Goals:** each girl names a goal ("Switch game, $450") and sees a progress bar plus a projected date at current rates.
- **Rule of 72 calculator:** "At 4%, your money doubles in about 18 years."
- **Monthly statement:** starting balance, deposits, withdrawals, interest and gains, and ending balance.
- **Age-appropriate views:** a simpler "basic" mode for the younger girl (big numbers, fewer cards on Home) and a detailed mode for the older one. Either can switch. Graphs is the same in both (Dad, 2027-01-02).
- **Reflection prompt:** after selling a stock fund, ask "Why did you sell?" and keep the answer in her history to revisit later.
- **Compare the markets:** with three funds, show how the Dow, Nasdaq-100 and TSX did over the same period, a natural lesson that markets differ.
- **Inflation view:** a toggle on Home and on each option that shows what her money will actually buy. For example: "Your $100 in savings grows to $102, but things cost 2% more, so it buys about the same as $100 does today." Savings suddenly looks less safe, and the stock funds' extra growth makes sense.
- **Market news cards:** (version 2, fully automatic) when a fund moves more than 2% in a day, the nightly job pulls that day's market headlines from the price service and an AI model writes a short, kid-level reason, labelled "Written by AI, may not be the whole story". Dad can edit or hide any card but never has to write one ("Tech companies fell after a big chipmaker's results disappointed"), so market moves connect to real news. Cards are saved so she can scroll back through what happened.

## Data model (Supabase)

One append-only ledger is the source of truth. Balances and graphs are calculated from it, never stored, so nothing can drift out of sync.

| Table | Purpose | Key fields |
|---|---|---|
| `profiles` | Links a login to a role | user_id, role (parent / investor), account_id, username, display_name |
| `accounts` | One per girl | id, name, created_at, is_test, view_mode (basic / detailed), theme_colour, avatar_animal, avatar_accessory, agreement_signed_at, onboarding_done_at |
| `funds` | The three stock funds | id (dow / nasdaq100 / tsx), name, proxy_symbol (DIA / QQQ / XIC), colour, dividend_yield |
| `requests` | What the girls ask for | id, account_id, type (deposit / withdraw / move), from_vehicle, to_vehicle, fund_id, gic_term, amount, status (pending / approved / declined / settled), held_amount, parent_note, reflection (her answer to "Why did you sell?"), created_at, decided_at |
| `transactions` | The ledger | id, account_id, vehicle (savings / gic / stock), fund_id, gic_id, type (deposit / withdraw / interest / transfer_in / transfer_out / penalty / dividend), amount_cents, units, unit_price, request_id, posted_at |
| `gic_holdings` | Each GIC bought | id, account_id, principal_cents, rate, term_months (1 / 3 / 6 / 9 / 12 / 24), start_date, maturity_date, status (active / matured / broken), maturity_choice |
| `rates` | Dated rate history | id, vehicle, gic_term, rate, effective_date, note |
| `fund_prices` | Daily close per fund | fund_id, date, close |
| `goals` | Savings goals | id, account_id, name, target_cents |
| `notes` | Market explainers and rate notices | id, date, fund_id, body, audience |
| `glossary` | The **?** explanations | term, kid_text |
| `settings` | Admin-editable app settings, dated like rates | id, key (deposit_cap_cents starting at 100000; inflation_rate starting at 2.0%; feature switches, each off, test accounts only, or everyone), value, effective_date, note, changed_by |
| `job_runs` | What each scheduled job completed, for catch-up and alerts | id, job (prices / settle / interest / monthly / gic_maturity / dividends / reconcile / backup), run_for_date, status (ok / failed / retrying), details, started_at, finished_at |
| `questions` | "Something looks wrong?" threads | id, account_id, transaction_id, message, parent_reply, status (open / answered), created_at, answered_at |
| `wishlist_items` | Each girl's wish list | id, account_id, name, price_cents, link, photo_url, stars (1–5), sort_order, status (wanted / goal / got_it / removed), parent_got_it (parent-only), created_at |
| `badges` | Badges each girl has earned | id, account_id, badge, unlocks_accessory, earned_at, related_transaction_id |
| `notifications` | In-app notices to each girl (rate changes, approvals, maturities) | id, account_id, type (rate_change / rate_live / request / gic_maturity), title, body, related_rate_id, created_at, read_at |

- **Money as integers:** store cents (bigint), not decimals, to avoid rounding errors. Units can be decimals.
- **Corrections:** never edit or delete a ledger row. Post a reversing or correcting entry, just like real accounting (Dad's "Fix a mistake", see Build decisions). The database enforces this: no role, not even the parent, can update or delete rows in `transactions`, `rates` or `settings`.
- **Available balance** = balance minus money held by pending requests.
- **Views:** a database view such as `daily_balances` calculates each account's value per vehicle and fund per day for the graphs.
- **RLS:** investors can select rows where account_id is their own and insert only into `requests`. The parent can do everything. Only the server writes to `transactions`.

## Tech stack & automation

Use the same stack as Dad's existing food inventory app (React PWA on GitHub Pages, Supabase backend), so there is nothing new to learn or host.

| Piece | Choice | Notes |
|---|---|---|
| Front end | React PWA | Installable on Android phones and tablets from Chrome; works on the girls' devices |
| Charts | Recharts or Chart.js | Both handle line, stacked area, donut and sparkline charts |
| Hosting | GitHub Pages | Same as the food app |
| Database and auth | Supabase (new project) | Keep it separate from the food app's project |
| Fund prices | Free market-data API, such as Alpha Vantage or Finnhub, using DIA, QQQ and XIC | 3 lookups a day is well within free limits; API key lives only in the Edge Function, never in the app |
| Scheduled jobs | Supabase Edge Function + pg_cron | See below |
| Avatars | Microsoft Fluent Emoji animals, plus accessory overlays | Free under the MIT licence; bundled with the app, so no outside service is needed |

**Nightly job (after the markets close at 4:00 pm Toronto time, which is 2:00 or 3:00 pm in Alberta; runs at 4:30 pm Alberta time all year)**

1. Fetch each fund's close and save it to `fund_prices`. If that fund's market was closed (weekend or its own holiday), reuse its last close.
2. Settle pending stock buys and sells at that fund's close.
3. Accrue savings interest for the day.

**Monthly and maturity jobs**

- On the 1st: post the month's savings interest as a transaction and create statements.
- Daily: mature any GICs due today, post their interest, and show the girl the action banner to choose what's next. After 7 days with no choice, move the money to savings.
- Quarterly (first business day of Jan, Apr, Jul, Oct): pay each stock fund's dividend, a quarter of its yearly yield on her holding's value, into savings.

**Backfill:** load a year or two of historical closes for all three funds on setup, so graphs and what-ifs work from day one.

**Backups & data protection (decided)**

The ledger is a record of real money owed, so history must never be lost. The plan follows the 3-2-1 rule: three copies, on two different services, with one away from Supabase. Supabase's free tier has no automatic backups, so every copy below is our own.

1. **Protect history inside the database.** The ledger, rate history and settings are append-only, and the database itself enforces it: no role, not even the parent, can update or delete rows in `transactions`, `rates` or `settings`. Mistakes are fixed with reversing entries. This guards against app bugs and slips, which are more likely than Supabase losing data.
2. **Daily automatic backup to a private GitHub repo.** A scheduled GitHub Action runs `supabase db dump` (the full schema and data as SQL; in the build, pg_dump itself with a read-only login: see Build decisions, "Backups and data protection") and exports each table as CSV, then commits them. Git keeps every version, so any past day can be recovered. The same run also makes a normal app request through the API. Supabase counts outside requests like these as activity (its docs don't say whether internal scheduled jobs count), so the project gets two outside hits every day and won't pause, even if the girls don't open the app for weeks. The database connection string lives only in GitHub secrets; use the session pooler string, since the direct connection may not work from GitHub's runners.
3. **A second copy on your own computer.** A scheduled job on your computer pulls the GitHub repo into a folder synced to iCloud or OneDrive. That puts a copy with a different provider, which also survives losing GitHub access.
4. **Download backup button** on the parent Settings screen (decided 2026-10-04): one tap exports every table as a zip of CSV and JSON. Use it before big changes such as a rate change or a correction.
5. **Know when a backup fails.** GitHub emails you if the daily run fails, and the run also fails on purpose if the export is empty or has fewer ledger rows than the day before.
6. **Test a restore every few months.** Restore the latest dump into the local copy of Supabase on Dad's computer and check that each girl's balances match the live app. A backup that has never been restored isn't proven.

Retention: keep everything. Nothing is ever pruned, and the files stay small for years. If you ever want managed backups, Supabase's Pro plan (about US$25/month) adds daily backups, but the plan above does not depend on it.

## Reliability & fairness safeguards

The girls will only trust Big Bucks, and stay interested, if the numbers are always right. These rules make sure a bug, an outage or a missed day never short-changes them.

**Every money calculation is exact and in her favour**

- **One place does the maths.** Interest, dividends, penalties and trades are calculated only by server-side database functions, never in the app on a phone. Each one runs as a single database transaction, so it either fully happens or doesn't happen at all.
- **Rounding favours the girl.** Interest accrues daily in fractions of a cent and is rounded only when it's posted. Any rounding goes up to the next cent, never down.
- **Clear day-count rule:** interest uses actual days out of 365 (366 in a leap year), and every date is in Alberta time (UTC−6 all year from Nov 1, 2026), so "today" means the same thing everywhere.
- **Weekends and holidays:** a GIC that matures on a weekend or holiday still matures that day, with interest to that day. A trade waits for the fund's next real market close.

**Nothing is ever missed or counted twice**

- **Catch-up jobs.** Each nightly, monthly and quarterly job records the last day it completed. When it runs, it processes every day since then in order, so a paused project, an outage or a failed run is filled in automatically the next time.
- **Never twice.** Each posting has a unique key (account, type, date), and the database rejects a duplicate, so a job that runs twice or retries can't double-pay or double-charge.
- **No stale prices.** If the price service is down, the job retries. A trade never settles on an old or guessed price; it waits for the real close for its day, which is backfilled once available.
- **Fund events:** if a fund's ETF splits, the job adjusts units so her holding's value doesn't change.
- **Stale requests:** a deposit or withdrawal Dad hasn't answered in time expires, and the held money is released, with a notice explaining why. How long Dad has is a setting (7 days to start; see Build decisions).

**Daily checks, with alerts to Dad**

- **Reconciliation every night:** for each girl, recalculate every balance from the ledger and compare with what the app shows; check that total cash in, minus cash out, plus earnings equals her total worth; and confirm every active GIC and fund holding adds up.
- **Health alert:** any failed job, missing price, mismatch or backup problem sends Dad an alert on the parent dashboard and by email the same day. The girls never see a wrong number while it's investigated; the affected figure shows "Updating…" instead.

**Transparency the girls can check**

- **"How was this calculated?"** on every interest, dividend and penalty line shows the working, for example "$250.00 × 2.0% × 30/365 = $0.42".
- **"Something looks wrong?" button** on any line sends Dad a flagged question with that line attached. He answers in the app, and the thread stays in her history.
- **Errors are corrected in her favour, openly.** If a mistake is ever found, a correcting entry is posted with a plain note explaining it, never a silent change.

**Tested before the girls use it**

- **A test suite of known answers:** for example, $100 at 5% for a 1-year GIC = exactly $105.00, a broken GIC pays $0 interest, and a trade at a known close buys an exact number of units. Every change to the app must pass these before it goes live.
- **Time machine in a test copy:** a local copy of Supabase on Dad's computer (the free Supabase CLI) can fast-forward a simulated year in minutes (rate changes, maturities, dividends, a market crash, a missed week) to prove the numbers hold up.
- **Security tests:** automated checks that one girl can never see or change the other's data, and that nobody can edit history.
- **Login protection:** after 5 wrong PINs, a girl's login locks for 15 minutes and Dad is notified. The parent login uses a strong password plus a second factor.

**Keeping them excited**

- **Badges reward good decisions, never activity** (version 1). Examples: first GIC, a GIC held to maturity, holding a fund through a 10% drop, a GIC ladder with three or more rungs, first dollar of interest, reaching a goal. There are no daily streaks, trade counts or rewards for checking the app, which would teach the opposite of patience.
- **Weekly recap** (version 2): a short Sunday summary of what her money earned that week and what's coming up, such as a GIC maturing.

## House rules & edge cases

Agree on these with the girls before the first deposit. A written "account agreement" they sign makes it feel real.

- **Losses are real.** If the stock fund is down when she sells, she gets less. Without this, the risk lesson disappears.
- **Gifts and allowance.** Decide whether birthday money or allowance can go straight in (within the deposit cap). There is no matching bonus; the boosted rates already make growth visible.
- **Fairness.** Same rates and rules for both girls, even though they have separate accounts.
- **Market crashes.** Talk through in advance what a 20% drop would look like in dollars, so it isn't a shock.
- **Data safety.** Keep backups (see Tech stack); this is effectively a record of money you owe.

## Decisions & phasing

Build a small version 1 that the girls use for a month, then add features based on what they actually do.

**Launch plan (decided): Dad's solo beta, then a staged rollout.**

1. **Solo beta.** Before the girls see anything, Dad builds and tests all of version 1 (both phases) himself with pretend test-kid accounts, working through `docs/ACCEPTANCE.md`.
2. **Both sides on one Android phone.** Install the app from Chrome ("Install app" or "Add to Home screen") and sign in as a test kid. Because the installed app shares Chrome's sign-in, open the admin side in a second browser such as Firefox or Samsung Internet. Flip between them to request as a kid and approve as admin.
3. **Where the beta lives.** Supabase's free plan allows two active projects, and the food inventory app already uses one. So the known-answer tests, time machine and restore tests run in a local copy of Supabase on Dad's computer (the free Supabase CLI), and the solo beta uses the real Big Bucks project with test accounts. Just before the girls' launch, the database is reset to a clean start so no test history remains.
4. **A try-it session with each girl** just before launch, watching what confuses her. Fix those first.
5. **The girls' launch:** a polished, complete version 1 at the $1,000 cap, followed by the first monthly money meeting.
6. **Version 2 features arrive over time as surprises**, each with a "What's new" tour. Each one is switched on for Dad's test account first and tried there before the girls get it.

**Decided**

- GIC terms: 1, 3, 6, 9, 12 and 24 months
- Starting rates: savings 2.0%; GICs 2.5% (1M), 3.0% (3M), 4.0% (6M), 4.5% (9M), 5.0% (12M), 6.0% (24M); stock funds follow their index (about 8–10% long-run)
- Minimums: $5 savings, $10 GICs and stock funds
- Login: username + 6-digit PIN
- New money lands in savings first
- Three stock funds: Dow, Nasdaq-100, TSX
- Stock trading limit: one trade (buy or sell) per fund per day
- Stock rate of return: her gain vs what she paid for the units she holds, in $ and %
- Moves between options auto-approve, with Dad notified; only deposits and withdrawals need Dad's approval
- Cooling-off: cash withdrawals wait 24 hours before Dad can approve
- Dividends: paid quarterly into savings at each fund's yield
- Deposit cap: starts at $1,000 net deposits per girl, changeable from the admin account; no matching bonus
- Version 1 learning features: market moves explained, goals, reflection prompt, what-if comparison, compare the markets, monthly statements, basic / detailed modes
- Hosting: Supabase free tier. Backups: database-enforced append-only history, daily export to a private GitHub repo, a synced copy on your computer, a Download backup button, failure alerts and a restore test every few months
- Four tabs: Home, Graphs, Buy / Sell, Wish List (visible to Mom and Dad, with a parent-only "Got it" marker)
- Inflation view (starting at 2.0%); automatic AI market news cards moved to version 2
- Badges reward good decisions, never activity or streaks
- Each girl picks her theme colour and a cute animal avatar (Fluent Emoji set plus a moose), with accessories unlocked by badges
- Onboarding tour with an in-app account agreement
- Dad's solo beta on an Android phone first; the girls get a complete version 1, then version 2 features arrive as surprises
- Build in two phases, the core first and then the fun layer, both tested in the solo beta
- Mom gets her own admin login in version 2, after phase 1's bugs are worked out

**Version 1, phase 1: the core, built and tested first**

1. Logins and separate accounts with RLS, plus login protection
2. Savings, GICs with every term, and the three stock funds, including quarterly dividends
3. Buy / Sell screen with warnings, request and approval flow, pending holds and the cooling-off delay
4. Scheduled jobs with catch-up and duplicate protection: prices, settlement, interest, GIC maturity and dividends
5. Home tab: totals, GIC breakdown, fund mix, daily % change, 30-day sparklines, action banner, recent activity and notifications
6. Graphs tab: all six graphs under Graphs & dashboards (total worth over time, growth by option, money in vs money earned, my mix today, GIC ladder, stock fund detail), with the standard market-move note (decided 2026-10-03: all six in version 1)
7. **?** explanations, "How was this calculated?" and "Something looks wrong?"
8. Parent dashboard: approvals, plus admin settings for rates, specials, the deposit cap and inflation
9. Safeguards: nightly reconciliation with alerts, backups (daily export, synced local copy, Download backup button), append-only history, and the test suite with its time machine
10. Onboarding tour and in-app account agreement

**Version 1, phase 2: the fun layer, built and tested in the solo beta and included at the girls' launch**

1. Wish List tab
2. Theme colours, animal avatars, badges and badge-unlocked accessories
3. Inflation view
4. Learning features: goals, reflection prompt, what-if comparison, compare the markets
5. Monthly statements and basic / detailed modes

**Version 2**

- Rule of 72 calculator
- Weekly recap
- Automatic market news cards (market headlines plus a short AI summary on big-move days; a small API cost, likely pennies a month)
- **Mom's admin login**, once phase 1's bugs are worked out, including the parent-only "Got it" marker on the wish lists
- **Give jar:** a fourth option for money set aside for a charity or cause she chooses, with a small match from Dad
- **Borrowing from the Bank of Dad:** borrow toward a wish-list item and pay it back with interest, so she feels interest working against her
- **Cancel a waiting request:** a kid can cancel her own deposit, withdrawal or trade while it's still waiting, which releases any hold. (In version 1, Buy / Sell lists her waiting requests read-only.)

**Version 3 (ideas)**

- A "family market day" review screen
- Push notifications for GIC maturities and approvals (on Android, these work once the app is installed from Chrome)
- **"Up next" goals** (Dad, 2026-10-25; revisit after the girls have used the Wish List for a few weeks): one main goal with the progress bar, plus up to two wishes she orders as "Up next". When the main goal is bought, the next one moves up. The same savings must never count toward more than one goal.
- **A one-month look-back on each reflection** (Dad, 2026-11-03): a month after each sale with a reflection, "You sold because {reason}. Since then the {fund} went up/down {x}%." It celebrates thinking it through and never judges the choice.

## Testing and launch gates

The acceptance checklist is `docs/ACCEPTANCE.md`. Dad's beta test plan (setup, week-by-week script, bug log) lives outside the repo.

## Build decisions

These settle details the sections above leave open. Where they differ from an earlier section, this section wins.

### Time and dates

- All dates are in Alberta time. "Today" comes from `app_today()` and "now" from `app_now()`.
- **Alberta's time rule is pinned in the database.** Alberta's Official Time Act (2026) keeps the province on UTC−6 all year from November 1, 2026. The database works this out with its own rule (`edmonton_local()` and `edmonton_at()`) rather than each server's time-zone data, which may be out of date. The browser never turns a time into a date: every date it shows comes from the database. `check_time_rules()` confirms a server agrees.
- **If Alberta's time rule ever changes again:** write a new migration that replaces the pinned rule (`edmonton_local()` and `edmonton_at()`), update the time machine's reference model to match, then run the tests and `npm run timemachine` before deploying.
- **Market closes are set in Toronto time** (4:00 pm, or 1:00 pm on an early close) and converted to Alberta time, never hard-coded in Alberta time. In Alberta a close is 2:00 pm (early: 11:00 am) from the second Sunday in March to the first Sunday in November, and 3:00 pm (early: 12:00 pm) the rest of the year.
- **The nightly run is at 4:30 pm Alberta time, all year**, at least 90 minutes after the latest close.
- In local development, a `clock_override` setting moves the clock for the time machine. Production ignores it.

### Interest

- **Savings:** every day accrues the end-of-day savings balance (including money held by pending requests) × that day's savings rate ÷ the number of days in that calendar year (365 or 366). Accruals are stored as fractional cents (`interest_accruals`, one row per account per day). On the 1st, the previous month's total is posted as one "Interest paid" transaction, rounded up to the cent.
- **GICs:** simple interest by term: principal × locked rate × term months ÷ 12, rounded up to the cent, posted at maturity. This makes $100 at 5% for 1 year exactly $105.00 and $100 at 2.5% for 1 month $0.21 (0.2083, rounded up). A broken GIC pays $0.
- **Maturity date** = start date plus the term in calendar months, same day of the month, moved back to the month's last day when needed (Jan 31 + 1 month = Feb 28, or Feb 29 in a leap year). Weekends and holidays don't move it.
- **At maturity**, the whole matured amount (principal + interest) follows her choice. Renewing buys a new GIC with all of it at the current rate, which is how compounding shows up.
- **"How was this calculated?"** shows the matching working: for savings, the month's daily accruals summed ("Your balance earned $0.0137 a day for 30 days = $0.41, rounded up to $0.42"); for a GIC, "$100.00 × 5.0% × 12/12 = $5.00".

### Moves, requests and holds

- **Every move goes through savings:** savings → GIC, savings → fund, GIC → savings, fund → savings. Fund → GIC takes two steps. This keeps the rules simple and matches "money lands in savings".
- **Deposits** hold nothing (the money isn't in yet) but count toward the cap while pending: net deposits (approved deposits − approved withdrawals) + pending deposits + the new amount must not exceed the cap.
- **Withdrawals** hold the amount in savings; Dad can approve only 24 hours after the request.
- **Deposits and withdrawals** expire if Dad hasn't answered in time, releasing any hold, with a notice saying how long the request waited. **How long is a parent setting** (decided 2026-10-04), `request_expiry_days`: 7 days to start, whole days from 3 to 30, changed from Settings with a preview, confirmation and log row. Each request's expiry is fixed when she asks (`requests.expires_at` = the time she asked + the setting in force that Alberta day × 24 hours); a change applies only to new requests. When a change takes effect, every kid gets a notice ("Dad now has up to 10 days to answer your requests"): right away if it starts today, otherwise from that night's run, and never the same news twice in a row. The account agreement (onboarding) quotes the setting in force, never a fixed number.
- **Parent dashboard warning:** any real kid's request with 48 hours or less left (or already run out but not yet cancelled by the nightly run) is listed on the dashboard, in the database's words, for example "Robin's $5.00 withdrawal expires tomorrow at 4:00 pm (in 29 hours)." Test accounts' warnings are folded away, like their alerts.
- **GIC purchases and early breaks** happen immediately (they're auto-approved moves). Dad is notified on the dashboard.
- **Stock buys** hold the dollar amount in savings until settlement. **Stock sells** are by dollar amount or "sell all" and hold the units until settlement.
- **One trade per fund per calendar day**, buy or sell, counting pending and settled trades.

### Stock funds

- **Unit price** = the proxy ETF's daily close (DIA, QQQ, XIC), used as a number in Canadian dollars. Only the percentage change matters, so there's no exchange-rate effect.
- **Settlement:** a trade settles at the first close of that fund's market that comes after the request. US and Canadian markets both close at 4:00 pm Toronto time: 2:00 pm in Alberta from March to early November, and 3:00 pm the rest of the year.
- **Buys:** units = amount ÷ close, rounded up at 8 decimal places. **Sells:** proceeds = units × close, rounded up to the cent, into savings. "Sell all" sells every unit. **Selling by typing the shown value** (decided 2026-10-03): her units' value is shown rounded to the nearest cent; typing that amount, or anything up to the exact value when that is a fraction of a cent higher, sells all of her units. More than that is refused, quoting the shown value. At the same price, selling all pays at least the shown value (it's rounded up); if the price falls before the close, it pays less.
- **Cost basis** uses average cost. "Since first purchase" return = (current value − cost of the units she holds) ÷ that cost. The 1M, 3M and 6M returns = change in her holding's value over the window, excluding money moved in or out (a simple Modified Dietz calculation is fine).
- **Market holidays:** a `market_holidays` table, seeded from the official NYSE and TSX calendars for 2026–2028. The parent dashboard warns 60 days before the table runs out. A missing close on a trading day is retried, never filled in.
- **Splits:** when the price provider reports a split, post a zero-dollar `split_adjust` entry that scales her units, so her holding's value doesn't change.
- **Dividends** (pro-rata, decided 2026-10-08, replacing "units held at the quarter's last close"): on the first business day of January, April, July and October, for each fund she held during the previous quarter: (the units she held at the end of each day of the quarter, added up, ÷ the quarter's days) × the quarter's last close × the fund's yearly yield ÷ 4, rounded up to the cent, into savings. Units from before a split in the quarter count in after-split units, to match the close. The yield is the one in force on the payment day. Her line shows the working ("You owned 10 units for 3 of the quarter's 92 days: …").
- **Standard market-move note:** when a fund's close moves more than 2% from the previous close, show the standard note. Dad can edit the text of any note.

### Rates and settings

- `rates` rows: vehicle, GIC term, rate, effective date, optional end date, `is_special`, note. The rate on a given date is the latest regular rate effective on or before it, unless a special covers that date.
- A GIC locks the rate in force on the day it's bought, a special included.
- **Settings** keys include `deposit_cap_cents` (100000), `inflation_rate` (2.0), `request_expiry_days` (7; 3 to 30), `clock_override` (local only), `launched_at`, and feature switches named `feature:<name>`, each `off`, `test` (test accounts only) or `everyone`.
- Rates and settings are append-only like the ledger: a change is a new dated row.
- **Seven days' notice for a cut** (decided 2026-10-04): the database refuses any change that would lower the rate the girls expect on any of the next 7 days (today to today + 6), compared day by day with what's scheduled before the change. This covers a new rate, a special, a dividend yield, a lower deposit cap (added 2026-10-04: a cut shrinks her room to deposit) and cancelling a raise, and catches cuts hidden by stacked changes or specials. Raises can start right away. The refusal and the Settings screen both explain the rule.
- **Dividend yield changes are announced** like rate changes (decided 2026-10-04): a notice when Dad saves one (if the number changes), and another on the day it starts if that's later.
- **Cancelling a planned change** (decided 2026-10-04): a rate or setting change that hasn't started can be cancelled. Nothing is edited: a row in the append-only `cancellations` table marks it, and every reader of rates and settings skips cancelled rows. Kids who were told about the change (rates, specials, the deposit limit, dividend yields) get one notice that it's cancelled and what applies instead; kids who weren't told get nothing. Logged like every parent action.
- **The Settings screen** (decided 2026-10-04) previews every change before saving: the real action runs and is rolled back, showing the line that will be logged and each notice the girls will get and when (right away, on the day a change goes live, and the day after a special ends). Rates change one at a time.
- **Fix a mistake** (decided 2026-10-03 and 2026-10-04): Dad adds to or takes from a girl's savings with a new `correction` line, never an edit.
  - **Savings only, in dollars, either direction.** It is linked to what it fixes: a history line (`corrects_id`, or `corrects_request_id` for a declined or expired request) and/or her question (`question_id`). A waiting request can't be corrected (approve or decline it instead). These links are not `reverses_id`: the line it fixes still counts.
  - **A note she can read is required** (at most 300 letters). Her notice and her history line both name what it fixes ("A correction · fixes Savings interest on Oct 1").
  - **Rounds in her favour:** Dad may type up to 4 decimal places; an addition rounds up to the cent, a reduction rounds down.
  - **No single correction larger than the deposit cap** (Dad's B3 review). New money is a normal deposit; money out is a normal withdrawal.
  - **The extra check** shows the amount in large type. A reduction needs a confirming tap; an addition over $100 needs the exact amount typed again (Dad's B3 review). The database enforces both: the same amount must come back with the correction, so the screen can't skip the step.
  - **A reduction linked to a line can't take more than that line's amount**, less what earlier fixes already took from it (Dad's B3 review). An addition may be more, with a warning in the preview ("This is more than the line it fixes ($0.56). Is that right?"), not a block.
  - **Never more than her free savings** (savings minus what her requests hold).
  - **The graphs count it like the line it fixes** (Dad's B3 review): a fix to a deposit or withdrawal (or a declined or expired one) is money in or out, never earned or growth; a fix to anything else (interest, dividends, trades, GICs) is earned. A fix with no line (only a question about a request) is whichever Dad chooses, "Earned" by default. Stored as `transactions.counts_as`.
  - **Nothing posts twice:** each correction carries a key from the screen (`correction:<key>`).
  - **Where:** from any history line in "View as" (which stays read-only; its "Fix a mistake" link opens Dad's own screen for that line) and from a question on Approvals. The preview runs the real correction with `in_preview()` on and rolls it back. Logged in `parent_actions`.
- **Onboarding comes first** (decided 2026-10-07, replacing "she can explore before signing"): until she has finished onboarding, the rest of her app is locked. Her tabs and bell stay visible but greyed out, a tap says "Finish setting up first, then all of Big Bucks is yours!", and any other app address brings her back to her step. Her place (step and tour card) is saved in the database, so she resumes where she left off on any device. The tour is required (no skip). Her first deposit is asked for inside her first decision, through the normal deposit request. Dad's "View as" isn't locked.
- **The app unlocks** (Dad, round 3) as soon as both signatures are done and her first deposit is approved, so her first decision's GIC and fund choices open a working Buy / Sell. If Dad declines her first deposit (or it runs out of time), her first decision shows why and she asks again there.
- **Approvals order** (Dad, round 3): agreements to sign at the top, then deposits and withdrawals, then questions. Within each, strictly by when she asked, oldest first (requests expire), the girls mixed together by time. Test accounts have their own section after the real kids, in the same order. Every card says "Asked {date, time}".
- **Dad's countersignature is prominent:** a girl waiting for it shows as a highlighted card at the very top of the Dashboard ("✍️ Wren signed her agreement — she's waiting for you · Sign it now") and counts in the Approvals badge, until he signs.
- **The account agreement** (decided 2026-10-05; wording in MESSAGES §11): the house rules in kid words. She signs on her device; Dad countersigns on his own phone (parent sign-in with the authenticator code, logged). Numbers in it are read from the settings in force and the database's own rules, never typed in. The signed copy is frozen, numbers included; a changed number reaches her as that change's usual notice. A new or reworded rule means a new version for both to sign; every earlier version stays in her history. Birthday money and allowance go in through a normal deposit request, within the deposit cap.
- **Market-move notes and the ? explanations** are wording, not money history, so Dad edits them in place from Settings (a note at most 300 letters, an explanation at most 400). Each edit is logged in `parent_actions` with the wording before and after. The standard note for new big-move days stays a dated setting. Glossary terms are fixed; only their wording changes.

### Writes, security and logins

- **All writes go through Postgres functions** that check the caller and the rules. Kids can SELECT only their own rows; they have no direct INSERT, UPDATE or DELETE on any table.
- **Parent-only data** lives in its own tables, for example `wishlist_parent_marks` for the "Got it" marker, because RLS can hide rows but not columns.
- **Kid login:** an Edge Function `kid-login` takes a username and 6-digit PIN, checks `login_attempts`, then signs in to Supabase Auth using the hidden email for that username. Public sign-up is turned off; accounts are created by a setup script. Since the pre-launch audit (2026-10-08):
  - **Her Supabase Auth password is never her PIN.** It's a keyed hash of her login id and PIN (`kid_auth_password`, key in Supabase Vault), worked out only on the server, so nobody can skip `kid-login` and guess PINs straight against Supabase Auth. Her hidden email is random (`kid-<random>@kids.local`), never her username.
  - **Lockout per device and per username:** 5 wrong PINs in a row from one device lock that device out of that username, so a stranger can't keep her locked out; only a right PIN on that same device resets its count. 20 wrong PINs in a day from any devices lock the username for everyone; since her last right PIN, so a right PIN starts that count over. A lock lasts 15 minutes; another of the same kind within 24 hours lasts an hour; never longer. The escalation starts over after she signs in (review fixes R4, Moose, 2026-12-08; before: an hour, then 24 hours, within a week). Dad's one open lockout alert always says how long the latest lock lasts, and when it's the second lock today. **Unlock** (R4): Settings → Logins shows "Unlock {name}" while she's locked. It's for a parent with the authenticator code, logged, with a plain confirm. It lifts every lock on her username without changing her PIN or ending her sessions, and her lockout alert settles. Devices are told apart by a keyed hash of the IP address the platform itself reports (never one the caller could write), and the address itself is never stored. One open lockout alert per username; wrong PINs on usernames that aren't a kid's share one quiet alert. Attempts older than 30 days are deleted. Every failed answer takes the same time (1.5 s).
  - **A kid can't change her own password or email** through Supabase Auth: a trigger on `auth.users` refuses it.
  - **PIN reset** (Dad, 2026-10-08): Settings → Logins → "Reset {name}'s PIN" (authenticator code, logged, a notice to her). Her old PIN stops working, she is signed out everywhere, and Dad gets a one-time 6-digit code (shown once, valid 7 days, never stored or logged in plain form). At her next sign-in she types the code where her PIN goes, then chooses a new PIN and types it again. Wrong codes count as wrong PINs. The reset also lifts any lockout she caused, and ends her sessions at once: a token from an ended session can't read or do anything, even before it runs out (`session_alive`, third audit). A code that runs out shows on Settings → Logins. The setup script can also set a PIN directly. If the login key is ever lost, `new_kid_login_key()` makes a new one and every girl's PIN is reset (RUNBOOK).
- **Parent login:** email, a strong password and an authenticator-app code (Supabase Auth MFA). Parent functions require `aal2`.
- **Pre-launch reset:** a function `prelaunch_reset()`, callable only by the database owner from the SQL editor, wipes the beta's test history after taking a backup, keeps configuration (rates, settings, glossary, holidays, fund prices), and refuses to run once `launched_at` is set.

### Reliability and alerts

- **Posting keys:** every automatic posting carries a unique `posting_key`, so retries and catch-up runs can't double-post.
- **Catch-up:** each job records the last date it completed in `job_runs` and processes every missed date in order.
- **Reconciliation invariants,** checked nightly for every account: approved deposits − approved withdrawals + interest + dividends + realised and unrealised gains − penalties = total worth; no balance or unit count is negative; held money never exceeds what's held against; every active GIC has a matching purchase entry; no duplicate posting keys. A failure marks that account's figures "Updating…" in the kid app and raises an alert.
- **Alerts** go to an `alerts` table shown on the parent dashboard. Email comes free from GitHub: a daily GitHub Actions health check calls `health_check()` and fails when there's any open problem, and GitHub emails Dad about the failed run. No separate email service.
- **Test accounts** are reconciled like any other, but their problems are logged quietly, never alerted, and they're left out of the liability total.

### Pre-launch audit decisions (2026-10-08)

- **Only final closes count.** A close settles a trade, pays a dividend or writes a market-move note only once it was fetched after its market closed (`final_close`). `fund_prices` and `fund_splits` are append-only. A wrong close is fixed only by Dad (`correct_fund_price`, authenticator code, logged, old value kept in `fund_price_corrections`), and only while no trade settled at it and no dividend was paid from it. Dad types the real close; it's never a guess.
- **Unscheduled market closures:** Dad records one (`record_market_closure`, authenticator code, logged) for a day a market didn't trade after all (a national day of mourning, an outage). Trades waiting for that day move to the next close, and each girl with one is told. Refused for a quarter's first trading day whose dividends are already paid.
- **Unexpected early closes** (second audit): Dad records one (`record_early_close`: market, day, the time it closed in Toronto time; authenticator code, logged). That day's close time moves earlier, so a close fetched after the real early close counts as final; trades asked for after it move to the next close, and each girl with one is told. Refused once a trade has settled at that day's usual close.
- **Confirming a close** (second audit): a stored close that isn't final (fetched before the close time) can be confirmed by Dad with the same value (`correct_fund_price`, logged as "Confirmed"). The price fetcher never stores a close before its market's close time.
- **A price fix and settlement take turns** on the same fund and day (an advisory lock), so a trade never settles at a close that is being changed. Recording a closure or an early close takes the same lock. A closure on a day the exchange had listed (for example an early close) keeps that row's official source.
- **Dad's own closure and early-close rows** don't count as a published holiday calendar for the "holiday dates running out" warning.
- **Savings interest and GICs never wait for fund prices** (Dad). The nightly run has two chains: the fund chain (splits, settlement, dividends, market-move notes) waits for each real close, day by day; everything else (request expiry, GIC maturities and their moves, monthly interest, rate notices, daily interest) carries on.
- **Late money** (follows from the above): when a trade or dividend posts after that day's interest was already worked out, its savings side counts from the start of the first day whose interest isn't worked out yet; the fund side still counts from the real close. Money that reached savings late (a sale's proceeds, a dividend) also gets the savings interest it missed, at each day's savings rate, rounded up, as its own "Interest" line (`late_interest:<what>`). A buy that leaves savings late simply earned interest a little longer. Reconciliation checks both.
- **Her GIC choice is never shortened** (Dad): if the nightly run processes a maturity late (a missed night, a failed job), her 7 days to choose start from when it ran (`gic_holdings.choice_ends` = maturity + 7 + the days late). Her notice, the screens and the automatic move all use it.
- **The agreement is enforced by the database** (Dad, 2026-10-08):
  - **Her first agreement:** she can ask for her first deposit as soon as she has signed (one at a time until Dad has signed too); withdrawals, fund trades, buying or breaking a GIC and finishing onboarding wait until Dad has signed too; and Dad countersigns before approving any request (so before her first deposit).
  - **A new version:** only new deposits wait, until she has signed the new version and Dad has countersigned it. Everything else (sells, trades, GIC choices, withdrawals) keeps working under the version they both signed before. Her Home shows a banner asking her to sign ("Dad changed the house rules…"), then, once she has, "New deposits wait until Dad signs it too."
  - **Approving:** she must have signed, and Dad must have countersigned the latest version she signed, which is exactly the one Approvals offers him (no dead end).
  - Choosing what happens to a matured GIC is never blocked, so she can't lose her 7 days. With no agreement version at all, nothing money-related works.
- **Production marks itself** (`select public.mark_production();`, once, right after the first migration push): `app_now()` then ignores the time-machine clock for good, the local seed refuses to run, and `check_time_rules()` has a row that passes only on a marked production database.
- **One door to the outside world:** nothing in the database calls out directly (pg_net, http, Edge Functions, webhooks). Anything for the outside is queued with `queue_outside()`, which does nothing in a preview; a sender delivers the queue (`outbox`) after the transaction commits. Tests enforce it.
- **Commit emails:** the repo is public, so every commit must use a GitHub noreply address: a CI check, a pre-commit hook (the identity git will really use) and a pre-push hook (every commit about to be published). The one older commit with a personal address stays; history isn't rewritten (Dad).

### The nightly run, prices and alerts (Stage 4, plan approved by Dad 2026-10-09)

- **Supabase Free plan, for good,** with a daily keep-alive (the health check). Two things are alerts, so Dad hears at once: the project pausing (the health check can't reach it, so the run fails and GitHub emails him) and the database passing about 400 MB of the 500 MB (a `database_size` alert).
- **Price provider:** Alpha Vantage with a free key (25 calls a day). The app makes **at most 20 calls a day** (`price_calls` logs each one). The TSX fund's symbol there is `XIC.TRT`.
- **The timer:** pg_cron wakes every 30 minutes from 22:00 to 04:30 UTC (4:00 to 10:30 pm Alberta time). `nightly_kick()` does nothing before 4:30 pm Alberta time (worked out with `edmonton_local()`), nothing once tonight's work is finished (`nightly_status`: every fund's final close, every job, the day before's interest, and the check), and nothing until the nightly function's address and key are in Vault. Otherwise it queues one call through the outbox, and `send_outbox()` sends it through pg_net. One call at a time (25 minutes apart at least).
- **The nightly Edge Function,** in order: one daily-series call per fund with missing closes covers every missing trading day (retried once, never guessed); the provider's split list once a week per fund; `run_daily` through today (or yesterday before 4:30 pm); `reconcile` for every day not yet checked. "Missing" means a trading day whose close time has passed, from the day the first account opened (before any account, from the day after the last stored close), at most 140 days back.
- **Saving a close** goes only through `store_close()` (server only). It refuses a close before its market's close time and a day its market doesn't trade, never overwrites a stored close, and raises a quiet `price_jump` alert when a close moves more than 25% from the one before with no split recorded in between. Storing a close settles its "missing close" alert.
- **Splits** (`record_split()`, server only) are recorded for a future day, or today before tonight's split job. Later than that would leave units wrong, so it raises a `late_split` alert for Dad instead and changes nothing. Splits from before any account opened are ignored.
- **A close still missing at 9:00 pm Alberta time** raises a `missing_price` alert, one per fund and day.
- **History backfill** (option A, run once by hand): the last 100 trading days from the free daily series, older weeks back to 2 years from the weekly series, marked `weekly_backfill`. A weekly close is never final, so no trade, dividend or market-move note uses one, and it's refused on or after the day the first account opened. A backfill run only fills gaps.
- **The health check:** a daily GitHub workflow calls the `health` Edge Function with its own key (the workflow never holds the service role key). It answers with `health_check()` (kinds of problems only, never names, since the log may be public): an error when anything is open. "Send test alert" puts a test alert on Dad's Dashboard, which also fails the check, so GitHub emails him.
- **Keys:** the nightly function's address and key live in Vault (`set_nightly_vault()`, so the key is never typed into a query) and as the function's `NIGHTLY_KEY` secret; `HEALTH_CHECK_KEY` and `ALPHAVANTAGE_API_KEY` are Edge Function secrets. On Dad's computer, the functions use local test keys and a made-up price source; both are refused on hosted Supabase.
- **Production logins** are made with `npm run setup-account:prod -- --production`: the project ref typed twice, the service role key pasted for that run only (never saved), and only on a database marked as production.

### Backups and data protection (Stage 5, plan approved by Dad 2026-10-10)

- **The private repo `big-bucks-backups`** holds the two daily workflows, **Health check** (moved from Big-Bucks) and **Backup**. Its daily backup commit keeps GitHub from ever switching their schedules off. Their source lives in Big-Bucks under `ops/backup-repo/` (no data, no secrets) and is copied over.
- **The backup login** is `backup_reader`: it reads every table (bypassing RLS, as a dump needs) and changes nothing, except recording its own result (`record_backup()`). Its password is made by `set_backup_login()` and shown once. It connects through the session pooler (secret `SUPABASE_DB_URL`), checking the server's certificate and name against Supabase's published CA certificate (`supabase-ca.crt` in the backup repo; `verify-full`, Dad 2026-10-10). The workflow refuses any other login, and any run without the certificate.
- **pg_dump, not `supabase db dump`:** the CLI always switches to the `postgres` role, which a read-only login can't. The backup runs pg_dump (Postgres 17 image) itself, inside one exported snapshot that also produces `counts.json` (rows and a checksum of every row per table), `balances.csv` (`private.backup_balances()`), each table as CSV, and `auth.sql`. All files describe the same moment. `schema.sql` is adjusted to load into a new project, as the CLI does: `public` isn't created again, and Supabase's own default privileges are left to Supabase.
- **Logins in the backup:** `auth.users`, `auth.identities` and `auth.mfa_factors`, through `private.backup_auth()` (postgres can't grant the auth schema). Sessions and refresh tokens are left out on purpose, so a restore signs everyone in again. Storage isn't used (wish list photos live in the database, Stage 9); the backup fails if it ever holds anything. Vault isn't in the backup (it can't be read in another project): `after_restore()` makes a new login key, and the PINs are then reset.
- **Fails on purpose** when the export is empty, a table that was there is gone, or any append-only table (found from its guard trigger: the ledger, rates, settings, …) has fewer rows than in the last backup. The one exception is right after a pre-launch reset, for the tables it cleared, once. A failed backup leaves the last one in place.
- **A backup or health check that stops:** once any backup has been recorded, one `backup_failed` alert goes up when none has succeeded for 36 hours (`check_backup_age()`). The next good backup settles it. Since Oct 11, 2026 (Dad: GitHub skipped a whole morning) the same goes for the health check: `record_health_check()` records each run, and `check_health_age()` raises `health_check_missing`. Both checks run from the database's own timer, `nightly_kick()` from 4:30 pm (`check_outside_jobs()`), not only from the GitHub health check, so a day GitHub skips is noticed that evening. The kick still queues the nightly call while they're open. Dad's computer pops up when the newest backup is more than 30 hours old.
- **The morning start** (Dad, 2026-10-12: GitHub's schedule fired 8 hours late, so the health check ran before the backup). The database's own timer, `morning_kick()` (pg_cron every 15 minutes, 7:00 to 11:45 am Alberta time = 13:00 to 17:45 UTC all year), starts the **Backup** once a day through GitHub's API (`workflow_dispatch`), unless a backup is already recorded today, then the **Health check** once that backup is recorded, or at 9:00 am if it never is. Each start is queued with `queue_outside()` and sent by `send_outbox()`, so nothing happens in a preview; each workflow is started at most once a day (a unique `dispatch_key`). The token (fine-grained, big-bucks-backups only, Actions read and write, at most 366 days) goes into Vault as `github_dispatch_token` through the Vault screen; the repo and its expiry date through `set_github_dispatch()`. `send_outbox()` reads GitHub's reply to each start: a refusal, or no reply within an hour, raises one `github_dispatch_failed` alert, settled by the next accepted start. A `github_token_expiring` reminder goes up 21 days before the expiry, once per expiry date. GitHub's own schedule stays as a backstop after the morning window (Backup 18:37 UTC, Health check 19:07 UTC); a scheduled Backup stops early when a backup was committed in the last 12 hours. A second backup or health check on the same day is harmless: each is one more record.
- **The ping:** `ping()` (anyone may call it; it reads nothing) is the backup's normal API request: the one exception to "anon can run no function".
- **A copy on Dad's computer:** Task Scheduler runs an installed copy of the backup repo's `scripts/sync-backup.ps1` (source: `ops/backup-repo/scripts/`) daily. It pulls the repo into `C:\BigBucksBackup\big-bucks-backups` (never inside OneDrive) and copies the latest backup plus `big-bucks-history.bundle` (every day's backup in one git file) into OneDrive. The backup repo's `.gitattributes` keeps git from changing line endings in `backup/`.
  - **Nothing that arrives with a pull runs by itself** (Guard 1, Dad 2026-10-10). The installed copy compares its own content with the repo's. When they differ, it still syncs, then reports it (`last-sync.txt`, a Windows pop-up, result 0x3); Dad reviews and installs by hand. The pop-up also shows for a backup more than 2 days old and for a failure (result 0x1), never when all is well.
  - **Only backup files are ever committed** (Guard 2). The Backup workflow is three jobs: **take** (read-only token; `npm ci --ignore-scripts`, pg_dump), **commit** (the only job that can push; no npm, Node or Docker; `check-incoming.sh` lets through only backup files, into `backup/`), and **record** (read-only). Every action is pinned to a commit.
- **Restore drill:** `npm run restore:drill -- <backup folder>` restores into a throwaway local Supabase with its own name and ports, runs `after_restore()`, checks that nothing is open that shouldn't be and that every permission is exactly the backup's, and compares every table's rows and checksum, the logins, and every account's savings, held, GICs, and fund units and cost (to the cent and unit) with the backup's record. It never connects to production.
- **Download backup:** `parent_backup_export()` (parent with MFA, logged as `download_backup`) writes every table in public and private as CSV and JSON text. A PIN reset code's hash is left out. The `download-backup` Edge Function zips that text (fflate) without parsing a number, so nothing is rounded.
- **Pre-launch reset:** `prelaunch_reset('clear the test history')`, the database owner only and never with a sign-in. It needs a backup from the last 2 hours whose counts match every table it clears, and refuses once `launched_at` is set. It clears the history (transactions, interest accruals, GICs, requests, notifications, questions, goals, badges, wish list items and marks, agreement signatures, What's new seen, alerts, login attempts, the outbox, PIN resets). It keeps every account and login (Dad: the test kid too), rates, settings, cancellations, glossary, notes, holidays, funds, prices, splits, price corrections, price calls, agreement wording, What's new features, job runs and the parent log. Each account's agreement and onboarding start afresh. The append-only guards are off only inside its own transaction; each reset is kept in `prelaunch_resets`.
- **Marking the launch:** `mark_launched()`, the database owner only and never with a sign-in, sets `launched_at` once and logs it in the parent log. It refuses without a reset in the last 2 hours, if anything happened since the reset (a row in any table the reset clears, an account's setup begun, a parent action), if a real (not test) account exists, unless there's exactly one parent login, and once `launched_at` is set.

### Data model additions

These tables and fields add to the Data model section:

| Table or field | Purpose |
|---|---|
| `transactions.posting_key`, `.note`, `.reverses_id` | Duplicate protection, plain-language notes, and links from corrections to what they fix |
| `transactions.type` adds `split_adjust` and `correction` | Splits and openly posted fixes |
| `rates.end_date`, `rates.is_special` | Limited-time specials |
| `interest_accruals` | Daily savings accrual per account, in fractional cents |
| `market_holidays` | Closed days per market (NYSE, TSX) |
| `login_attempts` | Failed PINs and lockouts |
| `alerts` | Problems for Dad: failed jobs, missing prices, mismatches, backup failures, lockouts |
| `wishlist_parent_marks` | Parent-only "Got it" marker |
| `notifications.type` adds `cap_change`, `request_expired`, `badge`, `whats_new`, `rule_change` | More notice types (`rule_change`: how long Dad has to answer changed) |
| `requests.expires_at` | When a deposit or withdrawal runs out of time, fixed when she asks |
| `cancellations` | A planned rate or setting change cancelled before it started (append-only; readers skip the cancelled row) |
| `parent_actions` | Append-only log of every parent action: who, when and what (including rewording a note or a ? explanation, with the wording before and after, and every correction) |
| `agreement_versions`, `agreement_signatures` | The house rules, one row per version, and who signed which (her row keeps a frozen copy, numbers included); both append-only (stage 8) |
| `whats_new_features`, `whats_new_seen` | Each feature's one-screen What's new, and which ones each girl has seen or met in onboarding (stage 8) |
| `transactions.corrects_id`, `.corrects_request_id`, `.question_id`, `.counts_as` | A correction's links to the history line or question it fixes, and whether the graphs count it as money in or out or as earned (stage 8) |
| `fund_prices.source` | `daily` (a real daily close) or `weekly_backfill` (history for graphs only, never final) (stage 4) |
| `price_calls` | Every call to the price provider, at most 20 per Alberta day, and how it went (stage 4) |
| `outbox.net_request_id` | The pg_net request that delivered a queued call (stage 4) |
| `alerts.kind` adds `database_size`, `price_jump`, `late_split` | The database nearing the free plan's size; a big move with no split (quiet); a split reported too late to apply (stage 4) |
| `prelaunch_resets` | Each pre-launch reset: when, the backup taken first, and how many rows it cleared from each table. Append-only, parent read only (stage 5) |
| `alerts.kind` `backup_failed` | No backup has succeeded for 36 hours (stage 5) |
| `job_runs.job` `health`, `alerts.kind` `health_check_missing` | Each daily health check, recorded by the health function; and the alert when none has run for 36 hours (stage 5, Oct 11) |
| `outbox.reply_status`, `alerts.kind` `github_dispatch_failed`, `github_token_expiring` | GitHub's reply to each morning start (0 for no answer); the alert when GitHub refuses a start or doesn't answer; the reminder 21 days before the GitHub token expires (stage 5, Oct 12) |

### Wish List and goals (Stage 9, plan approved by Dad 2026-10-16)

- **Behind `feature:wishlist`.** Every kid function checks the switch for her account; Home's goal card is simply absent while it's off.
- **A wish:** a name (1 to 60 letters), an optional rough price ($1.00 to $100,000.00, integer cents), an optional link, an optional photo, and 1 to 5 stars. At most 50 on her list. She orders them with Move up / Move down. "I got this" and "Remove" move a wish to her Done list; nothing is deleted.
- **Progress** = her total worth ÷ the price, rounded **down** to a whole percent (100% only when she really has enough). Worked out in the database each time; nothing is stored or posted.
- **Projected date** (C1): her whole total worth growing at today's **regular** savings rate (no specials, no cancelled changes), compounding monthly, adding nothing; shown as a month ("around January 2028") only within 5 years (60 months). Past 5 years, with nothing saved, or at 0%, she sees the honest line instead. Always worded as a guess, never a promise (MESSAGES §12).
- **When her funds go down:** if her fund units are worth less at today's close than at the close a week earlier (prices alone), her wishes and goal card add a gentle line (MESSAGES §12, Dad 2026-10-16).
- **Goals** (B1): one at a time. A wish can become her goal from 7 Alberta days after she added it (`wishlist_items.wait_from` + 7, from `app_today()`), and only with a price, after "Still want this?". **Renaming a wish restarts its 7 days**; changing its price, link or stars doesn't. A goal keeps its name; its price can change (the goal follows). Switching, stopping, "I got this" or "Remove" ends a goal; ended goals are kept (`goals.ended_at`, `ended_how`).
- **Photos** (A1): in the database, `wishlist_photos` (one per wish): a JPEG of at most 150 KB (800 px long side) and a thumbnail of at most 20 KB (160 px), shrunk and re-encoded on her phone (which also drops hidden details such as where it was taken), checked again by the database (size and JPEG start bytes). At most 30 per kid, Done list included; she can remove one any time. The wish list itself never carries photo bytes: each thumbnail loads on its own (`wish_photo`), the full photo only when tapped. RLS: her own rows, or the parent.
- **Photos in backups:** `wishlist_photos` is kept out of `data.sql` and restored from its own `csv/public.wishlist_photos.csv` (`OWN_FILE_TABLES`), which changes only when a photo does; `counts.json` still checks every row. The Download zip includes it like every table; the pre-launch reset clears it with the wish list.
- **Links:** stored exactly as pasted, only `http://` or `https://`, at most 500 letters, no spaces or hidden characters. Shown as the site's name only (look-alike letters in their `xn--` form), never fetched or previewed; **Open link ↗** opens it in a new browser tab, outside Big Bucks.
- **The "Got it" marker:** `parent_wishlist_mark` (parent with MFA, logged as `wishlist_mark`) in `wishlist_parent_marks`, with an optional note of at most 200 letters. No kid function reads it, and "View as" shows only what she sees.

### Make it yours and badges (Stage 10, plan approved by Dad 2026-10-16)

- **Behind `feature:personalisation` and `feature:badges`.** Each kid function checks its switch for her account; Home's avatar card is absent while both are off. Onboarding's "Make it yours" step appears only while personalisation is on for her.
- **Her look:** eight theme colours (Big Bucks purple #5B3FD1, the default; Grape #8E24AA; Magenta #B0127A; Blueberry #3949AB; Navy #0D47A1; Teal #00695C; Forest #1B5E20; Cocoa #795548). Each keeps white text and the gold tagline at 4.5 : 1 or more, and itself at 4.5 : 1 on the page. Grape and Forest were deepened at build time from the planned #9C27B0 and #2E7D32, which failed the gold tagline. Her colour replaces only the brand purple and its shades in her app's frame; the option colours, gains and losses and every graph stay fixed. Sixteen animals (fox, panda, koala, bunny, cat, puppy, owl, penguin, unicorn, tiger, frog, hedgehog, bear, hamster, lion, moose; the lion replaced the planned otter, which lies down) from Microsoft's Fluent Emoji "Color" set (MIT, `public/avatars/ATTRIBUTION.md`). The pictures are app files; the database keeps only her choice as keys (`accounts.theme_colour`, `avatar_animal`, `avatar_accessory`) and refuses anything off the lists (`kid_set_look`).
- **Badges reward decisions, never activity.** No streaks, no counts, nothing for opening the app or trading. Each badge unlocks one accessory, and she can wear one at a time, only while she has its badge.
  - **First GIC** (party hat, drawn for Big Bucks): her first GIC bought, a renewal included.
  - **Kept it to the end** (graduation cap): a GIC that matured. A broken one never counts.
  - **Cool in a drop** (sunglasses, Dad's A1): a fund's final close at least 10% below the highest final close on any day she held it, since she last went from no units to some. Closes before a split count in after-split terms; weekly backfill closes never count. She held at least $10.00 of it at that close. For the 30 days from that day she sold none of it and had no sell request waiting; buying more is fine. A partial sell breaks it; each new high gives a new chance. Earned on day 30.
  - **GIC ladder** (top hat): when a GIC was bought, 3 or more of her GICs of $10.00 or more were active (bought, not broken, before their maturity day), with 3 or more different maturity dates.
  - **First dollar of interest** (bow): her interest lines (savings, GIC and late interest) add up to $1.00. Dividends and corrections don't count.
  - **Goal reached** (crown): while it was her goal, her end-of-day total worth reached the higher of the price when she set it (`goals.first_target_cents`) and the price now; and the day before she set it, she didn't have enough. One crown in all.
- **History counts (Dad's G):** the rules read her history as of a day, so the first check after a switch goes on finds what she already did. `badges.earned_on` is the day of the decision; `awarded_at` is when it was given. The pre-launch reset clears badges, so the girls start from zero at launch.
- **Each badge at most once:** `badges.award_key` = `badge:<badge>:<account>` (unique), and `badges` is append-only. A badge is never taken away.
- **When badges are checked:**
  - **Nightly:** `check_badges_through()`, called by the nightly function after `run_daily`, `reconcile_through` and `nightly_status`, in its own call. It isn't one of `run_daily`'s jobs, `nightly_status` and `jobs_behind` ignore it, and its failure is caught. Each kid is checked on her own; a kid whose figures show "Updating…" waits. Its own `job_runs` row is `badges`.
  - **Right after a money call succeeds (Dad's change):** `kid_check_my_badges()` after her GIC purchase or renewal, and `parent_check_badges(account, 'deposit')` after Dad approves a deposit. `parent_check_badges(null, 'switch')` runs after Dad changes the Badges switch (logged as `check_badges`). These are separate calls; no money function calls them or was changed. A preview never gives a badge.
- **A failed check** is one `badge_check_failed` alert on Dad's Dashboard (quiet for test accounts), settled by the next good check. It never turns the health check red (Dad's F), because it is never money.
- **Notices:** in-app only (type `badge`), wording in MESSAGES §13.
- **"View as"** reads her look and badges through `parent_view` (`kid_look`, `kid_badges`), exactly as she reads them, and changes nothing. Dad's Dashboard shows each kid's avatar and badges; Approvals shows her avatar on her questions.

### Review fixes (Moose's merged list, decided 2026-12-08; `docs/plans/review-fixes-plan.md`)

- **Which notes a kid can read directly (R5).** Row-level security hides rows, not columns, so these columns are hidden from signed-in callers with column grants: `settings.note`, `settings.changed_by`, `rates.note`, `rates.created_by`, `cancellations.note`, `cancellations.cancelled_by`, `requests.parent_note`, `questions.parent_reply` and `transactions.note`.
  - She still reads her own notes, such as Dad's reasons, his replies and Fix-a-mistake notes, through the functions that show them (`my_activity` and the rest), which run with the owner's rights. Kid-facing notes about rates and settings are copied into her notices. So nothing she sees in the app changes.
  - **Kept visible:**
    - `market_holidays.name`: exchange holidays' names share it, and Record a market closure says "The girls can see this."
    - `agreement_signatures.signed_by`.
  - The app reads none of these tables directly, and a column added to them later stays hidden from signed-in callers until a migration grants it (`hidden_columns_test.sql`).
- **Lockouts and Unlock (R4)** are in the kid-login paragraph above.
- **Stuck trades (R1), and an alert the same evening when a nightly job fails (R3):** see the plan, sections R1 and R3.
  - **Fable review 3 (Dec 12):** a stuck trade's alert can't be acknowledged while the trade waits (F1: "Cancel the trade or let it settle first"); a deadlock, serialization failure or lock timeout fails the night's settle so the next run tries again, and is never recorded as stuck (F3); the $0 sale line needs its trade's own posting key, never none (F2); the alert gives the latest night's reason, and Dad's cancel logs that reason (F4; `trade_failures` keeps the first).
- **Fixing a close (R2; `docs/plans/r2-build-plan.md`, decided Dec 11).**
  - **Half A:** Dad types the close twice; a missing repeat or a mismatch is refused before anything changes. Anything unexpected while fixing comes back as "This fix couldn't be saved. Nothing changed. Ask Buck." with the fund and day, and nothing is saved; his own plain refusals keep their words.
  - **Half B:** each fix that changes a close's value is a revision (1, 2, 3…; a confirm isn't one). A later fix works out what she should have at the new close, takes off what earlier fixes gave (kept in `close_fix_lines`) and adds only what's still missing, under keys ending `:r2`, `:r3`…; interest only on the newly missing money, from the trade day; dividends on added units worked out on all the units added so far, so two fixes give what one fix straight to the final close would. A fix only adds: one that adds nothing still stores the close and logs "no change to her units" (D1). Units added by a fix count for dividends from the trade day, even past a later sale (D4). Fixes made before revisions are filled in from the parent log, checked line by line against the ledger; any mismatch stops the migration (D3). Half A's refusal of a second fix is gone.
  - **`ceil_div`** (dividend rounding) refuses a zero or negative divisor (R6's finding; no caller passes one).
  - **Fable review 3 (Dec 12), F5:** a dividend is fixed against one correct history: what she **should** have had (all her units as of now, fix units included, from each trade's day, at the quarter's last close as it now stands, rounded up once) minus what she **has** had (the dividend plus what every fix added to it, kept per dividend in the parent-only, append-only `close_fix_dividend_parts`). Only a positive difference posts. Before this, two fixes of two different closes in one quarter each rounded on their own and could fall short (Fable's example: 462¢ instead of 475¢). Old fix lines are filled in per dividend; one that can't be placed on a single dividend stops the migration (as D3).
  - **F6:** inside a fix, only refusals written for Dad (error code `BB001`) keep their words; anything else comes back as "This fix couldn't be saved…".

# Big Bucks — Kid-facing messages (draft for review)

Every message the girls can see from the money engine, exported from the database functions. The sources are the stage 2 migrations `supabase/migrations/20261002070000_engine_schema.sql` to `…20261002120000_reads.sql`.

**To suggest changes:** edit the wording here and tell Claude Code. Your edits come back to the database as a new migration; the existing migrations aren't changed. This file is a review copy and is regenerated from the migrations after each change.

**How to read it:** parts in `{braces}` are filled in when the message is shown. Money looks like $1,234.56, rates like 2.0%, dates like Nov 1, units like 0.23809524, terms like "1-month", "1-year" or "2-year", and fund names depend on who writes them: on the app's screens (§6 to §14) a fund is called by the real fund it follows, **Dow Jones fund (DIA)**, **Nasdaq-100 fund (QQQ)** and **TSX fund (XIC)**, each with a **?** (Dad, 2026-10-19); in notices, history lines and errors written by the database (§1, §2, §4, §5) it keeps the short name, Dow Jones, Nasdaq-100 or TSX. Messages only Dad sees (on the parent screens) and technical errors aren't listed.

## 1. Notices (the bell and the Home banner)

Each notice has a title and a body.

**Dad's own words (stage 8, the Approvals screen):** when Dad approves, declines or answers, his note, reason or answer goes into the notice exactly as he typed it. The only change is that an approval note gets a full stop added if it has none. Before he confirms, the Approvals screen shows him the whole notice under "{Name} will see:", word for word as it will appear. Stage 8 doesn't change any of the wording below.

### Deposits and withdrawals

- **Deposit approved**
  - Title: Your {amount} deposit is in!
  - Body: Dad approved it, so it's in your savings now. {Dad's note, if he wrote one}
- **Withdrawal approved**
  - Title: Your {amount} withdrawal is approved
  - Body: Dad approved taking it out of your savings. {Dad's note, if he wrote one}
- **Request declined**
  - Title: Dad said not this time
  - Body: Your request to {put in / take out} {amount} wasn't approved. Dad said: "{Dad's reason}"
- **Request expired (deposit)**
  - Title: Your request ran out of time
  - Body: Your request to put in {amount} waited {days} days without an answer, so it was cancelled. You can ask again any time.
- **Request expired (withdrawal)**
  - Title: Your request ran out of time
  - Body: Your request to take out {amount} waited {days} days without an answer, so it was cancelled. The money is free to use again, and you can ask again any time.

### Fund trades

- **Buy done**
  - Title: Your {fund} buy is done
  - Body: You bought {units} units at {price} each for {amount}.
- **Sale done**
  - Title: Your {fund} sale is done
  - Body: You sold {units} units at {price} each, and {proceeds} went into your savings.
- **The market was closed** (Dad recorded an unscheduled closure; pre-launch audit)
  - Title: The market was closed
  - Body: The {New York / Toronto} Stock Exchange was closed on {date}, so your {fund} {buy / sale} will happen at the next close, on {date}.
- **The market closed early** (Dad recorded an unexpected early close; second audit; only for trades asked for after the early close)
  - Title: The market closed early
  - Body: The {New York / Toronto} Stock Exchange closed early on {date}, before your {fund} {buy / sale} could happen. It will happen at the next close, on {date}.
- **Dad reset her PIN** (second audit)
  - Title: Dad reset your PIN
  - Body: Next time you sign in, type the code Dad gives you instead of your PIN. Then you'll choose a new PIN.

### GICs

- **GIC matured**
  - Title: Your GIC is ready!
  - Body (block 2, M2: "matured" from Jan 2, 2027; earlier notices keep "finished"; in the bell, "matured" has the **?** for Matures): Your {term} GIC matured and earned {interest}, so you now have {total}. Choose what happens next by {last day to choose}: renew it, pick a new term, or move it to savings. Until you choose, it earns the savings rate. (Still "finished": this notice is written by the nightly maturity job, a money function, so it waits for Dad's decision.)
- **No choice in her 7 days** (her last day to choose is later if the nightly run was late: pre-launch audit)
  - Title: Your GIC money is in savings
  - Body: You didn't choose by {last day to choose}, so your {amount} moved to savings, where it's safe and still earning interest.

### Rates

- **Rate change, when Dad saves it**
  - Title: {Savings rate / {term} GIC rate} {drops from {old} to {new} / goes up from {old} to {new} / is {new}} {on {date} / today}
    - Example: Savings rate drops from 2.0% to 1.5% on Nov 1
  - Body: {Dad's note} plus one line (changed 2026-10-19 after the beta; approved by Dad the same day):
    - Any savings change (a cut or a raise): This doesn't change GIC rates. A GIC keeps the rate it was bought at until it matures.
      - It never tells her to buy a GIC first: savings changes don't affect GIC rates. (The old tip, "Tip: GICs bought before then keep today's rates.", nudged a kid toward a 1-month GIC at 2.5% on Oct 19, the evening before a 5.0% special started the same day as the savings cut.)
    - A GIC rate dropping later: Tip: a {term} GIC bought before {date} keeps today's {rate}.
      - Example: Tip: a 3-month GIC bought before Oct 26 keeps today's 3.0%.
      - Only for that term, and only when today's rate for that term holds every day until then. If a special or another change for that term comes first, it says "GICs you already have keep their locked-in rate." instead.
    - A GIC rate going up: GICs you already have keep their locked-in rate. A {term} GIC bought {from {date} / from today} gets {new}.
      - Example: GICs you already have keep their locked-in rate. A 6-month GIC bought from Oct 26 gets 4.5%.
      - Like the cut's tip, the second sentence is only there when nothing contradicts it: that term really pays the new rate on its first day (no special running then), and no other change or special for that term is already planned after it. Otherwise only the first sentence.
    - Any other GIC rate change: GICs you already have keep their locked-in rate.
  - Notices already sent keep their words: they're stored when sent (the Oct 19 test notice stays as it was).
- **Rate change hidden behind a running special** (pre-launch audit: nothing changes for her until the special ends)
  - Title: {Savings rate / {term} GIC rate} after the special: {new}
  - Body: {Dad's note} The special at {special rate} keeps going. Last day: {end date}. After that, the rate will be {new}. (GICs: plus "GICs you already have keep their locked-in rate.")
- **Special, when Dad saves it**
  - Title: Special: {savings / {term} GICs} at {rate} from {start date} to {end date}
    - Example: Special: 1-year GICs at 6.0% from Nov 1 to Nov 7
  - Body: {Dad's note} Last day: {end date}. Then the rate goes back to {regular rate}. A GIC bought during the special keeps {rate} until it matures. (The last sentence is for GIC specials only.)
- **Rate change, on the day it starts**
  - Title: The new {savings / {term} GIC} rate is now {rate}
  - Body: It applies from today.
- **Special, on its first day**
  - Title: The {savings / {term} GIC} special at {rate} starts today
  - Body: Last day: {end date}. (Was "It ends after {end date}." until 2026-10-26.)
- **Special, the day after it ends**
  - Title: The {savings / {term} GIC} special has ended
  - Body, GICs: {term} GICs are back to {regular rate}. GICs bought during the special keep {special rate} until they mature.
  - Body, savings: Savings is back to {regular rate}.

### Dividend rates (stage 8)

Sent like a rate change. A cut needs 7 days' notice; a raise can start right away.

- **Dividend rate change, when Dad saves it** (only when the number changes)
  - Title: The {Dow Jones / Nasdaq-100 / TSX} fund's dividend rate {drops from {old} to {new} / goes up from {old} to {new}} {on {date} / today}
    - Example: The Dow Jones fund's dividend rate drops from 1.8% to 1.0% on Oct 12
  - Body: {Dad's note} Dividends go into your savings on the first market day of January, April, July and October, using the rate on that day.
- **Dividend rate change, on the day it starts** (not sent when it started the day Dad saved it)
  - Title: The {fund} fund's new dividend rate is now {rate}
  - Body: It applies from today.

### A planned change is cancelled (stage 8)

Sent once, only to the kids who were told about the change: a rate change or special, a deposit limit change, or a dividend rate change. Nothing is sent for a change she was never told about (request expiry before its day, inflation, feature switches).

- **Rate change cancelled**
  - Title: The {savings rate / {term} GIC rate} change on {date} is cancelled
  - Special: The {savings / {term} GIC} special from {start} to {end} is cancelled
- **Deposit limit change cancelled**
  - Title: The deposit limit change on {date} is cancelled
- **Dividend rate change cancelled**
  - Title: The {fund} fund's dividend rate change on {date} is cancelled
- Body, all of them: {Dad's note} then either "The {savings rate / 1-year GIC rate / deposit limit / TSX fund's dividend rate} stays at {value}." or, when another change still happens that day, "On {date} the {…} will be {value}."
  - Example: Changed my mind. On Oct 13 the savings rate will be 2.25%.

### Time to answer a request (stage 8)

{days} is how long Dad had for that request: the rule in force on the day she asked (7 days to start; Dad can set 3 to 30). Each request keeps the time it had when she asked.

- **Dad changes how long he has to answer** (sent on the day the change takes effect: right away if it starts today, otherwise by that night's run; never repeated)
  - Title: Dad now has up to {days} days to answer your requests
  - Body: If he hasn't said yes or no to a deposit or withdrawal by then, it's cancelled and you can ask again. Requests you've already made keep the time they had.

### Deposit limit

A lower limit needs 7 days' notice (stage 8); a higher one can start right away.

- **Cap change**
  - Title: The deposit limit {goes up / goes down} from {old cap} to {new cap} {on {date} / today}
  - Body: {Dad's note} This is the most you can put in, minus what you take out. Interest and gains don't count.
  - Added when it goes down: If you've already put in more than that, nothing is taken away. You just can't add more for now.

### A mistake fixed (stage 8)

Sent right away when Dad adds to or takes from her savings to fix a mistake. The title is the same as her history line, so she can find it. {Dad's note} is exactly as he typed it; he sees this whole notice before he confirms. {line} is the history line it fixes, in her history's words (for example "Savings interest" or "Dad said not this time (money in)").

- **Title, fixing a line:** A correction · fixes {line} on {date}
- **Title, about a question with no line** (a question about a request): A correction · about your question from {date}
- **Body, money added:** Dad added {amount} to your savings. Dad said: "{Dad's note}"
- **Body, money taken out:** Dad took {amount} out of your savings. Dad said: "{Dad's note}"
  - Example: A correction · fixes Savings interest on Oct 1 · Dad added $1.24 to your savings. Dad said: "September interest was short"

### A price was fixed (the price fix, Nov 2026)

Sent when Dad fixes a stored close with "Fix a close" and one of her trades or dividends used it. A fix only ever adds (Dad, 2026-11-05). Money first; the units and the working are on the history line, under "How was this calculated?" (§3). {worth} is "worth about {n}¢" (to the nearest cent), "worth less than 1¢", or "worth about {amount}" from $1; for money it's the exact amount ("6¢", "$1.23").

- **Title:** A price was fixed
- **A buy at a close that was too high:** The {fund} fund's {date} close was really {right close}, not {stored close}, so your buy should have got a little more. We added the missing bit — {worth}. A fix like this can only add, never take away.
  - Example (#35): The Nasdaq-100 fund's Nov 5 close was really $647.05, not $648.58, so your buy should have got a little more. We added the missing bit — worth about 2¢. A fix like this can only add, never take away.
- **A sale by amount at a close that was too low:** … so your sale should have used a little less of your fund. We put the extra back — {worth}. A fix like this can only add, never take away.
- **When dividends were paid on those units in between** (Dad, 2026-11-14): "We added the missing bit and the dividends it would have earned — {worth}" (a buy), "We put the extra back and the dividends it would have earned — {worth}" (a sale); {worth} includes the dividends and their interest. The working says: "Your {date} dividend with those units would have been {amount}; you got {amount}, so {amount} was added, with {interest} of interest from {date} ({exact}, rounded up)."
- **A sale of everything at a close that was too low:** … so your sale should have paid a little more. We added the missing money and the interest it would have earned — {amount}. A fix like this can only add, never take away. (Without " and the interest it would have earned" when that interest is 0¢.)
- **A dividend from a close that was too low:** … so your dividend should have been a little more. We added the missing money and the interest it would have earned — {amount}. A fix like this can only add, never take away.
- Nothing is sent for a trade that was already in her favour.

### Questions

- **Dad answered**
  - Title: Dad answered your question
  - Body: {Dad's answer}

## 2. Errors on Buy / Sell and requests

Shown when she tries something the house rules don't allow. Nothing happens, and nothing is held.

### Any action

- Only a kid's account can do this.
- **The agreement isn't fully signed** (pre-launch audit, 2026-10-08; withdrawals, fund trades, buying or breaking a GIC, finishing onboarding):
  - Not signed yet: Sign your Big Bucks agreement with Mom or Dad first. (Block 2, M4, from Jan 2; until then "with Dad". Onboarding's own step refusal already said "with Mom or Dad".)
  - A new version (only new deposits wait; everything else keeps working under the version they both signed: Dad, 2026-10-08):
    - She hasn't signed it yet: Dad changed the house rules. Read your new agreement and sign it with Mom or Dad. New deposits wait until you have both signed. (Block 2, from Jan 2; until then "sign it with Dad".)
    - She has, Dad hasn't yet: You signed the new agreement! New deposits wait until Dad signs it too.
  - Her first agreement, before Dad signs, a second deposit: Your first deposit is already waiting for Dad.
  - **Her Home banner** while a new version waits: "Dad changed the house rules. Read your new agreement with Mom or Dad and sign it. New deposits wait until you have both signed. Everything else works like before." · **Read it**; after she signs: "You signed the new agreement! New deposits wait until Dad signs it too."
  - Dad hasn't countersigned: Dad hasn't signed your agreement yet. As soon as he does, this will work.
- **Dad, approving for a girl who never signed:** {name} hasn't signed her Big Bucks agreement yet, so nothing can be approved.
- **Dad, approving before he has countersigned:** {name} signed her agreement and is waiting for you to sign it too. Sign it first (it's at the top of Approvals), then approve this.
- **Dad's Settings → Logins** (PIN reset): "Reset {name}'s PIN" → "{name}'s PIN stops working now, and she's signed out on every device. You'll get a one-time code to give her: at her next sign-in she types it, then chooses a new PIN. She gets a notice." → "Give {name} this code: 123 456. It works for 7 days, and it's shown only this once. If it's lost, reset her PIN again." While waiting: "Waiting for her to choose a new PIN (her code works until {date})." A code that ran out: "Her code ran out before she used it, so she can't sign in. Reset her PIN again."

### Deposits

- **Before she has signed her agreement** (stage 8 B4; block 2, M4 from Jan 2): Before you can put money in, sign your Big Bucks agreement with Mom or Dad.

- The smallest deposit is $5.00.
- That's over your deposit limit. You can put in up to {room left} more.
- You've reached the deposit limit of {cap} for now. Money your savings earns doesn't count toward it.

### Withdrawals

- Choose how much to take out.
- You have {available} available to take out.
- The smallest withdrawal is $5.00, unless you're taking out everything that's left.

### Buying a GIC

- A GIC can be for 1, 3, 6 or 9 months, or 1 or 2 years.
- The smallest GIC is $10.00.
- You have {available} available.
- There is no rate for a {term} GIC yet.

### Breaking a GIC early

- That GIC isn't yours.
- This GIC has already {matured / been broken}.
- This GIC reaches its maturity date today, so you won't lose any interest. It will be ready to choose soon.

### Choosing what happens to a matured GIC

- That GIC isn't yours.
- This GIC hasn't matured yet.
- This GIC was broken early, so there's nothing to choose.
- You already chose what happens to this GIC.
- The 7 days to choose are over, so this money is moving to savings.
- Choose renew, a new term, or savings.
- A GIC can be for 1, 3, 6 or 9 months, or 1 or 2 years.
- There is no rate for a {term} GIC yet.

### Buying or selling a fund

- There's no fund called "{fund}".
- Choose buy or sell.
- "Sell all" is only for selling.
- Choose an amount or "sell all", not both.
- The smallest trade is $10.00.
- You've already traded the {fund} fund today. You can trade it again tomorrow.
- You have {available} available.
- You don't have any {fund} units to sell.
- There's no price for the {fund} fund yet, so it can't be sold by amount.
- Your {fund} units are worth about {value}, so you can sell up to that (or choose "sell all"). ({value} is the value she's shown, to the nearest cent. Typing exactly that value sells all of it instead of refusing.)

### "Something looks wrong?"

- Write your question first.
- That's a long question! Please keep it under 2,000 letters.
- That line isn't in your history.

### Graphs

- You can only see your own account.
- Choose a date range of up to about 10 years.

## 3. "How was this calculated?" (the working on each line)

- **Savings interest, on the 1st**
  - Same balance and rate all month: {Month}: {balance} × {rate} ÷ {365 or 366} = {daily interest} a day, for {days} days = {total}, rounded up to {amount}
    - Example: September: $250.00 × 2.0% ÷ 365 = $0.0137 a day, for 30 days = $0.4110, rounded up to $0.42
  - Balance or rate changed during the month: {Month}: {days} days of interest added up to {total}, rounded up to {amount}
- **GIC interest, at maturity:** {principal} × {rate} × {term months}/12 = {exact interest}, rounded up to {amount}
  - Example: $100.00 × 2.5% × 1/12 = $0.2083, rounded up to $0.21
  - When no rounding is needed: $100.00 × 5.0% × 12/12 = $5.00
- **Dividend** (pro-rata from 2026-10-08: only for the days she held the units; the yield is the one on the payment day):
  - The same units all quarter: {units} units × {last close of the quarter} × {yield} ÷ 4 = {exact}, rounded up to {amount}
    - Example: 0.23809524 units × $430.00 × 1.8% ÷ 4 = $0.4607, rounded up to $0.47
  - The same units on every day she had any: You owned {units} units for {days} of the quarter's {quarter days} days: {units} × {close} × {yield} ÷ 4 × {days}/{quarter days} = {exact}, rounded up to {amount}
    - Example: You owned 0.23809524 units for 74 of the quarter's 92 days: 0.23809524 × $430.00 × 1.8% ÷ 4 × 74/92 = $0.3706, rounded up to $0.38
  - Her units changed during the quarter: Your units changed during the quarter: on average about {average units} over its {quarter days} days. {average units} × {close} × {yield} ÷ 4 = {exact}, rounded up to {amount}
- **Interest for money that reached savings late** (a close or dividend that came after that day's interest was worked out; pre-launch audit): Interest for the {n} days your {sale's money / dividend} waited to reach your savings ({from} to {to}): {amount waited} at the savings rate = {exact}, rounded up to {amount}
  - Example: Interest for the 2 days your sale's money waited to reach your savings (Nov 17 to Nov 18): $510.00 at the savings rate = $0.0559, rounded up to $0.06.
- **Fund sale:** {units} units × {price} = {exact}, rounded up to {proceeds}
  - Example: 0.47619048 units × $215.00 = $102.3810, rounded up to $102.39
  - Added when the price fell before the close: The price fell, so {amount} needed more units than you had: you sold all of them.

(Anywhere a line says "rounded up to", that part is left out when the exact amount is already whole cents.)

## 4. Notes on her history lines

- **Buying a GIC:** Bought a {term} GIC at {rate}.
- **Breaking a GIC early:** Broke a {term} GIC early: your {principal} came back, and the {interest earned so far} of interest earned so far was given up.
- **Moving a matured GIC to savings:** Moved your matured GIC to savings.
- **Renewing or a new term:**
  - On the old GIC: Moved into a new {term} GIC at {rate}.
  - On the new GIC: A new {term} GIC at {rate}, from your matured GIC ({principal} + {interest} interest).
- **Moved automatically after her 7 days:** Moved to savings automatically: no choice was made by {last day to choose}.
- **Fund buy:** Bought {units} units of {fund} at {price} each.
- **Split:** {new}-for-{old} split: your {units before} units became {units after}. Each unit is worth less, so your holding is worth the same.

## 5. Market-move notes (no longer shown to the girls)

**Replaced by big market days** (block 2, S1, Dad 2026-11-16): since then the Graphs tab works each big day out live from the stored closes, under one general note (§10). The nightly still writes these note rows with the standard wording below, but they aren't shown, and **Settings → Market-move notes** is gone.

- **Big drop:** Big drop today. This happens a few times a year. Long-term, markets have recovered.
- **Big jump:** Big jump today. Markets go up and down, and one great day doesn't mean the next will be.

## 6. Screens: signing in, offline and "Updating…" (stage 6)

These come from the app's screens (`src/`), not the database, so wording edits here are a code change rather than a migration.

### Kid login

- **First time on a device:** Your username · Next
- **After that (her username is remembered on the device):** Hi, {her name}! · Enter your PIN · Not you?
- **Wrong PIN:** That PIN didn't match. Try again.
- **Wrong PIN, 2 or 1 tries left:** That PIN didn't match. {2 more tries / 1 more try} before a break.
- **Locked (5 wrong PINs in a row on her device, or 20 in a day from any devices):** Too many tries in a row, so this login is taking a break. Try again in {N minutes, up to 90; then N hours}, or ask Mom or Dad for help. ("Mom or Dad": Dad, 2026-12-03.) (A lock lasts 15 minutes; a second within a day, an hour; a third, 24 hours.)
- **Dad reset her PIN** (she typed his code): Dad reset your PIN. Choose a new 6-digit PIN. · Your new PIN · Type your new PIN again
  - The two don't match: Those didn't match. Choose your new PIN again.
  - Her new PIN is Dad's code: Choose a new PIN that isn't Dad's code.
  - Her new PIN was saved but signing in failed just then: Your new PIN is saved! Big Bucks couldn't sign you in just now. Try again in a minute with your new PIN.
- **Signed out by a PIN reset** (any action from a device whose session was ended): You were signed out. Please sign in again.
- **No connection to the server:** Big Bucks couldn't reach the bank. Check your internet and try again.
- **Anything else going wrong:** Something went wrong on our side. Please try again in a minute.
- **A login with no Big Bucks profile:** This login isn't set up for Big Bucks yet. Ask Dad.

(An unknown username gets the same "That PIN didn't match" answer as a wrong PIN, on purpose, so the login screen never reveals which usernames exist.)

### A screen that can't be shown (the app-wide safety net, Dad 2026-10-19)

- **Something went wrong on this screen**
  - Kid screens: Big Bucks couldn't show this page. Go back and try again. If it keeps happening, tell Mom or Dad what you were doing.
  - Dad's screens (everything under /parent, "View as" included): Big Bucks couldn't show this page. Go back and try again. If it keeps happening, note what you were doing and tell Buck.
  - Buttons: **Go back** · **Go to the start**

### Offline

- **You're offline** · Big Bucks needs the internet to show your money. It'll come back as soon as you're connected.

### "Updating…" (instead of her figures, while the nightly check has found something to fix)

- **Updating…** · Your numbers are being double-checked. They'll be back soon.

### The **?** explanations

The text comes from the glossary (`docs/GLOSSARY.md`; Dad can reword any explanation from **Settings → The ? explanations**); the button reads "What does "{term}" mean?" for screen readers, and the card closes with **Got it**.

### Placeholders until stage 7

- Home: Your savings, GICs and funds will show up here soon.
- Graphs, Buy / Sell and Wish List: Coming soon.
- Notices with none: Nothing new. You're all caught up!

## 7. Home and the GIC choice (stage 7)

From the app's screens (`src/kid/home/`, `src/kid/GicChoice.tsx`, `src/kid/History.tsx`), so edits are a code change. Notices themselves (titles and bodies) come from §1.

### Home

- **Total worth** · Watch your bucks grow.
  - **"Why save? Why invest?"** (block 2, S2; approved by Dad 2026-11-14): the Total worth **?** ends with a link, **Why save? Why invest? →**, that opens four cards, one at a time: each card's title and words, then **Next** (or **Done** on the last). Each card is a glossary entry, so Dad rewords it in Settings → **?** explanations (at most 400 letters); a blank line starts a new paragraph. The link hides if any card is missing.
    1. **Why save?** Saving means keeping some of your money for later instead of spending it all now. It helps you reach something bigger, like a wish on your Wish List. It also gives you a cushion for surprises, like a broken bike or a gift you forgot.
    2. **Why does interest help?** When your money is in savings or a GIC, the bank pays you a little extra for keeping it there. (In Big Bucks, that's Mom and Dad.) That's interest: your money earning money. The longer you leave it, the more it earns, and later your interest earns interest too.
    3. **Why do rising prices matter?** Most things cost a little more each year. That's called inflation. Money that just sits still buys a bit less every year. Money that grows at least as fast as prices keeps up.
    4. **Why do funds go up and down?** A stock fund owns tiny pieces of many real companies. Its price changes every day, and it can drop, sometimes a lot. Over many years, funds like these have usually grown more than savings, but nobody knows what will happen next. That's why fund money is money you can leave alone for a long time. Then, as its own paragraph: You choose your mix. There's no single right answer, just trade-offs.
- **"Your GIC grew!" card:** Your {term} GIC earned {interest}, so you now have {total}. Choose what happens next by {last day to choose}. · **Choose what's next**
- **Her days to choose are over** (block 1, item 4; Dad 2026-11-24): from the midnight after her last day to choose until the evening run, the card stays, calm, with the button greyed out: ⏰ **Time's up for this GIC.** Your {total} goes into your savings tonight. · **Choose what's next** (greyed out). The database says when (`gic_positions.choice_over`), never the phone's clock.
- **Notices:** the newest unread notice, with **Got it**; under it, "1 more new notice" or "{n} more new notices". GIC "ready" notices aren't repeated here, because a waiting GIC has its own card.
- **Savings:** On hold · Free to use (only while a request is holding money) · Earning {rate} a year, with the **?** for "Interest rate" (below) · Changing to {new rate} on {date} (when a change is announced)
  - **The Interest rate ? beside her rate** (Dad, 2026-10-26): the glossary words, then her own lines, worked out by the database (`kid_rate_help`):
    - During a savings special only, first: Right now you're earning the special {special rate} until {last day}, then {regular rate}. (Dad, 2026-10-27.)
    - At {rate} a year, every $100 earns {amount} in a year. (The plain meaning of the percent, for example "$1"; "about $2.13" when it isn't whole cents. {rate} is always the regular savings rate, never a special: a special lasts days, not a year.)
    - Your {savings} would earn about {amount} in a year. (Her own figure, like the real interest: monthly, each month rounded up. Not shown with nothing saved.)
- **GICs:** No GICs right now. A GIC locks your money away for a while and pays more interest than savings.
  - Each GIC: {amount} · {term} at {rate} · Ready {date} · {n} days to go · Earns {interest} by then
  - Matured and waiting: Ready now! · **Choose**
  - Her days to choose are over (block 1, item 4): ⏰ Time's up for this GIC. Your {total} goes into your savings tonight. · **Choose** (greyed out)
- **Stock funds:** Your mix · {fund} {n}% · Last market day, {date} (with the **?** for "Daily change")
  - Each fund: {fund} **?** · Yours: {value}, or You don't own any yet
  - The fund **?** (glossary, one per fund; Dad, 2026-10-19):
    - Dow Jones fund (DIA): On the news, the Dow Jones is measured in points (about 45,000). Your fund's price is the price of one unit of DIA, a real fund that follows the Dow Jones. When the Dow Jones goes up 1%, DIA goes up about 1% too. Watch the percent, not the number.
    - Nasdaq-100 fund (QQQ): On the news, the Nasdaq-100 is measured in points. Your fund's price is the price of one unit of QQQ, a real fund that follows the Nasdaq-100. When the Nasdaq-100 goes up 1%, QQQ goes up about 1% too. Watch the percent, not the number.
    - TSX fund (XIC): On the news, the TSX (the S&P/TSX Composite) is measured in points. Your fund's price is the price of one unit of XIC, a real fund that follows the TSX. When the TSX goes up 1%, XIC goes up about 1% too. Watch the percent, not the number.
  - The daily change, with its day (Dad, 2026-11-03): ▲ Up {n}% on {date} · ▼ Down {n}% on {date} · ● No change on {date}. Both directions are shown equally clearly, in calm colours, never red.
  - **The funds switch to a new day together** (the price fix, Dad 2026-11-09): "Last market day" names the newest day all her funds have. A fund whose close for a newer market day is still missing says so under its name: Today's {fund} close comes in later (or "The {fund} close for {date} comes in later" for an earlier day). A fund whose market was closed that day (Canada Day, for example) isn't late and says nothing.
- **Recent activity** · See all · Nothing here yet. Your story starts with your first deposit!
- **"Updating…"** in place of any amount: Updating… Your numbers are being double-checked. They'll be back soon.
- **If Home can't load:** Big Bucks couldn't load your money just now. Please try again in a minute. · Try again

### History lines (Home's recent activity and "See all")

| Line | Words | Amount shown |
|---|---|---|
| Deposit | Money in | +{amount} |
| Withdrawal | Money out | −{amount} |
| Savings interest | Savings interest | +{amount} |
| GIC interest | Interest from your {term} GIC | +{amount} |
| Dividend | Dividend from {fund} | +{amount} |
| GIC bought | Bought a {term} GIC at {rate} | {amount} |
| GIC renewed | Renewed: a new {term} GIC at {rate} | {amount} |
| GIC to savings | GIC moved to savings (or "…automatically" after 7 days) | {amount} |
| GIC broken early | Broke a GIC early | {amount} |
| Fund bought / sold | Bought {fund} · Sold {fund} | {amount} |
| Split | {fund} split its units · Same value, more units. | |
| Correction | A correction · fixes {line} on {date} (or: A correction · about your question from {date}), with Dad's note | +/−{amount} |
| A price was fixed (the price fix) | A correction · fixes {line} on {date}; its working opens under "How was this calculated?" (§3) | +{units} units (a buy's or sale's missing units, at no cost) or +{amount} |
| Penalty | A penalty (its note opens under "How was this calculated?", §9) | −{amount} |
| Waiting | Asked to put money in · Asked to take money out (Waiting for Dad) · Buying {fund} · Selling {fund}, with the close it waits for (below) | {amount}, or All of it |

**A waiting trade names its close** (the price fix, Dad 2026-11-09), the same here and on Buy / Sell's Waiting list, worded by the database (`waiting_words`):
- Before the close: Waiting for today's 3:00 pm close (Nov 9) · asked Nov 6 (or "Monday's 3:00 pm close (Nov 9)", "tomorrow's …" when it's a later day; the time is 2:00 pm when Toronto is on summer time).
- After the close, until the close is confirmed at 9:00 pm and the evening's run settles it: Waiting for today's close to be confirmed (Nov 9) · asked Nov 6 ("yesterday's close" if it's late).
| Declined | Dad said not this time (money in / money out) · Dad says: "{reason}" | {amount} |
| Expired | A request ran out of time · Nobody answered in time, so it was cancelled. You can ask again any time. | {amount} |

- **"See all" page:** Your history · Show more · Back to Home

### The GIC choice

- 🎉 **Your GIC grew!** Your {term} GIC matured and earned {interest}. You now have {total}.
- **Choose by {date}.** If you don't choose by then, your {total} moves to savings, where it's safe and still earning interest. Until you choose, it earns the savings rate ({rate} a year).
- **What would you like to do?**
  - **Keep it growing:** Another {term} GIC at {rate}. (adds "(special rate!)" during a special)
  - **Try a different length:** Pick a shorter or longer GIC. Then **How long?** with each term and its rate, and "Special! Last day: {date}" on a special.
  - **Move it to savings:** Use it any time. Savings pays {rate} a year.
- **Before anything happens:**
  - Put {total} into a {term} GIC at {rate}? · It will earn {interest} of interest. · It's ready in {term}. Then you choose again. · Taking it out early means losing that interest.
  - Move {total} to savings? · You can use it any time. · It earns {rate} a year in savings.
  - **Yes, do it** · **Go back**
- **Done:** 🎉 Done! Your {total} is growing in a new {term} GIC. Great patience! · or: Your {total} is in savings. · **Back to Home**
- **Nothing to choose** · There's nothing to choose for this GIC right now.
- **Opened after her days to choose are over** (block 1, item 4): ⏰ **Time's up for this GIC.** Your {total} goes into your savings tonight. · **Back to Home**

### Glossary change

- **Daily change** (new wording, in the migration `20261005000000_kid_home.sql`): How much a fund went up or down since the market's last day, as a percent. Markets go up and down all the time, and one day doesn't matter much. What counts is how it does over months and years.

## 8. Buy / Sell (stage 7)

From the app's screen (`src/kid/trade/`: wording in `tradeText.ts` and `moves.ts`), so edits are a code change. The **problems** she can hit (over the limit, too small, already traded today, and so on) are the database's own messages in §2, shown word for word. The screen checks them as she types, after she pauses, using `move_preview`. Times like "Monday's 3:00 pm close (Nov 2)" are worked out by the database.

### The form

- **Buy / Sell** toggle
  - Buy: Put money into savings, a GIC or a fund.
  - Sell: Take money out of a GIC, a fund or savings.
- **From** and **To** lists. Every move goes through savings:
  - Buy: 💵 Cash from Dad → 🐷 Savings; or 🐷 Savings → 🔒 A new GIC, 📈 Dow Jones fund (DIA), 📈 Nasdaq-100 fund (QQQ) or 📈 TSX fund (XIC)
  - Sell: 🔒 One of your GICs (🔒 Your GIC when she has just one; she picks which on cards below), 📈 {fund} (funds she has units of), or 🐷 Savings → 🐷 Savings; 🐷 Savings → 💵 Cash to you
  - A fund already traded today: {fund} (traded today, again tomorrow)
  - Under the pickers, when a fund is picked: About the {fund} (with that fund's **?**)
  - Nothing to sell: You don't have any GICs or funds to sell right now.
- **How much?**
  - Under the box:
    - Deposit: You can put in up to {deposit room} more.
    - Fund sale: Your {fund} is worth about {value}. (The same value as Home, to the nearest cent. Typing it sells all of her units.)
    - Anything else: {available} free to use.
    - Each has a **?**: Deposit cap, Unit price or Available.
  - Fund sale: **Sell all of it** (the box then reads "All of it").
- **Breaking a GIC** (no amount box): **Which GIC?** with a card for each of her GICs, tapped to choose:
  - {amount} · {term} GIC at {rate} · Ready {date} (a GIC that matures today: Ready today)
  - Under the cards: A GIC comes out all at once. (**?** Breaking a GIC early)
- **Buying a GIC: How long?** Each term with its rate, "earns {interest}" on her amount once it's checked, and "Special! Last day: {date}" on a special.
- **Notes instead of the amount box:**
  - You've already traded the {fund} today. You can trade it again tomorrow. One trade per fund each day helps you think it through.
  - This GIC is ready today, so you won't lose any interest. It will be ready to choose soon.
- **Next.** For a GIC before a term is picked, the button reads "Pick how long first". While checking: Checking…
- **If the check can't reach the bank:** Big Bucks couldn't check that just now. Please try again.

### Typing an amount

Shown under the box; nothing is checked with the bank until the amount makes sense.

- **Negative:** Amounts can't be less than zero. Type how much, like 25.
- **Letters or other characters:** Use numbers only, like 25 or 12.50.
- **A comma for cents ("12,50"):** Use a dot for cents, like 12.50.
- **More than 2 decimals:** Money only goes down to cents, so use at most 2 numbers after the dot, like 12.50.
- **Zero:** Type an amount bigger than $0.
- **8 digits or more:** That's a really big number! Check it and try again.

"$25", "25", "12.5" and "1,000" are all fine.

### Warnings (⚠️ cautions, 💡 good to know)

- ⚠️ **Breaking a GIC early:**
  - Moving money out of this GIC before it's ready means you lose all {interest earned so far} of interest earned so far. If you wait until {maturity date}, it earns {interest at maturity}.
  - If it hasn't earned anything yet: This GIC hasn't earned any interest yet. If you wait until {maturity date}, it earns {interest at maturity}.
- ⚠️ **Selling a fund worth less than she paid:** Your {fund} is worth {value} right now, but you paid {cost}. Selling now makes a loss of {loss} final. Markets go up and down, and nobody knows what comes next. (**?** Loss)
- 💡 **Deposit:** Dad needs to say yes first. Give him the cash, and it lands in your savings when he approves.
- 💡 **Withdrawal:** Withdrawals wait at least 24 hours, so you can sleep on it. Dad can say yes from {Oct 6 at 9:00 am}. Until then, this money is on hold.
- 💡 **Fund buy:** Your buy happens at {Monday's 3:00 pm close (Nov 2)}, at that day's price. It could be higher or lower than today's. The close is confirmed in the evening, by about 9:30 pm, then your units appear. (**?** Market close)
- 💡 **Fund sale, by amount:** Your sale happens at {close}. You'll get {amount}, as long as your units are still worth that much at the close. If they're worth less, you'll sell all of them. The close is confirmed in the evening, by about 9:30 pm, then the money goes into your savings.
- 💡 **Fund sale, all of it:** Your sale happens at {close}. You'll get whatever your units are worth at that day's price. The close is confirmed in the evening, by about 9:30 pm, then the money goes into your savings.
  - (The price fix, Nov 2026: "…so you'll see how many units you got after the close" became the confirmed-close sentence.)
- 💡 **Fund sale, typing the value she's shown:** That's what all of your {fund} is worth, so this sells all of it. (Then the "all of it" note above, and the summary asks "Sell all of your {fund}?".)

The close reads "today's 2:00 pm close", "tomorrow's 2:00 pm close", "yesterday's …", or "{weekday}'s {time} close ({date})".

### The summary before anything happens

Each summary ends with **Yes, do it** and **Go back**.

- **Deposit:** Ask Dad to put in {amount}?
  - It goes into your savings once Dad says yes.
- **Withdrawal:** Ask to take {amount} out of your savings?
  - Dad can say yes from {time}.
  - Until then, this money is on hold.
- **GIC:** Put {amount} into a {term} GIC at {rate}?
  - It earns {interest} of interest by {date}.
  - It's locked for {term}. Taking it out early means losing the interest.
- **Break a GIC:** Take your {term} GIC out early?
  - Your {amount} goes back into savings.
  - You give up the {interest} of interest it has earned so far. (If it hasn't earned any yet: You give up the {interest at maturity} it would earn by {date}.)
- **Fund buy:** Buy {amount} of {fund}?
  - It happens at {close}.
  - Until then, the money is on hold in your savings.
- **Fund sale:** Sell {amount} of your {fund}? (or: Sell all of your {fund}?)
  - It happens at {close}.
  - The money goes into your savings.
  - If it's down: It's worth {loss} less than you paid.

### Done

Each ends with **Back to Home** and **Make another move**.

- **Deposit:** Asked! Dad will see your request. Your {amount} lands in savings when he says yes.
- **Withdrawal:** Asked! Dad can say yes from {time}. Until then, the money stays on hold.
- **GIC:** 🎉 Done! Your {amount} is growing in a {term} GIC. It's ready on {date}.
- **Break a GIC:** Done. Your {amount} is in savings.
- **Fund buy:** Done! Your {fund} buy happens at {close}.
- **Fund sale:** Done! Your {fund} sale happens at {close}. The money goes into your savings.

### Waiting (her requests that haven't happened yet; read-only)

Each line ends with "· asked {date}". With nothing waiting: Nothing waiting right now.

- Asked to put in {amount} · Waiting for Dad
- Asked to take out {amount} · Dad can say yes from {time} (after the 24 hours: Waiting for Dad)
- **Past its days** (block 1, item 4; Dad 2026-11-27), with ⏰ instead of ⏳ and no "asked" date. Only deposits and withdrawals wait for Dad, so only they run out of time:
  - Asked to take out {amount} · This request ran out of time. It will be cancelled tonight, and its money is no longer on hold after that.
  - Asked to put in {amount} · This request ran out of time. It will be cancelled tonight.
  - The run expires requests once each evening, so one that runs out after tonight's run says **tomorrow evening** instead of tonight (the database says which: `cancels_tonight`).
  - **Dad's Approvals** (parent only), Approve and Decline greyed out: Ran out of time on {date and time}. It will be cancelled tonight, and the {amount} she had on hold goes back to her then. (A deposit: Ran out of time on {date and time}. It will be cancelled tonight.) The same "tomorrow evening" rule. Until Nov 2026: "This has expired. Tonight's run releases it, and she's told why."
  - **The database refuses a late Decline** (block 2, M3, from Jan 2), as it already refused a late Approve, with the same words: This request ran out of time on {date and time} (after {n} days), so it has expired. She can make a new one. The request stays waiting and its hold stays on until the evening run expires it.
- Buying {fund}: {amount} · Waiting for today's 3:00 pm close (Nov 9) · asked Nov 6
- Selling {fund}: {amount} or all of it · the same waiting line (see §7, History lines)

### "Updating…" and errors

- **Updating…** Your numbers are being double-checked. They'll be back soon. You can make moves again once they're back.
- **If Buy / Sell can't load:** Big Bucks couldn't load your money just now. Please try again in a minute. · Try again

## 9. Notices, "How was this calculated?" and "Something looks wrong?" (stage 7)

From the app's screens (`src/kid/notices/`, `src/kid/home/ActivityList.tsx`, `src/kid/History.tsx`), so edits are a code change. Notice titles and bodies are §1; the working itself is §3 and §4, written by the database when the line was posted.

### The notices list (the bell)

- **Notices** · each notice: {title} · **New** (if she hadn't seen it) · {body} · {date}
- A "Dad answered your question" notice also has **See your questions**, which goes to her questions on the history page.
- Opening the list marks what's on it as read. The **New** tags stay until she leaves the list.
- **Nothing yet:** Nothing new. You're all caught up!
- **Show more** (after 50) · **Back to Home**
- **If it can't load:** Big Bucks couldn't load your notices just now. Please try again in a minute.

### A history line, opened (tap any line on Home or "See all")

- **How was this calculated?** followed by the line's working, on savings interest, GIC interest, dividends, fund buys and sales, a GIC broken early, and a penalty. Example: "$100.21 × 2.5% × 1/12 = $0.2088, rounded up to $0.21".
- Her questions about that line:
  - **You asked** ({date}): {her question}
  - **Dad answered** ({date}): {Dad's answer}, or: Waiting for Dad's answer.
- **Something looks wrong?**
  - What looks wrong? Dad will see this line with your question. (a box to type in)
  - **Send to Dad** · **Cancel**
  - **Nothing typed:** Write your question first.
  - **Sent:** Sent! Dad will answer here, and you'll get a notice when he does.
  - **A line that's a request** (waiting, declined or expired) has no ledger entry to attach yet, so the question is saved starting with: About "{line}, {amount}" on {date}: …
  - Other problems are the database's own words (§2, "Something looks wrong?").

### Your questions (on the "See all" page)

- **Your questions** · every question, newest first, with Dad's answer or "Waiting for Dad's answer."
- **None yet:** No questions yet. If a line ever looks wrong, tap it and choose "Something looks wrong?".

## 10. Graphs (stage 7)

From the app's screens (`src/kid/graphs/graphText.ts`), so edits are a code change. Big market days are worked out live (below); the old market-move notes are §5; the database's own errors are §2, "Graphs". The two new **?** words, **Growth** and **Money earned**, are in the glossary.

### Every graph

- **Graphs** · tabs, in one row (Dad, 2026-12-18): **Total worth** · **Mix** · **GICs** · **Funds**. The simpler view: **Total worth** · **Mix**. Old links to Growth or Money in open Total worth.
- **Words to know:** each word with its **?** beside it.
- **Time range:** **1M** · **3M** · **6M** · **1Y** · **All** · **Since I bought** (screen readers hear "1 month", "3 months", "6 months", "1 year", "All of it", "Since your first buy")
- **Show in:** **$** · **%** (screen readers hear "Dollars" and "Percent"). Only on How each option grew and Funds.
- **Show as a table** · **Hide the table** (newest day first)
- **Loading:** Loading the graph…
- **If it can't load:** Big Bucks couldn't load this graph just now. Please try again in a minute. · **Try again**
- **Nothing yet:** Nothing to show yet. Once you have money in Big Bucks, it'll show up here.
- **While the nightly check is fixing something:** the "Updating…" message (§6) instead of the graph.

### Total worth over time

Redrawn for Dad, 2026-12-18: her total worth next to what she's put in (it was five stacked layers).

- Your total worth, next to the money you've put in (minus what you've taken out). The gap between them is what your money earned.
- **Words to know:** Total worth · You put in · Money earned. "You put in" opens the glossary's "Net deposits" under the name this screen uses (Dad, 2026-12-18); Settings → ? explanations still lists it as Net deposits.
- **Above the chart:** **Worth now** {amount} · **You put in** {amount} · **Your money earned** {amount, signed} (green when up; calm purple when down, never red). When it's down: Right now your total worth is less than you put in. Funds go up and down, so that can change.
- **When she's ahead**, under "Your money earned": That's what your money has made for you. 🎉
- **The switch:** **Worth** · **Earned** (screen readers hear the group as "Which line?"). Worth is the graph as it opens.
- **On Earned** (what her money earned, worth minus put in, around a $0 line; the same purple above and below it, never red): Only what your money earned. Putting money in or taking it out doesn't move this line.
  - **When the time shown doesn't begin at $0:** It starts at {amount, signed} because that's what your money had already earned by {date}. Pick All to see it from $0. / It starts at {amount, signed} because your total worth was less than you put in on {date}. Pick All to see it from $0.
  - **Tooltip:** Your money earned · Total worth · You put in, and on a day money moved, the same line as on Worth.
- The key: **Total worth** (purple line) · **You put in** (grey line) · **Your money earned** (the tinted gap) · **Below what you put in** (grey stripes, only when her total worth was below what she put in at some point in the time shown).
- **Money in** (a filled dot) · **Money out** (a hollow dot) · A dot marks a day you put money in or took it out, so new money isn't mistaken for growth.
- **Tooltip:** Total worth · You put in · Your money earned · Savings · GICs · Funds (each kind she's had in the time shown), and on a day money moved: You put in {amount} that day / You took out {amount} that day.
- **Table:** Day · Total · You put in · Earned · each option · Money in or out
- **For screen readers, on the graph:** Total worth over time: {amount} today. Then: So far, your money has earned {amount}. 🎉 / Right now your total worth is {amount} less than you put in. Funds go up and down, so that can change. / Your total worth is the same as the money you put in.

### How each option grew (a second card on Total worth)

It shares Total worth's time buttons.

- **Above the graph:** Since {date}, the same time as the graph above.
- How much each option grew by itself. Money you put in or take out doesn't count, only what it earned.
- **Words to know:** Growth · Risk
- The key: each option with its growth, like **+1.11%** (or in dollars, **+$4.50**).
- The same dots as Total worth, on the line where the money moved. **Tooltip:** {option} · You put in {amount} that day
- **When she has savings:** Savings interest arrives on the 1st of each month, so the savings line steps up a little then.
- Savings grows slow and steady, GICs grow in a step when they're ready, and funds bounce up and down.

### My mix today

- Where your money is today.
- **Words to know:** Diversification
- In the middle of the ring: **Total** {amount}, or the option she points at or taps and its amount.
- The key: {option} **{percent}%** · {amount} (whole percents that add up to exactly 100)
- Spreading your money out is called diversification: one bad day doesn't hurt as much.
- **With everything in one place:** All your money is in {option} right now.
- **Table:** Option · Worth · Share

### GIC ladder

- When each of your GICs is ready, so you can see when your money unlocks.
- **Words to know:** GIC ladder · Maturity
- Each GIC: {amount} · {term} at {rate} · a bar from today to its ready date · Ready {date}: {what she'll get}, or Ready now: {amount}
- Under the bars: Today · 1 year · 2 years
- **None:** You don't have any GICs right now. You can buy one on Buy / Sell.
- **Table:** GIC · Started · Ready (or Now) · You'll get

### Stock fund detail

- The price of one unit of a fund, with your buys and sells marked.
- **Words to know:** Unit price · Volatility · Rate of return
- **Which fund?** Dow Jones · Nasdaq-100 · TSX (the buttons keep the short names to fit a phone; screen readers hear the full label)
- Under the fund's change: Price of one unit of {DIA / QQQ / XIC} (with the **?** for that fund)
- **Her figures, labelled apart:**
  - **1M, 3M, 6M:** **The fund's change while you had it** {growth %} · **Your money's change** {dollars} · or: You didn't own any {fund} in this time.
  - **When they point opposite ways** (one plain sentence under them):
    - Fund up, money down: These point different ways because of timing: you had more money in the {fund} on its down days than on its up days. When you buy matters, not just what you buy.
    - Fund down, money up: These point different ways because of timing: you had more money in the {fund} on its up days than on its down days. When you buy matters, not just what you buy.
  - **Since I bought:** **Worth now** {value} · **You paid** {cost} · **Your money's change** {gain} ({percent}) · or: You don't own any {fund} right now.
- **The whole fund:** Over the whole time shown, the {fund} went up {percent}. / …went down {percent}. / …didn't change.
- **Above the chart, big** (Dad, 2026-12-18): the latest price (to the cent, as in the pop-up; every decimal is in the table) · ▲ or ▼ {the fund's change} over the time shown.
- The marks: ▲ **You bought** · ▼ **You sold** · ◇ **Big market days** · a dashed line: **What you paid for one unit, on average**
- **On the dashed line** (Dad, 2026-12-18): You paid {amount} a unit. At the right end of the line on a tablet or computer; beside it on a phone. Only with **$**, and only for a fund she holds that cost her $1.00 or more. It's the same average a sale uses for "Those units cost you {their cost}" (`kid_fund_paid`).
- Her trades: {date} · You bought {amount} at {price} / You sold {amount} at {price}
  - **After "Fix a close" added units or money** (Stage 12 block 1, Dad 2026-11-16): the fixed close and what the fix gave her, then "· price fixed **?**". Example: "You bought $10.00 at $523.33 · price fixed". A fixed sale of everything shows the money the fix added (not its interest).
  - **After a fix that changed nothing for her** (the old close was in her favour): the price she got, then "· price fixed, you kept the better price **?**". Example: "You sold $20.00 at $650.10 · price fixed, you kept the better price".
  - The **?** (glossary "Price fixed", editable in Settings → ? explanations): "The price Big Bucks first used for this day was wrong. Mom and Dad fixed it, and you got everything you were owed. Your notice has the details."
  - The graph's pop-up and the table's "You" column say the same, without the **?**.
- **Big market days** (block 2, S1, Dad 2026-11-16): a day a fund's close moved more than 2% from the stored close before it, worked out live from the stored closes (so a fixed close fixes its big day). A weekly backfill close never counts, and a split counts in after-split terms, so it's never a big day.
  - Under the heading, once: "Markets have big days in both directions — sometimes a few in a row. One big day doesn't tell you what comes next, and over many years markets have usually recovered from drops."
  - Then one line per day: {date} · ▼ down {n}% / ▲ up {n}%, to one decimal, the arrow and words in the calm down / up colours. Example: "Nov 5 · ▼ down 6.3%".
  - The graph's ◆ pop-up says the same ("▼ down 6.3%"), and the table's Change column adds it: "+4.20% · ▼ down 6.3%".
- Buying low and selling high is hard to time. Nobody knows tomorrow's price.
- **Table:** Day · Unit price · Change · You

## 11. Onboarding, the account agreement and What's new (stage 8 B4, draft for Dad's review)

**Status:** built in B4. Onboarding happens once, with Dad beside her (about 30 minutes). Steps for a feature that's switched off for her are skipped: the Wish List step if `wishlist` is off, and "Make it yours" if `personalisation` is off.

**Onboarding comes first** (Dad's B4 review, 2026-10-07): until it's finished, the rest of the app is locked. It unlocks as soon as she and Dad have both signed and her first deposit is in, so her first decision can open Buy / Sell. The bottom tabs and the bell stay visible but greyed out, and can't be opened. Tapping one shows, at the top of her step for a few seconds (in the page, so it never covers anything):

- Finish setting up first, then all of Big Bucks is yours!

Typing another app address brings her back to her step. If she leaves partway, she comes back to the step she was on (and the tour card), on any device. Dad's "View as" isn't locked.

**Numbers are never typed into the wording.** Each `{placeholder}` below is filled in from the database at the moment the screen is shown, so a change Dad makes in Settings shows up here by itself.

| Placeholder | Where it comes from | Today |
|---|---|---|
| `{cap}` | Setting `deposit_cap_cents`, in force today | $1,000.00 |
| `{expiry_days}` | Setting `request_expiry_days`, in force today | 7 |
| `{savings_rate}` | Today's savings rate (`current_rates`) | 2.0% |
| `{gic_lowest}`, `{gic_highest}` | Today's lowest and highest GIC rates (`current_rates`; lowest and highest rather than by term, so an inverted month still reads right) | 2.5%, 6.0% |
| `{cut_notice_days}` | The database's notice rule for a cut to a rate, dividend rate or the deposit limit | 7 |
| `{withdraw_wait_hours}` | The database's cooling-off rule for withdrawals | 24 |
| `{min_savings}`, `{min_invest}` | The database's minimums (savings; a GIC or a fund) | $5.00, $10.00 |
| `{gic_choice_days}` | The database's rule for choosing what happens to a matured GIC | 7 |
| `{goal_wait_days}` | The database's rule for how long a wish waits before it can become a goal | 7 |
| `{name}` | Her name | |

The last five are fixed rules in the database today, not Settings numbers. The screens will read them from the same place the rules are checked, never from a copy.

A **?** after a word opens its explanation (GLOSSARY.md).

### Welcome

- **Title:** Welcome to Big Bucks, {name}!
- **Under it:** Watch your bucks grow.
- **Body:** This is your very own bank and investing account. The money is real: Dad keeps the cash, and Big Bucks keeps track of every cent.
- **What we'll do together** (a numbered list; switched-off steps are left out and the rest renumbered):
  1. A quick look around
  2. Make it yours
  3. Your first wish
  4. Your Big Bucks agreement
  5. Your first decision
- **Button** (the only one): Let's get started

### 1. A quick look around (the tour; she can skip it)

One card at a time, and every card is part of onboarding (there is no skip). **Buttons:** Next · Back. The last card says **Done** instead of Next.

1. **Home 🏠**
   - Home shows everything you have. Your total worth **?** is at the top.
   - Under it are your three ways to grow money: savings, GICs and stock funds.
   - When something needs you, like a GIC that has matured, a banner tells you.
2. **Three ways to grow your money**
   - Each one has a good side and a catch: getting your money back quickly, or giving it time to grow more.
   - 🐷 **Savings** **?**: safe, and ready whenever you need it. It earns {savings_rate} a year in interest **?**, paid on the 1st of every month. New money always lands here first.
   - 🔒 **GICs** **?**: you promise to leave your money alone for a while, from 1 month to 2 years (the term **?**). In return you earn more: right now from {gic_lowest} to {gic_highest} a year. Your rate is locked in **?** the day you buy.
   - 📈 **Stock funds** **?**: a tiny piece of lots of companies, in three funds: Dow Jones, Nasdaq-100 and TSX. Over many years they have usually grown the most, but they go up and down, and they can be worth less than you put in.
3. **Graphs 📊**
   - Graphs show how your money has grown, and how each option did.
   - Tap any **?** to learn what a word means.
4. **Buy / Sell 🔁**
   - This is where you move your money.
   - Putting money in or taking it out waits for Dad, because real cash changes hands.
   - Moving money between your options happens by itself. Stock funds buy and sell at the next market close **?**.
5. **Wish List ⭐** (only if the Wish List is on)
   - Add things you'd love to have, and see how close you are.
   - Mom and Dad can see your wish list.
6. **The bell 🔔**
   - Notices from Dad and from Big Bucks land here, like a new rate or a request that's done.
   - A number on the bell means something new to read.

### 2. Make it yours (only if "Make it yours" is on)

- **Title:** Make it yours
- **Pick your colour** (her theme colours)
- **Pick your animal** (the avatars)
- **Under them:** You can change these any time.
- **Button:** Looks great!

### 3. Your first wish (only if the Wish List is on)

- **Title:** What would you love to save up for?
- **Fields:** What is it? · About how much? (you can skip this) · How much do you want it? (1 to 5 stars)
- **Under them:** Mom and Dad can see your wish list.
- **Buttons:** Add it · Skip for now
- **Added:** Added to your Wish List! If you still want it in {goal_wait_days} days, you can make it a savings goal.

### 4. Your Big Bucks agreement

This is **version 2** (Dad, 2026-11-27; `20261128000000_agreement_v2.sql`), the one the girls sign at launch. "Mom or Dad" wherever it's about reading, talking or asking; "Dad" only where it's something only his parent sign-in can do. Version 1 stays in the database exactly as signed: its intro and sign line said "with Dad" ("When you both agree, you each sign."), rule 2 ended at "grow past {cap}.", rule 8 said "When a GIC finishes", and rule 14 said "tell Dad."

- **Title:** Your Big Bucks agreement (block 2, N1: "(version N)" only when she re-signs a changed agreement, never on her first one, so the girls' first agreement at launch has no version in its title)
- **Intro:** These are the house rules. Read them with Mom or Dad, and ask about anything that doesn't make sense. When you agree, you sign, and then Dad signs too. A copy stays in your history.
- **The rules:**
  1. 💵 **The money is real.** Dad keeps the cash, and Big Bucks keeps track of every cent he owes you.
  2. 🐷 **New money goes into savings first.** You can put in up to {cap} altogether. Taking money out gives you room again. Interest and growth don't count, so your money can grow past {cap}. Money comes out of savings too. To cash out a fund or GIC, move it to savings first.
  3. 🎁 **Birthday money and allowance can go in too.** Ask for a deposit the usual way, and it has to fit under your deposit cap.
  4. 🙋 **Dad says yes first** when money goes in or out, because real cash changes hands. Dad has up to {expiry_days} days to answer. If he hasn't answered by then, the request is cancelled and you can ask again.
  5. 😴 **Sleep on it.** When you ask to take money out, Dad waits at least {withdraw_wait_hours} hours before he can say yes, so you have time to think it over.
  6. ✋ **Money on hold.** While a request is waiting, its money is on hold **?**, so you can't use the same money twice.
  7. 🔢 **The smallest amounts** are {min_savings} for savings, and {min_invest} for a GIC or a stock fund.
  8. 🔒 **A GIC is a promise.** You leave the money for the whole term. If you break the promise early, you get your money back but you lose all its interest. When a GIC matures **?**, you have {gic_choice_days} days to choose what's next, or it moves to your savings.
  9. 📉 **Stock funds go up and down, and losses are real.** If a fund is worth less when you sell, you get less. A big drop can turn $100 into $80, and sometimes less, for a while. Markets have usually come back, but it can take a long time.
  10. 📈 **One trade per fund each day.** You can buy or sell each fund once a day. Buys and sells happen at the next market close.
  11. 📣 **Rates can change**, like at a real bank. If a rate or your deposit cap is going down, Big Bucks tells you at least {cut_notice_days} days before. Good news, like a higher rate, can start right away. A GIC you already have keeps its rate.
  12. ⚖️ **Fair for both of you.** You and your sister get the same rates and the same rules.
  13. 🔍 **Ask any time.** If something ever looks wrong, tap "Something looks wrong?" and Dad will answer. If there's a mistake, Dad fixes it openly, with a note you can read, and rounding always goes your way.
  14. 🔑 **Your PIN is yours.** Don't share it, not even with your sister. If you think someone knows it, tell Mom or Dad.
  15. 👀 **Mom and Dad can see your account.** They can look at your Big Bucks screens any time, just like your wish list.
     - If the Wish List is off for her, the sentence ends at "any time."
- **Dad's promises:** Dad keeps your cash safe, answers your requests, and fixes any mistake openly, with a note, rounding in your favour.
- **Her signature:**
  - I've read these rules with Mom or Dad, and I agree. — {name}
  - **Button:** Sign my agreement
- **After she signs:**
  - You signed it! Now it's Dad's turn.
  - Dad signs on his own phone. You'll get a notice when he does.
- **Notice when Dad signs** (to the bell):
  - Title: Your agreement is signed!
  - Body: Dad signed it too. You can read it any time in your history.
- **History line:** Your Big Bucks agreement · signed {her date}, Dad signed {Dad's date}
  - A re-signed agreement (block 2, N1: not her first, whatever its number): Your Big Bucks agreement (version {n}) · signed {her date}, Dad signed {Dad's date}. Dad's own lines (Approvals, his log) keep the version number.
  - Opened, it shows the rules exactly as they were when she signed, numbers included, with both dates. Under them: Numbers like your deposit cap can change after you sign. When one does, you get a notice in the bell.

### When the house rules change (a new version to sign)

Only when a rule itself changes: a new rule, or a rule reworded. A number changing (the cap, how long Dad has to answer, a rate) doesn't need a new signature; she gets that change's usual notice. Every earlier version stays in her history, exactly as signed.

- **Notice** (to the bell):
  - Title: Your Big Bucks agreement has changed
  - Body: Dad changed the house rules. Read the new version with Mom or Dad, and sign it when you agree. Your old agreement stays in your history.
- **Home banner:** Your Big Bucks agreement has changed. · **Read it**
- **The new version:**
  - Title: Your Big Bucks agreement (version {n})
  - Intro: Some house rules have changed. Read them with Dad, and ask about anything that doesn't make sense. When you both agree, you each sign.
  - Each rule that's new is marked **New**, and each rule that's reworded is marked **Changed**.
  - Her signature, the "Now it's Dad's turn" step and Dad's notice are the same as for the first version.

### 5. Your first decision

Starts once her first deposit is in her savings.

- **Before her first deposit** (asked for right here, because Buy / Sell is locked until onboarding is done; it's a normal deposit request with the usual rules):
  - Your first decision starts with your first deposit.
  - Ask Dad to put some money in. It goes into your savings once he says yes.
  - How much would you like to put in? (an amount box) · You're asking Dad to put in {amount}. · **Ask Dad**
  - Nothing typed: Type how much first. Other problems are the amount box's own words (§8) or the database's (§2).
- **While Dad hasn't said yes yet:**
  - You asked to put in {amount}. Waiting for Dad.
  - When he says yes, your first decision is next. · **Check again**
- **If Dad said no** (above the amount box, so she asks again right there):
  - Dad said not this time.
  - Dad says: "{Dad's reason}"
  - You can ask again.
- **If it ran out of time:** Your request ran out of time. · You can ask again.
- **Her deposit is in, but Dad hasn't signed yet:** 🎉 Your first {amount} is in your savings! · Dad hasn't signed your agreement yet. Once he does, your first decision is next. · **Check again**
- **Choosing a GIC or a stock fund** goes straight to Buy / Sell to do it (the app is hers now). Keeping it in savings shows the "Nice thinking!" screen.
- **If she leaves her first decision once the app is open,** Home shows: 👋 Let's finish setting up your Big Bucks. · **Keep going**
- **Title:** 🎉 Your first {amount} is in your savings!
- **Body:** Now for your first big decision: what should your money do? There's no wrong answer.
- **The choices** (each opens Buy / Sell, ready to go). Only choices she can afford with her free savings are offered:
  - 🐷 **Keep it in savings.** Safe and ready any time, earning {savings_rate} a year. Waiting is a real choice too. (Always offered.)
  - 🔒 **Put some in a GIC.** Earn more ({gic_lowest} to {gic_highest} a year right now) by promising to leave it alone. (Only with at least {min_invest} free.)
  - 📈 **Try a stock fund.** It could grow the most over time, but it can also go down. (Only with at least {min_invest} free.)
  - With at least {min_invest} free: Lots of people split their money between options. You can change your mind later (except that a GIC is a promise).
  - With less than {min_invest} free, instead of the GIC and fund choices: Once you have {min_invest}, you can try a GIC or a fund.
- **When she's chosen** (or chosen to keep it in savings):
  - You made your first money decision. Nice thinking!
  - You're all set. Welcome to Big Bucks!
  - **Button:** Go to Home

### What's new

Shown once, the first time she opens the app after Dad switches a feature on for her. One screen with a title, two or three short lines, and **Show me** (opens the feature) or **Got it**. The same title arrives in the bell as a notice (type `whats_new`), so she can find it again.

- **Wish List**
  - Title: New: your Wish List ⭐
  - Add things you'd love to have, give each one stars, and see how close you are to affording it.
  - If you still want something after {goal_wait_days} days, you can make it a savings goal.
  - Mom and Dad can see your wish list.
- **Make it yours**
  - Title: New: make Big Bucks yours 🎨
  - Pick your own colour and a cute animal.
  - You can change them any time.
- **Badges**
  - Title: New: badges 🏅
  - You earn a badge for smart money choices, like keeping a GIC until it matures or staying calm when a fund drops.
  - Each badge unlocks something fun for your animal to wear.
- **Any later feature:** Title: New: {feature} · then its own two or three lines, drafted here before the feature is switched on.

### Added while building the screens (B4, new: not in Dad's reviewed draft)

- **In Dad's "View as" only, on her Home until she's set up:** 👋 Let's set up your Big Bucks with Mom or Dad. (before she signs) · 👋 Let's finish setting up your Big Bucks. (after). She never sees these: she's on her welcome screens.
- **The tour's cards:** a count above each title, for example "2 / 5".
- **After she signs, once Dad has signed too:** ✍️ Dad has signed it too.
- **The first decision, after choosing a GIC or a fund:** the same "You made your first money decision. Nice thinking!" and "You're all set. Welcome to Big Bucks!", with **Go to Buy / Sell** instead of Go to Home (she makes the move there).
- **History line before Dad signs:** Your Big Bucks agreement · signed {her date}, waiting for Dad to sign
- **Her "See all" page:** a **Your Big Bucks agreement** section. With nothing signed: You haven't signed your Big Bucks agreement yet.
- **What's new buttons:** **Show me** (only when the feature has a screen to open) · **Got it**

### Dad's answers (2026-10-05)

1. **Gifts and allowance:** yes, within the deposit cap, through a normal deposit request (rule 3).
2. **The signed copy is frozen**, and a changed number comes by notice. A new or reworded rule means a new version to sign; the old one stays in her history (see "When the house rules change").
3. **Dad signs on his own phone**, with the authenticator code, logged like every parent action.
4. **Fixed rules are read from the database** like the settings, so the wording can never disagree with a rule.
5. **The crash example** is now Dad's wording (rule 9).

## 12. Wish List and goals (stage 9)

**Status:** built in Stage 9 (plan approved by Dad 2026-10-16). Source: `src/kid/wishlist/wishText.ts`. Numbers and dates come from the database.

### The tab

- **Title:** Wish List ⭐
- **Always at the top:** 👀 Mom and Dad can see your wish list.
- **Under it:** Things you'd love to have. Put the one you want most at the top.
- **Empty:** Your wish list is empty. What would you love to save up for?
- **Button:** + Add a wish

### Adding or changing a wish

- **Title:** What would you love to save up for? (changing: Change this wish)
- **Fields:** What is it? · About how much? (you can skip this) · How much do you want it? (1 to 5 stars) · A link to it (you can skip this): "Copy the address from the shop's page and paste it here." · A photo (you can skip this): Add a photo / Change the photo / Remove the photo
- **While the photo is made small:** Getting your photo ready…
- **Buttons:** Add it (changing: Save) · Cancel
- **A goal's name:** Stop saving for this goal first if you want to change its name.
- **From the database:** Give your wish a name. · Keep the name to 60 letters or fewer. · A rough price needs to be at least $1.00. · A rough price can be at most $100,000.00. · Pick 1 to 5 stars. · A link needs to start with https:// or http:// · That link has a space in it. Copy it again from the shop's page. · That link has a hidden character in it. Copy it again from the shop's page. · That link is too long (more than 500 letters). · Your list is full (50 things). Remove one first. · That photo didn't work. Try another one or a screenshot. · That photo is too big. Try another one. · You've used all 30 photo spots. Remove a photo first.

### Each wish

- **Progress:** You're {percent}% of the way there. · No price: Add a rough price to see how close you are. · Enough: You have enough for this! Talk to Mom and Dad about it.
- **Projected date (a guess, never a promise):** If your money keeps growing like your savings does now, and you add nothing, you could have enough around {Month Year}. That's a guess, not a promise. Adding money gets you there sooner.
  - Past 5 years: Interest alone would take more than 5 years. Adding money, like birthday or allowance money, is the fastest way there.
  - Nothing saved yet: Once you have some money saved, you'll see roughly when you could have enough.
- **When her funds went down this week (Dad, 2026-10-16):** Your funds went down this week, so you're a bit further away. That's normal: funds go up and down.
- **A link:** {site name} · Open link ↗ · This opens outside Big Bucks.
- **Becoming her goal, always said up front** (Dad, 2026-10-16, after his phone test):
  - No price: 🎯 Add a price to make this a goal.
  - Priced, before day 7: 🎯 Can be your goal from {Fri Oct 23}.
  - Priced, from day 7: the "Still want this?" box (below) is open on the card. *Not now* folds it into a 🎯 Make it my goal button for this visit.
- **Buttons:** Stop saving for this (her goal) · Edit · See photo (with a photo; tapping the thumbnail works too) · I got this · Remove · ▲ / ▼ ("Move {name} up / down"). Tapping the card itself does nothing.

### "Still want this?" and goals

- **Title:** Still want this?
- **Under it:** A goal is something you really want, not just something you saw today. Is this still it?
- **Buttons:** Yes, make it my goal · Not now
- **Too soon (from the database):** Still want this? You can make it a goal from {Fri Oct 23}.
- **Switching:** You're saving for {goal}. Switch your goal to {wish}? · {goal} stays on your wish list. · Yes, switch · Keep my goal
- **Tag:** 🎯 Your goal

### Done

- **Remove:** Remove {name} from your list? · It moves to your Done list, so you can still see it. · Yes, remove it · Cancel
- **I got this:** You got {name}? Hooray! · It moves to your Done list. · Yes, I got it · Cancel
- **The list:** Done · Things you got, or took off your list. · 🎉 You got it! · {date} / Removed · {date}

### Home: her goal

- 🎯 Your goal · {name} · {price} · the progress bar · the progress, projected-date and "funds went down" lines above · See your Wish List

### Dad's Wish lists (parent only)

- **Title:** Wish lists
- **Intro:** What each girl would love to have. "Got it" is only for Mom and Dad: she never sees it, and she can still save for or remove the item.
- The Wish List is off for {name}. · {name}'s wish list is empty. · Test account · 🎯 Her goal
- Mark "Got it" · Note for the other parent (you can skip this) · Save "Got it" · Cancel · ✓ Got it · {date} · {note} · Clear "Got it"
- Done list ({n}) · She got it · She removed it · Open link ↗ · Opens outside Big Bucks.
- **Logged as:** Marked {kid}'s "{wish}" as Got it. · Cleared Got it on {kid}'s "{wish}".

## 13. Make it yours and badges (stage 10, draft for Dad's review)

**Status:** draft. Nothing here is switched on until Dad has reviewed it. Badges reward decisions, never activity: no streaks, no counts, nothing for opening the app or trading.

### Make it yours (the picker)

- **Opened by:** tapping her avatar on Home (label for screen readers: "Change your colour and animal"), and onboarding step 2.
- **Title:** Make it yours
- **Pick your colour:** the eight swatches, each with its name: Big Bucks purple · Grape · Magenta · Blueberry · Navy · Teal · Forest · Cocoa
- **Pick your animal:** the sixteen animals, each with its name: Fox · Panda · Koala · Bunny · Cat · Puppy · Owl · Penguin · Unicorn · Tiger · Frog · Hedgehog · Bear · Hamster · Lion · Moose
- **Something to wear** (only when badges are on for her): None · then each accessory she has earned. One she hasn't earned yet shows softly, with how to earn it:
  - Party hat · Buy your first GIC.
  - Graduation cap · Keep a GIC until it matures.
  - Sunglasses · Stay calm and keep a fund when it drops.
  - Top hat · Build a GIC ladder (3 GICs, $10 or more each).
  - Bow · Earn your first dollar of interest.
  - Crown · Reach your savings goal.
- **Under them:** You can change these any time.
- **Button:** Looks great!
- **Saved:** Saved! (in the page, a few seconds)

### Her badges

- **On Home, next to her avatar:** 🏅 Your badges
- **Title:** Your badges
- **Intro:** Badges are for smart money choices. Each one unlocks something fun for your animal to wear.
- **Earned:** {badge name} · Earned {date} · its one line (below) · Wear it (when personalisation is on and she isn't wearing it) / Wearing it ✓
- **Still to discover:** the rest, softly, each with its name and its one line. No count, no bar.
- **The six, with their lines:**
  - 🎉 **First GIC** · You locked money in a GIC to grow.
  - 🎓 **Kept it to the end** · You kept a GIC until it matured and got all its interest.
  - 😎 **Cool in a drop** · A fund fell more than 10%, and you stayed calm and kept it.
  - 🪜 **GIC ladder** **?** · You had 3 GICs that mature on different days.
  - 💰 **First dollar of interest** · Your money earned $1.00 of interest.
  - 👑 **Goal reached** · You saved enough for your goal.
- **Still to discover, the lines:**
  - First GIC · Buy a GIC and let your money grow.
  - Kept it to the end · Keep a GIC until it matures.
  - Cool in a drop · When a fund drops a lot, stay calm and keep it for 30 days.
  - GIC ladder · Have 3 GICs of $10 or more that mature on different days.
  - First dollar of interest · Let your money earn $1.00 of interest.
  - Goal reached · Save enough for your goal.
- **? GIC ladder (glossary):** the existing glossary entry (since stage 1, editable in Settings): Having several GICs that mature at different times (reworded 2026-10-20, only if Dad hadn't already reworded it), like the steps of a ladder. Some of your money is always close to being free.

### The notices (the bell, type `badge`)

The last line is added only when "Make it yours" is on for her.

- **First GIC**
  - 🎉 Badge: First GIC!
  - You locked money in a GIC to grow. That's planning ahead!
  - Your animal can wear a party hat now.
- **Kept it to the end**
  - 🎓 Badge: Kept it to the end!
  - You waited until your GIC matured, so you got all its interest. Patience pays!
  - Your animal can wear a graduation cap now.
- **Cool in a drop**
  - 😎 Badge: Cool in a drop!
  - The {fund} fund fell more than 10%, and you stayed calm and kept it. That's hard, and you did it. ({fund} is Dow Jones, Nasdaq-100 or TSX.)
  - Your animal can wear sunglasses now.
- **GIC ladder**
  - 🪜 Badge: GIC ladder!
  - You have 3 GICs that mature on different days, so some money frees up sooner. Smart thinking!
  - Your animal can wear a top hat now.
- **First dollar of interest**
  - 💰 Badge: Your first dollar of interest!
  - Your money has earned $1.00 just by sitting and growing.
  - Your animal can wear a bow now.
- **Goal reached**
  - 👑 Badge: Goal reached!
  - You have enough for {goal}. You kept your eye on the prize!
  - Your animal can wear a crown now.
- **Given late** (the day she earned it is more than a day before the day it's given; a badge for yesterday, from the nightly run, reads as normal):
  - earned before the Badges switch went on for her: the same title, then "You earned this on {date}. Badges just arrived!" instead of the first line;
  - earned since then (a check missed it, say): the same title, then "You earned this on {date}." before the first line.
  - {date} is like "Dec 10" (the database's own date words).

### Dad's side

- **Dashboard, each kid card (when badges are on for her):** her avatar beside her name · 🏅 {n} badges: then each badge's icon, name and date, for example "🎉 First GIC (Jul 19)". With none yet: No badges yet. Approvals' question cards show her avatar too.
- **"View as":** exactly her screens, read-only. The picker shows her choice, with "View as" can't change anything. in place of Looks great!, and her Badges screen has no Wear it buttons.
- **Alert (Dashboard only, never the health check):** Badges couldn't be checked for {name} on {date}. No money is affected; the next evening's run tries again. · Test accounts: in the quiet fold.
- **Logged as (`check_badges`):** Checked {kid}'s badges after approving a deposit: gave {badges} / nothing new. · Checked every kid's badges after changing a feature switch: gave {badges} to {kid}; {badges} to {kid} / nothing new.

## 14. The learning features (stage 11, draft for Dad's review)

**Status:** draft. Each feature is behind its own switch; nothing here is switched on until Dad has reviewed it. Every amount is the database's; these are only the words around them.

### What's new cards (the bell too)

- **What will it buy? 💡**: Prices slowly go up over time. That's called inflation. · Turn on "What will it buy?" on Home to see what your money will buy later. · **Show me** opens Home.
- **What if? 🤔**: See what would have happened if all your money had gone into just one place. · It's a look back, not a scorecard. · **Show me** opens What if?
- **Compare the markets 🌎**: See how the three funds did over the same time. · Different markets go up and down differently. · **Show me** opens Graphs → Funds, at Compare the markets.
- **Why did you sell? ✏️**: After you sell part of a fund, you can write down why. · Later, you can look back and see what you were thinking.
- **Your monthly statement 📄**: Each month, see where your money started, what came in and went out, what it earned, and where it ended. · **Show me** opens Statements.
- **A simpler view 👀**: Like big numbers and fewer graphs? Tap "Simpler view" at the bottom of Home. · You can switch back any time. · **Show me** opens Home.

### Basic and detailed views

- **At the bottom of Home:** 👀 Simpler view (in detailed) · 🔎 More detail (in basic). Under "Simpler view": Big numbers and fewer cards on Home. You can switch back any time.
- **Basic Home:** Total worth (very large) · Your money: 🐷 Savings · 🔒 GICs · 📈 Stock funds, each with its amount · Recent activity (3 lines) and See all.
- **Graphs:** the same in both views, all four tabs and every card (Dad, 2027-01-02). Statements keep their simple form in basic, and What if? leaves out "How was this calculated?".

### Will my money buy as much next year? (detailed only)

Made obvious in block 1, item 3 (Dad, 2026-11-14; `20261128020000_inflation_total.sql`). Every line it adds starts with 🛒 (💡 stays for Buy / Sell tips). Rates are written as everywhere else: 1.0%, never 1%.

- **The switch (in Total worth):** 🛒 Will my money buy as much next year? with a tag: **Show** when off, **Hide** when on (the tag is hidden from screen readers, which hear the pressed state instead). Until Nov 2026 it read "💡 What will it buy?".
- **While it's on, under the switch:** The 🛒 lines on your cards show what your money could buy later on. Tap again to hide them. (Dad, 2026-11-27: "could buy later on", since a GIC line gives its maturity date, not next year.)
- **Savings:** 🛒 In a year, at today's {savings rate} savings rate, your {savings} would grow to about {in a year}. Prices usually go up too, about {inflation} a year right now, so it would buy about what {buys like} buys today. **?** Inflation
  - {in a year} is worked out like the real interest, monthly with each month rounded up (since 2026-10-26), at the regular savings rate (never a special), so it agrees with the Interest rate **?** to the cent.
  - **The Inflation ?** (Dad, 2026-10-26): the glossary words, then: At {inflation} a year, something that costs $100 now costs {amount} next year. · Your {savings} in savings would need to grow to {need} to buy the same things. (Not shown with nothing saved.) · At {savings rate}, your savings grow to about {in a year}, about {gap} behind prices. (Dad, 2026-11-08; with a rate above inflation: about {gap} ahead of prices; equal: keeping up with prices; at 0%: your savings stay at {savings}, …). Example: At 1.0%, your savings grow to about $75.95, about 67¢ behind prices. {in a year} is the savings line's figure; {gap} is worked out by the database.
- **Each GIC:** 🛒 When it matures on {date} (with the **?** for "Matures"), it pays {at maturity}. With prices going up meanwhile, that buys about what {buys like} buys today.
- **Her funds, one card** (Dad, 2026-11-03; it replaced a line per fund that repeated the same sentence):
  - 🛒 Funds don't have a set rate. They go up and down. Over the past year:
  - one line per fund she owns: {fund}: up {x.x}% / down {x.x}% / no change / not a full year of prices yet
  - then one closing line that says only what's true, comparing each fund with prices at the same one-decimal figures she sees:
    - all ahead: All 3 grew more than prices did (about {inflation}%). (Both … for two; It … for one.)
    - otherwise, in this order, only the parts that apply: The {funds} grew more than prices did (about {inflation}%). · The {funds} grew about as much as prices did (about {inflation}%). · The {funds} grew less than prices did (about {inflation}%), so it buys / they buy a little less than a year ago. · The {funds} went down, so it buys / they buy less than a year ago.
  - Example (Nov 3, 2026): Dow Jones fund (DIA): up 8.7% · Nasdaq-100 fund (QQQ): up 8.9% · TSX fund (XIC): up 17.4% · All 3 grew more than prices did (about 2.0%).
- **Under her total** (Dad, 2026-11-14, her own figures; the whole thought, never half of one): 🛒 Prices go up about {inflation} a year, so if it didn't grow at all, next year your {total} would buy about what {real} buys today. Growing your money is how you keep up. That's why GICs and funds matter.
  - {total} is her Total worth; {real} = {total} ÷ (1 + inflation), rounded to the nearest cent, worked out by the database. Example: $95.18 at 2.0% → $93.31.
  - With nothing at all yet ($0.00), the general note instead: Prices usually go up a little each year (about {inflation} right now), so the same money buys a bit less later. That's normal. It's one reason people use GICs and funds too.
- **? Inflation:** the existing glossary entry (since stage 1): Prices slowly going up over time. If things cost 2% more next year, your money needs to grow at least 2% just to buy the same stuff.

### What if? (its own tab at the bottom since Dad, 2026-12-18; it was on Graphs)

- **Tab:** 🤔 **What if?**, after Graphs, only while its switch is on. **Title:** What if? 🤔 · **Words to know:** Savings account · GIC · Stock fund

- **Intro:** Here's what would have happened if all the money you put in had gone into just one place.
- **Rows:** What you have · All in savings · All in 1-year GICs · All in the Nasdaq-100 fund (QQQ), each with its amount.
- **Under the GICs row, while any is still growing:** GIC interest is paid when each GIC matures. {n} is / are still growing.
- **Then:** Different choices do better at different times. Nobody can know ahead of time.
- **Nothing in yet:** Once you've put money in, you'll see what would have happened with it here.
- **How was this calculated? (detailed only):**
  - Each case uses your real deposits and withdrawals, on the days they happened.
  - Savings: the savings rate on each day, with interest paid on the 1st, like your real savings.
  - 1-year GICs: each deposit buys a 1-year GIC that day, at that day's rate. When one matures, all of it goes into a new one. (The $10 smallest GIC is left out.)
  - The Nasdaq-100 fund (QQQ): each deposit buys at the next market close. Dividends are paid like your real ones.
  - A withdrawal comes out the way it really would: from savings, by selling units, or by breaking a GIC early (which pays no interest).
  - Interest counts when it would really be paid, just like your real money.
- **Never:** "you lost", "you could have", "wrong", "mistake" (a test checks).

### Compare the markets (at the bottom of Graphs → Funds)

- **Intro:** Same time, different markets. Each fund follows a different group of companies.
- **Ranges:** 1M · 3M · 1Y · 2Y · Since you started
- **Legend:** {fund}: +{x}% / −{x}% (each line starts at 0%).

### Why did you sell? (after a fund sale, on Buy / Sell's Done screen)

- **Title:** Why did you sell? ✏️
- **Under it:** Mom and Dad can see this. You can skip this.
- **Reasons to tap** (block 2, S4; Dad 2026-11-03), under "Tap the one that fits best:", one at most: It went up a lot, and I wanted to keep the gain · I was worried it would go down · I want the money for something · I want to try a different fund or a GIC · Something else…
- **Box:** "In your own words (if you like)", her words, at most 300 letters, with "{n} letters left". A reason, her words, or both.
- **Buttons:** Save · Skip
- **Saved:** Saved. You can find it in your history.
- **From the database:** Tap a reason or type why, or tap Skip. · Tap one of the reasons, or type why. · Keep it to 300 letters or fewer. · You already said why you sold. (The app live before Jan 2 still gets "Type why, or tap Skip." for an empty box.)
- **In her history, on that sale's line** (and Dad's View as): You sold because: {reason} ("Something else" without the dots), then Why I sold: {her words}.

### Selling, the learning lines (block 2, S4; Dad 2026-11-03)

All read-only, worked out by the database; settle_trades and the "sale is done" notice are unchanged.

- **Under the amount, on a fund sale by amount** (`kid_sale_units`, the same round-down rule as a sale settles; shown to two decimals, rounded down): That's about {units} units at the latest price. · A tiny sale: That's less than 0.01 units at the latest price. Not shown for "Sell all of it" or when the amount sells everything.
- **On her history line after a sale settles** (`kid_sale_results`, from her two ledger lines): You sold for {money in}. Those units cost you {their cost}, so you lost {difference}. · …so you made {difference}. · …so you broke even. Differences under a dollar in ¢ ("11¢"), whole dollars without cents. Example, request #32: "You sold for $10.00. Those units cost you $10.11, so you lost 11¢."
- **When the price fell and a dollar sale sold everything** (from settle_trades' ledger note), above that line: The price fell before the close, so your {amount asked} needed more units than you had. You sold all of them, and {money in} went into your savings.
- **A sale whose close was later fixed** shows neither line (its Graphs label explains the fix).

### Statements

- **On Home:** 📄 Your statements
- **Title:** Your statements 📄
- **Intro:** Each month: where your money started, what came in and went out, what it earned, and where it ended.
- **Months:** a button per month ("October 2026").
- **Not ready yet:** Your {October} statement will be ready on {Nov 1}.
- **Detailed lines:** Starting balance (first month: "Starting balance (Oct 10, when your account opened)") · Money in · Money out · Interest · Dividends · Fund gains or losses · Fixes from Dad (only when there are any) · Ending balance
- **Basic lines:** Starting balance · Money in · Money out · Earned · Ending balance
- **Under every ready statement:** Your {October} interest is paid on {Nov} 1, so it shows on your {November} statement. (Savings interest is dated the 1st of the next month; Dad, 2026-10-17.)
- **One that doesn't add up (never shown with numbers):** This statement is being checked. It'll be here soon.
- **Button:** 🖨️ Print or save as PDF
- **None yet:** Your first statement comes at the end of your first month.

## 14. The price fix (Nov 2026): Dad's screens and alerts

### Fix a close (Dad's screen; from the Dashboard)

- **Title:** Fix a close
- **Intro:** Use this when a stored close doesn't match the official one (for example Yahoo Finance's daily history for the fund). Anything that used the wrong close is fixed in her favour, never against her: a buy gets its missing units, a sale its missing money with the interest it would have earned. Each girl gets a notice.
- **Which close:** Fund (Dow Jones (DIA) · Nasdaq-100 (QQQ) · TSX (XIC)) · Day of the close · "Choose the fund and day to see the stored close." · Stored close for {date}: {close} (fetched {moment}) (", not final yet" when it isn't)
- **The right close** (its section): **The official close** "Type it exactly as published, for example 647.05." (A typing slip, or more than 2 decimals: "That doesn't look like a price. Type numbers only, with at most 2 after the dot, for example 647.05.") Prices on this screen show to the cent ($518.92). · **Type the close again** "The same close, typed a second time, so a slip can't change it." (R2, Dec 11: Yes waits for it. Jan 2, 2027: while the two differ it says "The two closes don't match. Check both, and type them again." and Yes stays off. 700 and 700.00 match.) · **Where it comes from:** "For example "Yahoo Finance daily history, checked Nov 21". It goes in the log."
- **What changes:** {fund}, {date}: {stored} → {official}, then one line per trade or dividend that used it: {name}'s buy: Adds {units} units, worth about 2¢. · {name}'s sale: Puts back {units} units, worth less than 1¢. · {name}'s sale: Adds 6¢ (5¢ missing, plus 1¢ of interest). · {name}'s dividend: Adds 2¢ (1¢ missing, plus 1¢ of interest). · {name}'s buy: No change: this one was in her favour. With none: "No trade or dividend used this close, so only the stored close changes." The same close again: "That's the close already stored."
- **Button:** Yes, fix the close (Fixing…) · **Done:** Done. The {fund} close for {date} is now {close}, and everything that used it is fixed. It's in your log.
- **Dad's log:** Fixed the {fund} close for {date}: {old} → {new}. 1 trade corrected; 1 dividend corrected; 1 left as it was: no change (in her favour).
- **Refusals:** That's the close already stored, and it's already final. · Say where the right close comes from, so the fix explains itself. · The {fund} close for {date} is confirmed at 9:00 pm Alberta time, so wait until then to fix it.
  - **R2, Half A (Dec 11):** Type the close again, so a slip can't change it. · The two closes don't match, so nothing was saved. Type it again carefully. · Anything unexpected: This fix couldn't be saved. Nothing changed. Ask Buck. (The {fund} fund, {date}.)
  - **Fable review 3, F6 (Dec 12):** from inside a fix, only the refusals written for Dad keep their words (today one: The {fund} fund split after {date}, so this fix needs working out by hand. Ask Buck.). Anything else, even a refusal written for Buck, comes back as "This fix couldn't be saved. Nothing changed. Ask Buck. (The {fund} fund, {date}.)", with the database's words kept for Buck.
- **A second (or later) fix of a close (R2 Half B, Dec 11):** under "What changes": This is the second fix of this close: it adds only what earlier fixes didn't. (third, fourth…) · a line that adds nothing because of an earlier fix: {name}'s buy: No change: an earlier fix already gave her more. · when every line is like that: An earlier fix already gave her more than this one would. A fix can only add, so nothing changes. If the earlier fix was a mistake, ask Buck. (Yes still stores the corrected close.) · **Dad's log:** Fixed the {fund} close for {date}: {old} → {new}. (Fix 2 of this close.) 1 trade corrected. · or: … 1 left as it was: no change to her units (an earlier fix already gave her more). · Her notice is the usual one; its "not" is the close the earlier fix stored.


### Record a market closure (Dad's screen; from the Dashboard, Stage 12 block 1 item 6)

- **Link** (under the alerts, below "A stored close looks wrong? Fix a close"): A market was closed or closed early? Record a market closure
- **Title:** Record a market closure
- **Intro:** Use this only when a market didn't open, or closed early, on a day Big Bucks expected it to trade (a day of mourning, an outage). Trades waiting for that day's close move to the next close, and each girl with one is told. Holidays the exchange lists in advance are already in Big Bucks.
- **Which day:** Market (New York · Toronto) "New York trades the Dow Jones and Nasdaq-100 funds; Toronto trades the TSX fund." · Day · What happened: Closed all day / Closed early · It closed at (Toronto time) "Toronto time, between 9:30 am and 4:00 pm. For example 1:00 pm." · Why "For example "National day of mourning" or "Systems outage". It goes in your log."
- **What will happen** (the real action, run by the database and rolled back): before everything is chosen, "Choose the market, the day and what happened, and say why, to see what will happen." Then "These trades move to the next close:", one line per trade ({name}: {fund} buy of {amount} · {fund} sale of everything), each with "{name} will see:" and her notice word for word (§1, Fund trades). With none: "No trade is waiting for that day's close, so no girl gets a notice." (an early close: "No trade was asked for after the early close, so no girl gets a notice."). An early close also lists "These still happen at the {time} close, as usual:". Then "This will be recorded: {log line}".
- **Button:** Yes, record it (Recording…) · **Done:** Done. {log line} It's in your log.
- **Dad's log:** Recorded that the {New York / Toronto} Stock Exchange was closed on {date}: {why}. · Recorded that the … closed early on {date} at {time} Toronto time: {why}.
- **Refusals** (the database's, as written): The {exchange} already doesn't trade on {date}. · There's already a close for {exchange} on {date}, so the market was open that day. · Dividends were already paid on {date}, so it can't be marked closed. · The {exchange} already has an early close on {date}. · A trade already settled at that day's usual close, so its close time can't change. · An early close is between 9:30 am and 4:00 pm, Toronto time. · That's more than a year away. · Say why the market was closed (for example "National day of mourning"). · Say why the market closed early (for example "Systems outage"). · Choose the market: New York or Toronto. · Choose the day. · Choose the time it closed (Toronto time).
### Alerts (Dashboard)

- **A close still missing** (now from 10:00 pm, after the 9:00 and 9:30 pm tries): There's still no {fund} close for {date}. Its trades and dividends wait until it arrives; savings and GICs carry on. See RUNBOOK, "A close is missing".
- **The provider disagrees with a stored close** (`price_mismatch`, only while Settings' price check is on): The {fund} close stored for {date} is {stored}, but the provider now says {now}. Check it against the official close; if it's wrong, fix it with "Fix a close". With a **Fix a close** button beside it (also beside a "moved more than 25%" alert), and under every alert list: "A stored close looks wrong? Fix a close".
- **The nightly function, refusing an early close:** The {fund} close for {date} is confirmed at 9:00 pm Alberta time, so that price isn't final yet. (Reported in the run's result, never shown to the girls.)
- **A stuck trade's alert, Acknowledge while it still waits** (Fable review 3, F1, Dec 12): This trade is still waiting. Cancel the trade or let it settle first. (The alert and its Cancel button stay. The alert's reason is the latest night's, F4.)
- **Recent alerts** (block 2, S3; Dad 2026-10-29), under the open alerts, from `parent_recent_alerts` (every alert raised in the last 24 hours, open or resolved, and every time the safety net fired):
  - No alerts in the last 24 hours. · 1 alert in the last 24 hours, resolved. · {n} alerts in the last 24 hours, all resolved. · {n} alerts in the last 24 hours, {k} still open.
  - Only when the safety net fired: "Something went wrong on this screen" showed once / {n} times in the last 24 hours.
  - **See them** (purple and underlined; says **Hide** while open, Dad 2026-12-05): each alert ({her name} or Big Bucks, **Test** for a test account) · its message · Raised {when} · resolved {when} (or · still open). Then, under the heading **Screens that showed an error**, each safety-net time: {her name} (or Your screen) · {the screen's name as its menu or heading says it: Home, Graphs, Buy / Sell, Wish List, GIC choice, Make it yours, Dashboard, Approvals, Wish lists, Settings, Fix a close, Record a market closure, Fix a mistake, "… (viewing her app)" for Dad's view of hers; anything else as its path} · {when}.
- **The safety net's record** (block 2, S3; Dad 2026-10-19): when "Something went wrong on this screen" shows, the app records the screen's path (ids taken out by the database) and who, never the error. At most 20 an hour per sign-in. Parent only; the pre-launch reset clears it.


# Launch day script: Sat Jan 9, 2027 (DRAFT)

Drafted 2026-12-26 for Dad's review. It covers launch steps 2 to 7 of `stage-12-plan.md`, section 7: from the reset to each girl's first deposit. The girls are **Girl 1** and **Girl 2** here; no names go in the repo.

**The golden rule:** one girl at a time, all the way through. If something's off, stop there. Nothing here is urgent, and "Big Bucks needs a little fix, let's have a snack" is a fine thing to say.

## Before this script starts

From `stage-12-plan.md`, section 7, steps 1 to 5, all done after 11:45 am. **Close Big Bucks on every phone and tablet first, and leave it closed until the launch is marked.** Even the test kid signing in counts as activity, and you'd have to start again from the backup.

- [ ] **Backup by hand:** the `big-bucks-backups` repo → **Actions** → **Backup** → **Run workflow**. Green. Do it by hand even if one ran overnight.
- [ ] **The reset, within 2 hours.** Supabase → **SQL Editor** → **New query** → paste → **Run**:

  ```sql
  select public.prelaunch_reset('clear the test history');
  ```

  It says "Test history cleared: … rows from 22 tables. Every account, rate, setting and price is kept, and every balance is now $0.00."
- [ ] **Mark the launch, straight after the reset.** Same place, **New query**, this one line → **Run**:

  ```sql
  select public.mark_launched();
  ```

  It says "Big Bucks has launched: 2027-01-09 …, Alberta time. The pre-launch reset can never run again."

  | If it says | Do this |
  |---|---|
  | "Run the pre-launch reset first…" | The reset didn't run, or it was over 2 hours ago. Take a backup, run the reset, then this line. |
  | "Something happened since the reset (…)" | Someone opened the app, or you did something in the parent app. Close them all. Take a new backup, run the reset, then this line. |
  | "There is already a real (not test) account…" | A girl's account was made too early. Stop and ask Buck. |
  | "The parent log needs exactly one parent login…" | Stop and ask Buck. |
  | "Big Bucks has already launched…" | It worked the first time. Carry on. |
  | Anything else | Stop and ask Buck. Nothing was changed. |

- [ ] **Prove it:** run the reset line once more. It must refuse: "Big Bucks has launched (launched_at is set), so the pre-launch reset can never run again."
- [ ] Buck checks, read-only: one `launched_at`, one line in the parent log, an empty ledger. **No girl's account is made until this passes.**
- [ ] Both girls' accounts made with the setup script.
- [ ] Dad has ready: the cash for each first deposit, his phone signed in to the parent app, his authenticator, both usernames and PINs on paper.
- [ ] Mom is there for the agreement.
- [ ] Both phones charged, on Wi-Fi, with Chrome up to date.

**Aim to be finished by 4:00 pm.** Allow about 30 minutes for each girl.

---

## Part 1. Switch the features to Everyone (Dad, about 10 minutes)

There are **9 switches**. Each one counts once for each girl, which makes 18.

**Do this before either girl signs in.** If a switch goes on after she finishes setting up, she gets a "What's new" card for it, some with old wording.

1. Parent app → **Settings** → **Feature switches**.
2. For each of the nine: **Change the … switch** → **Who has it**: **Everyone** → the date is **today, Jan 9** → **Yes, switch to everyone**.

   - [ ] Wish List
   - [ ] Theme colours and avatars
   - [ ] Badges
   - [ ] inflation
   - [ ] **whatif** (its tab is missing from her bottom bar if this one is forgotten)
   - [ ] markets
   - [ ] reflection
   - [ ] statements
   - [ ] viewmodes

   The last six show by these short names.

3. **The check.** Supabase → **SQL Editor** → **New query** → paste → **Run**:

```sql
select count(*) as rows,
       count(*) filter (where public.feature_enabled(f.name, a.id)) as switched_on,
       count(*) filter (where f.name = 'whatif' and public.feature_enabled(f.name, a.id)) as what_if_on
  from public.accounts a cross join public.feature_list() f
 where not a.is_test;
```

**Expect exactly: 18, 18, 2.**

| If you see | It means | Do this |
|---|---|---|
| 18, less than 18, … | A switch is missing, or its date is tomorrow | Run the longer check below, and fix the rows that say `false` |
| 18, 18, less than 2 | Can't happen on its own | Run it again; if it's the same, stop and ask Buck |
| 9, … | Only one girl's account exists | Go back to the setup script |
| 27, … | A third account isn't marked as a test account | Stop and ask Buck |

```sql
select a.name, f.name as feature, public.feature_enabled(f.name, a.id)
  from public.accounts a cross join public.feature_list() f
 where not a.is_test order by 1, f.sort_order;
```

**Don't go on until it says 18, 18, 2.**

---

## Part 2. Each girl, one at a time

Do parts 2A to 2F with Girl 1, then again with Girl 2.

### 2A. Install on her phone (Dad, 3 minutes)

1. Her phone → **Chrome** → `https://jarrettwd.github.io/Big-Bucks/`
2. Menu (**⋮**) → **Add to Home screen** → **Install**.
3. Close Chrome. Open **Big Bucks** from its icon.

**It should show:** the purple app, full screen with no address bar: "Big Bucks", "Watch your bucks grow." and **Your username**.

| If something's off | Do this |
|---|---|
| Only "Create shortcut", no **Install** | Wait a minute on the page, then open the menu again. Still no? A shortcut works for today. |
| Family Link asks for approval | Approve it on your phone |
| It opens with an address bar | It's a shortcut, not the app. Fine for today; reinstall later. |
| It greets someone by name, or opens an account | The Dec 6 check left something behind. Tap to change the username, or clear the site's data in Chrome (**Settings** → **Site settings** → **All sites**) |

### 2B. First sign-in (her, with Dad beside her)

1. She types her **username** → **Next**.
2. She types her **6-digit PIN**. It signs in on the sixth digit; there's no button.

**It should show:** "Welcome to Big Bucks, {her name}!", "What we'll do together" with the list of steps, and **Let's get started**.

| If something's off | Do this |
|---|---|
| "That PIN didn't match." | Try again slowly. She has 5 tries. |
| "…this login is taking a break" | Dad: **Settings** → **Logins** → **Unlock** → **Yes, unlock**. Her PIN stays the same. |
| The PIN on paper doesn't work | Dad: **Settings** → **Logins** → **Reset … PIN**. Give her the code; she chooses her own PIN. |
| "Big Bucks couldn't reach the bank." | Check the Wi-Fi |
| **The wrong name is on the welcome** | **Stop.** She's in her sister's account. Sign out before she taps anything. |

### 2C. The tour, her look and her first wish (her, 5 to 10 minutes)

Let her drive. Tapping **?** explains any word.

1. **A quick look around:** cards for Home, the three ways to grow money, Graphs, Buy / Sell, the Wish List and the bell. **Next** each time.
2. **Make it yours:** her colour and her animal.
3. **Your first wish:** something she'd love to have. She can skip it.

| If something's off | Do this |
|---|---|
| No "Make it yours" or "Your first wish" step | Its switch is off for her. Stop, and run the longer check in Part 1. |
| She closes the app part-way | Fine. She opens it again and carries on from where she was. |
| She taps a bottom tab | It says to finish setting up first. That's right: the rest opens later. |

### 2D. Read the agreement with Mom (15 minutes, no rush)

**It should show:** "Your Big Bucks agreement", then "These are the house rules. Read them with Mom or Dad, and ask about anything that doesn't make sense…", the rules with their pictures, and Dad's promises. No rule has a "New" or "Changed" mark.

Mom and she read it together. Good ones to stop and talk about:

- 🔒 **A GIC is a promise.** It says "matures". If you break it early, you lose the interest, not your money.
- 📉 **Stock funds go up and down, and losses are real.** "$100 into $80."
- 😴 **Sleep on it.** Taking money out waits 24 hours.
- ⚖️ **Fair for both of you.** Same rates, same rules.

**Check:** the deposit cap in 🐷 is the one you chose ($1,000.00 unless you changed it).

| If something's off | Do this |
|---|---|
| She doesn't agree with a rule, or has a question nobody can answer | Don't sign. Stop there; signing can wait for another day. |
| It says "finishes" instead of "matures" | It's the old version. Stop and ask Buck. |
| A rule shows a word in { } | A number didn't load. Stop and ask Buck. |

### 2E. She signs, then you countersign

1. **She** taps **Sign my agreement**, under "I've read these rules with Mom or Dad, and I agree."

   **It should show:** "You signed it! Now it's Dad's turn." and "Dad signs on his own phone. You'll get a notice when he does."

2. **You:** parent app → **Dashboard** → "{her name} signed her agreement — she's waiting for you" → **Sign it now** → **Read and sign**. Read it through, then **Yes, sign {her name}'s agreement**.

   **It should show:** "Done. Signed {her name}'s Big Bucks agreement (version 2). Recorded: …"

3. **She** gets the notice "Your agreement is signed!".

| If something's off | Do this |
|---|---|
| It isn't on your Dashboard | Pull down or reopen the app. Check it isn't under **Test accounts**; if it is, stop: her account was made as a test account. |
| It says version 1 | Stop. Don't sign. Ask Buck. |
| You're asked for a code | Your authenticator app. Normal. |

### 2F. Her first deposit

1. **She** sees "Your first decision starts with your first deposit." She types the amount → "You're asking Dad to put in …" → **Ask Dad**.

   **It should show:** "You asked to put in …. Waiting for Dad."

2. **She hands you the cash. Count it together.**
3. **You:** parent app → **Approvals** → her deposit → check the **name** and the **amount** → **Approve**. It says "Only approve once you have {her name}'s … in cash. It goes into her savings right away: $0.00 → …". Then press **Yes, approve …**.
4. **She** taps **Check again** if it hasn't changed.

   **It should show:** "🎉 Your first … is in your savings!", then "Now for your first big decision: what should your money do? There's no wrong answer."

5. **Her first decision:** keep it in savings, put some in a GIC, or try a stock fund. The GIC and the funds show only if she has enough for the smallest amount. **Let her choose. Don't steer.** Waiting is a real choice too.

   - **Savings:** "You made your first money decision. Nice thinking!" and "You're all set. Welcome to Big Bucks!"
   - **A GIC or a fund:** it opens Buy / Sell, ready to go. A fund buy waits for the next market close, which is **Mon Jan 11**. Tell her that's normal.

6. **Check her Home:** the total worth equals the cash you counted, and the bottom bar has five tabs: Home, Graphs, What if?, Buy / Sell and Wish List.

| If something's off | Do this |
|---|---|
| "That's over your deposit limit." | Ask for a smaller amount, or change the cap in Settings (both girls get a notice) |
| "The smallest deposit is $5.00." | At least $5.00 |
| She typed the wrong amount | **Decline** it with a kind reason ("Typo! Try again."). She asks again right there. |
| **You approved the wrong amount** | Don't try to undo it yourself. The ledger can't be edited: it's fixed with a correcting entry and a note. **Dashboard** → **View as {her name}** → tap the deposit in her history → **Fix a mistake**, with Buck. |
| Her Home doesn't match the cash | **Stop. Nobody does anything else.** Buck checks it read-only. |
| No What if? tab | Its switch. Run the check in Part 1. |

**Then Girl 2, from 2A.**

---

## Part 3. When both are done (Buck, read-only, before 4:00 pm)

- [ ] Each girl's savings, plus anything she moved, equals the cash she handed over.
- [ ] Reconcile is clean for both, with no open alerts.
- [ ] Two agreements, version 2, each signed by her and by Dad.
- [ ] The parent log has the launch, the nine switches, two countersignatures and two approvals.
- [ ] Backup by hand, green, with both accounts in it. Health check green.
- [ ] After 9:30 pm: the first nightly run is clean.

## If you have to stop part-way

- **Before a girl's first deposit is approved:** nothing is owed to anyone. She can carry on another day from where she stopped.
- **After it's approved:** the money is real and recorded. Keep the cash. Don't reset or delete anything: `prelaunch_reset` can never run again.
- **One girl done, the other not:** that's fine for money, but not for sisters. Finish the second the same day if you can.

## Open questions for Dad and Moose

1. **The deposit cap:** stay at $1,000.00, or change it before they sign? The agreement shows the number of that day.
2. **Who goes first?** Decide with Mom before the day.
3. **How much is each first deposit?** It has to reach the GIC and fund minimum for those choices to show.
4. **Six switches show short code names** (inflation, whatif, …) in Settings. It works; plain names would be a small screen change.

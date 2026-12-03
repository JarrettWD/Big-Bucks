-- Block 2, M1 (d): the targeted reconcile fix (Dad, 2026-12-02; block-2-plan M1, "Reconcile proposal").
-- One day's reconcile grew with the square of history (13.5 s at 1 year, 44.6 s at 2 on the local
-- outage history), because two checks worked out the Alberta day boundary once per (day x ledger line)
-- pair. This keeps the full check, every day, every posting, and changes only the CHECK path:
--
-- 1. reconcile_account_core_previous: the committed check (20261114000000_fix_dividends.sql), kept
--    exactly as it is under its own name (owner only), so going back is a rename
--    (supabase/rollback/reconcile_previous.sql) and the equivalence tests can run both side by side.
-- 2. dividend_unit_days_check: reconcile's own copy of the 8-argument dividend_unit_days, word for
--    word except that the day's boundary is worked out once per day, before the sum. The function that
--    POSTS dividends (dividend_unit_days) is not touched.
-- 3. reconcile_account_core: the committed check word for word, except
--    a. section 6 (every day's interest accrual): each line's Alberta date is worked out once, the
--       lines are totalled per day, and running totals give each day's savings and waiting-GIC
--       balance ("effective_at < edmonton_start(day + 1)" is "its Alberta date <= day"; a waiting GIC
--       line counts from the later of its date and the GIC's maturity date). The comparison against
--       each stored row (balance, waiting money, rate, days in the year, the exact amount) is unchanged;
--    b. the dividend check calls dividend_unit_days_check instead of dividend_unit_days.
--
-- Tests: reconcile_linear_test.sql (structure, the posting calculation's fingerprint, the copy equal
-- to it on every edge case), `npm run reconcile:equivalence` (old and new side by side on seeded
-- histories, with a planted mistake of every kind), `npm run outage` (one day under 4 s at 2 years),
-- the time machine. No money is posted, moved or rounded differently.

alter function public.reconcile_account_core(uuid, date, date, date) rename to reconcile_account_core_previous;
comment on function public.reconcile_account_core_previous(uuid, date, date, date) is
  'The committed reconcile check (20261114000000_fix_dividends.sql), kept unchanged for side-by-side tests and rollback (block 2, M1 (d)). Owner only.';
revoke all on function public.reconcile_account_core_previous(uuid, date, date, date) from public, anon, authenticated, service_role;

create function public.dividend_unit_days_check(p_account uuid, p_fund text, p_qstart date, p_qend date, p_last date,
                                                p_as_of timestamptz, p_extra_units numeric, p_extra_from date,
                                                out unit_days_x_den numeric, out den bigint, out days_held integer)
language plpgsql stable
set search_path = ''
as $$
declare
  v_splits public.fund_splits[];
  v_s public.fund_splits;
  v_day date;
  v_mult bigint;
  v_units numeric;
  v_end timestamptz;
begin
  select coalesce(array_agg(s order by s.split_date), '{}') into v_splits from public.fund_splits s
   where s.fund_id = p_fund and s.split_date > p_qstart and s.split_date <= p_last;
  den := 1;
  foreach v_s in array v_splits loop
    den := den * v_s.ratio_from;
  end loop;
  unit_days_x_den := 0;
  days_held := 0;
  for v_day in select d::date from generate_series(p_qstart, p_qend, interval '1 day') d loop
    -- Splits after this day: their "to" side; splits on or before it: their "from" side.
    v_mult := 1;
    foreach v_s in array v_splits loop
      v_mult := v_mult * case when v_s.split_date > v_day then v_s.ratio_to else v_s.ratio_from end;
    end loop;
    -- Block 2, M1 (d): the day's boundary once per day, not once per ledger line.
    v_end := public.edmonton_start(v_day + 1);
    select coalesce(sum(t.units), 0) into v_units from public.transactions t
     where t.account_id = p_account and t.fund_id = p_fund and t.vehicle = 'stock'
       and case when t.type = 'correction' and t.posting_key like 'fix:close:%' and t.posted_at <= p_as_of
                then coalesce((select c.effective_at from public.transactions c where c.id = t.corrects_id), t.effective_at)
                else t.effective_at end < v_end;
    if p_extra_from is not null and v_day >= p_extra_from then
      v_units := v_units + coalesce(p_extra_units, 0);
    end if;
    unit_days_x_den := unit_days_x_den + v_mult * v_units;
    if v_units > 0 then
      days_held := days_held + 1;
    end if;
  end loop;
end;
$$;

comment on function public.dividend_unit_days_check(uuid, text, date, date, date, timestamptz, numeric, date) is
  'Reconcile''s own copy of dividend_unit_days (block 2, M1 (d)): the same answer, with the day''s boundary worked out once per day. Never used to post.';
revoke all on function public.dividend_unit_days_check(uuid, text, date, date, date, timestamptz, numeric, date)
  from public, anon, authenticated, service_role;

create function public.reconcile_account_core(p_account uuid, p_date date, p_jobs_done date, p_interest_done date)
returns jsonb
language plpgsql stable
set search_path = ''
as $$
declare
  v_end timestamptz := public.edmonton_start(p_date + 1);
  v_is_today boolean := p_date = public.app_today();
  v_opened date;
  v_problems jsonb := '[]'::jsonb;
  v_savings bigint;
  v_gic bigint;
  v_fund_value bigint := 0;
  v_fund_cost bigint := 0;
  v_cat bigint;
  v_realised bigint := 0;
  v_r record;
  v_g record;
  v_req public.requests;
  v_gh public.gic_holdings;
  v_close numeric;
  v_close_at timestamptz;
  v_expected numeric;
  v_units numeric;
  v_n bigint;
  v_day date;
  v_last date;
  v_qstart date;
  v_yield numeric;
  v_month_from date;
  v_split public.fund_splits;
  v_market public.market;
  v_db record;
  v_view record;
  v_held bigint;
  v_ud record;
  v_days integer;
  v_src public.transactions;
  v_from date;
  v_stock_at timestamptz;
  v_savings_at timestamptz;
begin
  select public.edmonton_local(a.created_at)::date into v_opened from public.accounts a where a.id = p_account;

  -- 1. Nothing negative at the end of the day ---------------------------------
  select coalesce(sum(t.amount_cents), 0) into v_savings from public.transactions t
   where t.account_id = p_account and t.vehicle = 'savings' and t.effective_at < v_end;
  select coalesce(sum(t.amount_cents), 0) into v_gic from public.transactions t
   where t.account_id = p_account and t.vehicle = 'gic' and t.effective_at < v_end;
  if v_savings < 0 then
    v_problems := v_problems || public.recon_problem('negative', 'Savings is below zero.',
      jsonb_build_object('savings_cents', v_savings));
  end if;
  for v_r in
    select t.gic_id, sum(t.amount_cents) as bal from public.transactions t
     where t.account_id = p_account and t.vehicle = 'gic' and t.effective_at < v_end
     group by t.gic_id having sum(t.amount_cents) < 0
  loop
    v_problems := v_problems || public.recon_problem('negative', 'A GIC is below zero.',
      jsonb_build_object('gic_id', v_r.gic_id, 'balance_cents', v_r.bal));
  end loop;

  -- Fund units, cost and value (to the nearest cent, as the screens show it).
  for v_r in
    select t.fund_id, sum(t.units) as units, sum(t.amount_cents)::bigint as cost
      from public.transactions t
     where t.account_id = p_account and t.vehicle = 'stock' and t.effective_at < v_end
     group by t.fund_id
  loop
    if v_r.units < 0 then
      v_problems := v_problems || public.recon_problem('negative', 'A fund has fewer than zero units.',
        jsonb_build_object('fund', v_r.fund_id, 'units', v_r.units));
    end if;
    if v_r.units = 0 and v_r.cost <> 0 then
      v_problems := v_problems || public.recon_problem('fund_cost', 'A fund with no units still has a cost.',
        jsonb_build_object('fund', v_r.fund_id, 'cost_cents', v_r.cost));
    end if;
    select fp.close into v_close from public.fund_prices fp
     where fp.fund_id = v_r.fund_id and fp.price_date <= p_date order by fp.price_date desc limit 1;
    v_fund_value := v_fund_value + coalesce(round(v_r.units * v_close * 100), 0)::bigint;
    v_fund_cost := v_fund_cost + v_r.cost;
  end loop;

  -- 2. Every ledger line explained by its rule, with the right amount ------------
  -- Lines that a correction reverses are settled by that correction, so skip them.
  for v_r in
    select t.* from public.transactions t
     where t.account_id = p_account and t.effective_at < v_end
       and t.type not in ('transfer_in', 'transfer_out')
       and not exists (select 1 from public.transactions c where c.reverses_id = t.id)
     order by t.id
  loop
    if v_r.type in ('deposit', 'withdraw') then
      select * into v_req from public.requests r where r.id = v_r.request_id;
      if not found or v_req.account_id <> p_account or v_req.type::text <> v_r.type::text
         or v_req.status <> 'approved'
         or v_r.amount_cents <> (case v_r.type when 'deposit' then v_req.amount_cents else -v_req.amount_cents end) then
        v_problems := v_problems || public.recon_problem('posting',
          'A ' || v_r.type || ' line doesn''t match an approved request.',
          jsonb_build_object('transaction_id', v_r.id, 'amount_cents', v_r.amount_cents, 'request_id', v_r.request_id));
      end if;

    elsif v_r.type = 'interest' and v_r.vehicle = 'savings' and v_r.posting_key like 'late\_interest:%' then
      -- Interest for money that reached savings late: the line it follows, from the day
      -- it should have counted to the day before it did, at each day's savings rate.
      select * into v_src from public.transactions t
       where t.account_id = p_account and t.vehicle = 'savings'
         and t.posting_key = case when v_r.posting_key like 'late\_interest:trade:%'
                                  then substr(v_r.posting_key, 15) || ':savings'
                                  else substr(v_r.posting_key, 15) end;
      v_from := null;
      if v_src.id is not null and v_src.type = 'dividend' then
        select f.market into v_market from public.funds f where f.id = v_src.fund_id;
        v_from := public.first_trading_day_from(v_market, public.dividend_quarter_start(v_src.posting_key));
      elsif v_src.id is not null then
        select * into v_req from public.requests r where r.id = v_src.request_id;
        select f.market into v_market from public.funds f where f.id = v_req.fund_id;
        v_from := public.edmonton_local(public.next_close(v_market, v_req.created_at))::date;
      end if;
      v_expected := case when v_from is not null
                         then ceil(public.late_interest_exact(v_src.amount_cents, v_from,
                                                              public.edmonton_local(v_src.effective_at)::date - 1)) end;
      if v_src.id is null or v_r.effective_at <> v_src.effective_at or v_expected is null
         or v_r.amount_cents <> v_expected then
        v_problems := v_problems || public.recon_problem('posting',
          'A late-money interest line isn''t the interest that money missed, rounded up.',
          jsonb_build_object('transaction_id', v_r.id, 'amount_cents', v_r.amount_cents, 'expected_cents', v_expected));
      end if;

    elsif v_r.type = 'interest' and v_r.vehicle = 'savings' then
      v_day := public.edmonton_local(v_r.effective_at)::date;
      v_month_from := (v_day - interval '1 month')::date;
      select ceil(coalesce(sum(ia.accrued), 0)) into v_expected from public.interest_accruals ia
       where ia.account_id = p_account and ia.accrual_date >= v_month_from and ia.accrual_date < v_day;
      if extract(day from v_day) <> 1 or v_r.effective_at <> public.edmonton_start(v_day)
         or v_r.posting_key is distinct from 'interest:' || to_char(v_month_from, 'YYYY-MM') || ':' || p_account
         or v_r.amount_cents <> v_expected then
        v_problems := v_problems || public.recon_problem('posting',
          'A savings interest line isn''t last month''s accruals rounded up.',
          jsonb_build_object('transaction_id', v_r.id, 'amount_cents', v_r.amount_cents, 'expected_cents', v_expected));
      end if;

    elsif v_r.type = 'interest' and v_r.vehicle = 'gic' then
      select * into v_gh from public.gic_holdings g where g.id = v_r.gic_id;
      v_expected := ceil(v_gh.principal_cents * v_gh.rate * v_gh.term_months / 1200);
      if v_gh.account_id <> p_account or v_gh.status = 'broken' or v_r.amount_cents <> v_expected
         or v_r.effective_at <> public.edmonton_start(v_gh.maturity_date)
         or (select count(*) from public.transactions x
              where x.gic_id = v_r.gic_id and x.vehicle = 'gic' and x.type = 'interest') <> 1 then
        v_problems := v_problems || public.recon_problem('posting',
          'A GIC interest line isn''t principal × rate × term ÷ 12, rounded up, on its maturity date.',
          jsonb_build_object('transaction_id', v_r.id, 'gic_id', v_r.gic_id, 'amount_cents', v_r.amount_cents,
                             'expected_cents', v_expected));
      end if;

    elsif v_r.type = 'dividend' then
      -- The quarter comes from the posting key (dividend:2027Q1:dow:<account>): it's paid
      -- on that quarter's first trading day, or later if the close came late.
      select f.market into v_market from public.funds f where f.id = v_r.fund_id;
      v_qstart := public.dividend_quarter_start(v_r.posting_key);
      v_day := public.first_trading_day_from(v_market, v_qstart);
      v_last := public.last_trading_day_before(v_market, v_qstart);
      v_close := public.final_close(v_r.fund_id, v_last);
      v_yield := coalesce(public.setting_on('dividend_yield:' || v_r.fund_id, v_day)::numeric, 0);
      v_days := v_qstart - (v_qstart - interval '3 months')::date;
      select * into v_ud from public.dividend_unit_days_check(p_account, v_r.fund_id, (v_qstart - interval '3 months')::date,
                                                        v_qstart - 1, v_last, v_r.posted_at, 0, null);
      v_expected := case when v_close is not null
                         then public.ceil_div(v_ud.unit_days_x_den * v_close * v_yield, 4 * v_days * v_ud.den) end;
      if v_r.posting_key is distinct from
            'dividend:' || to_char(v_qstart, 'YYYY') || 'Q' || extract(quarter from v_qstart) || ':' || v_r.fund_id || ':' || p_account
         or v_r.effective_at < public.edmonton_start(v_day)
         or (v_r.effective_at > public.edmonton_start(v_day)
             and v_r.effective_at <> public.edmonton_start(public.edmonton_local(v_r.effective_at)::date))
         or v_expected is null
         or not exists (select 1 from public.day_closes(v_r.fund_id, v_last) c
                         where public.ceil_div(v_ud.unit_days_x_den * c * v_yield, 4 * v_days * v_ud.den) = v_r.amount_cents) then
        v_problems := v_problems || public.recon_problem('posting',
          'A dividend line isn''t the units held each day ÷ the quarter''s days × close × yield ÷ 4, rounded up, '
            || 'on the quarter''s first trading day.',
          jsonb_build_object('transaction_id', v_r.id, 'fund', v_r.fund_id, 'amount_cents', v_r.amount_cents,
                             'expected_cents', v_expected));
      elsif v_r.effective_at > public.edmonton_start(v_day) and not exists (
              select 1 from public.transactions x where x.posting_key = 'late_interest:' || v_r.posting_key)
            and ceil(public.late_interest_exact(v_r.amount_cents, v_day,
                                                public.edmonton_local(v_r.effective_at)::date - 1)) > 0 then
        v_problems := v_problems || public.recon_problem('posting',
          'A dividend reached savings late without the interest it missed.',
          jsonb_build_object('transaction_id', v_r.id));
      end if;

    elsif v_r.type = 'split_adjust' then
      v_day := public.edmonton_local(v_r.effective_at)::date;
      select * into v_split from public.fund_splits s where s.fund_id = v_r.fund_id and s.split_date = v_day;
      select coalesce(sum(t.units), 0) into v_units from public.transactions t
       where t.account_id = p_account and t.fund_id = v_r.fund_id and t.vehicle = 'stock' and t.effective_at < v_r.effective_at;
      v_expected := ceil(v_units * v_split.ratio_to / v_split.ratio_from * 100000000) / 100000000 - v_units;
      if v_split.fund_id is null or v_r.effective_at <> public.edmonton_start(v_day) or v_r.units <> v_expected then
        v_problems := v_problems || public.recon_problem('posting',
          'A split line doesn''t scale her units by the split ratio.',
          jsonb_build_object('transaction_id', v_r.id, 'units', v_r.units, 'expected_units', v_expected));
      end if;

    elsif v_r.type = 'correction' then
      null; -- An open, noted fix (the table insists on the note). Counted in total worth below.

    else
      v_problems := v_problems || public.recon_problem('posting',
        'A ' || v_r.type || ' line has no rule that explains it.',
        jsonb_build_object('transaction_id', v_r.id, 'amount_cents', v_r.amount_cents));
    end if;
  end loop;

  -- Moves between vehicles come in pairs that share a posting-key stem.
  for v_r in
    select t.* from public.transactions t
     where t.account_id = p_account and t.effective_at < v_end
       and t.type in ('transfer_in', 'transfer_out')
       and (t.posting_key is null
            or split_part(t.posting_key, ':', 1) not in ('gic_buy', 'gic_break', 'gic_release', 'gic_renew', 'trade'))
       and not exists (select 1 from public.transactions c where c.reverses_id = t.id)
  loop
    v_problems := v_problems || public.recon_problem('posting', 'A move line has no rule that explains it.',
      jsonb_build_object('transaction_id', v_r.id, 'amount_cents', v_r.amount_cents));
  end loop;

  for v_g in
    select split_part(t.posting_key, ':', 1) as kind, split_part(t.posting_key, ':', 2)::bigint as ref,
           count(*) as n, sum(t.amount_cents)::bigint as net,
           count(distinct t.effective_at) as moments, min(t.effective_at) as at,
           min(t.effective_at) filter (where t.vehicle = 'stock') as stock_at,
           min(t.effective_at) filter (where t.vehicle = 'savings') as savings_at,
           coalesce(sum(t.amount_cents) filter (where t.vehicle = 'savings'), 0)::bigint as savings_cents,
           coalesce(sum(t.amount_cents) filter (where t.vehicle = 'stock'), 0)::bigint as stock_cents,
           sum(t.units) filter (where t.vehicle = 'stock') as units,
           max(t.unit_price) as unit_price,
           array_agg(t.id order by t.id) as ids
      from public.transactions t
     where t.account_id = p_account
       and t.type in ('transfer_in', 'transfer_out')
       and split_part(t.posting_key, ':', 1) in ('gic_buy', 'gic_break', 'gic_release', 'gic_renew', 'trade')
       and not exists (select 1 from public.transactions c where c.reverses_id = t.id)
     group by 1, 2
    having min(t.effective_at) < v_end
  loop
    if v_g.kind = 'trade' then
      -- A trade's fund side counts from its close; its savings side too, or from a later
      -- Alberta midnight when the close came after that day's interest was worked out.
      select * into v_req from public.requests r where r.id = v_g.ref;
      select f.market into v_market from public.funds f where f.id = v_req.fund_id;
      v_close_at := public.next_close(v_market, v_req.created_at);
      v_close := public.final_close(v_req.fund_id, (v_close_at at time zone 'America/Toronto')::date);
      if v_g.n <> 2 or v_g.stock_at is null or v_g.savings_at is null then
        v_problems := v_problems || public.recon_problem('posting', 'A move isn''t exactly two matching lines.',
          jsonb_build_object('transaction_ids', to_jsonb(v_g.ids)));
        continue;
      end if;
      if v_req.account_id <> p_account or v_req.status <> 'settled' or v_g.stock_at <> v_close_at
         or v_close is null
         or not exists (select 1 from public.day_closes(v_req.fund_id, (v_close_at at time zone 'America/Toronto')::date) c
                         where c = v_g.unit_price)
         or (v_g.savings_at <> v_close_at
             and (v_g.savings_at < v_close_at
                  or v_g.savings_at <> public.edmonton_start(public.edmonton_local(v_g.savings_at)::date))) then
        v_problems := v_problems || public.recon_problem('posting',
          'A trade didn''t settle at its own close.',
          jsonb_build_object('request_id', v_g.ref, 'settled_at', v_g.stock_at, 'expected_at', v_close_at));
      elsif v_req.to_vehicle = 'stock' then
        -- A buy: what she paid leaves savings; units = amount ÷ close, rounded up at 8 places.
        v_expected := ceil(v_req.amount_cents / 100.0 / v_g.unit_price * 100000000) / 100000000;
        if v_g.net <> 0 or v_g.savings_cents <> -v_req.amount_cents or v_g.units <> v_expected then
          v_problems := v_problems || public.recon_problem('posting',
            'A fund buy doesn''t match amount ÷ close.',
            jsonb_build_object('request_id', v_g.ref, 'units', v_g.units, 'expected_units', v_expected));
        end if;
      else
        -- A sale: proceeds = units × close, rounded up. The difference from the cost is her realised gain.
        v_expected := ceil(-v_g.units * v_g.unit_price * 100);
        if v_g.units >= 0 or v_g.savings_cents <> v_expected then
          v_problems := v_problems || public.recon_problem('posting',
            'A fund sale''s proceeds aren''t units × close, rounded up.',
            jsonb_build_object('request_id', v_g.ref, 'proceeds_cents', v_g.savings_cents, 'expected_cents', v_expected));
        elsif v_g.savings_at > v_close_at and not exists (
                select 1 from public.transactions x where x.posting_key = 'late_interest:trade:' || v_g.ref)
              and ceil(public.late_interest_exact(v_g.savings_cents, public.edmonton_local(v_close_at)::date,
                                                  public.edmonton_local(v_g.savings_at)::date - 1)) > 0 then
          v_problems := v_problems || public.recon_problem('posting',
            'A sale''s money reached savings late without the interest it missed.',
            jsonb_build_object('request_id', v_g.ref));
        end if;
        -- Realised gain counts once both sides have happened.
        if v_g.savings_at < v_end then
          v_realised := v_realised + v_g.net;
        end if;
      end if;
      continue;
    end if;

    if v_g.n <> 2 or v_g.moments <> 1 then
      v_problems := v_problems || public.recon_problem('posting', 'A move isn''t exactly two matching lines.',
        jsonb_build_object('transaction_ids', to_jsonb(v_g.ids)));
      continue;
    end if;

    -- GIC moves: the money comes out of one place and into the other, nothing lost.
    select * into v_gh from public.gic_holdings g where g.id = v_g.ref;
    if v_g.net <> 0 or v_gh.account_id <> p_account then
      v_problems := v_problems || public.recon_problem('posting', 'A GIC move doesn''t balance.',
        jsonb_build_object('gic_id', v_g.ref, 'transaction_ids', to_jsonb(v_g.ids)));
      continue;
    end if;
    select coalesce(sum(t.amount_cents), 0) into v_n from public.transactions t
     where t.gic_id = v_g.ref and t.vehicle = 'gic' and t.type = 'interest';
    if (v_g.kind = 'gic_buy' and (v_g.savings_cents <> -v_gh.principal_cents or v_gh.renewed_from_id is not null))
       or (v_g.kind = 'gic_break' and (v_gh.status <> 'broken' or v_g.savings_cents <> v_gh.principal_cents or v_n <> 0))
       or (v_g.kind = 'gic_release' and (v_gh.status <> 'matured' or v_g.savings_cents <> v_gh.principal_cents + v_n
                                         or v_g.at < public.edmonton_start(v_gh.maturity_date)
                                         or v_g.at > public.edmonton_start(v_gh.choice_ends)))
       or (v_g.kind = 'gic_renew' and (v_gh.status <> 'matured'
            or not exists (select 1 from public.gic_holdings n
                            where n.renewed_from_id = v_gh.id and n.principal_cents = v_gh.principal_cents + v_n
                              and exists (select 1 from public.transactions x
                                           where x.gic_id = n.id and x.id = any (v_g.ids) and x.amount_cents = n.principal_cents)))) then
      v_problems := v_problems || public.recon_problem('posting',
        'A GIC ' || replace(v_g.kind, 'gic_', '') || ' moved the wrong amount.',
        jsonb_build_object('gic_id', v_g.ref, 'transaction_ids', to_jsonb(v_g.ids)));
    end if;
  end loop;

  -- 3. Total worth = money in − money out + earnings ---------------------------
  -- Approved deposits − withdrawals + interest + dividends + corrections − penalties
  -- + realised gains (sale proceeds − cost) + unrealised gains (value − cost).
  -- A late trade whose savings side hasn't happened yet by the end of the day: its fund
  -- side has (units and cost in or out), so that cost is counted here until the money
  -- moves (+ what a buy paid, − the cost a sale took out).
  select coalesce(sum(t.amount_cents) filter (where t.type in ('deposit', 'withdraw', 'interest', 'dividend',
                                                                 'penalty', 'correction')), 0)
    into v_cat from public.transactions t
   where t.account_id = p_account and t.effective_at < v_end;
  select coalesce(sum(t.amount_cents), 0) into v_n from public.transactions t
   where t.account_id = p_account and t.vehicle = 'stock' and t.type in ('transfer_in', 'transfer_out')
     and t.posting_key like 'trade:%' and t.effective_at < v_end
     and exists (select 1 from public.transactions s where s.posting_key = split_part(t.posting_key, ':', 1) || ':'
                                                                        || split_part(t.posting_key, ':', 2) || ':savings'
                                                       and s.effective_at >= v_end);
  if v_cat + v_realised + (v_fund_value - v_fund_cost) + v_n <> v_savings + v_gic + v_fund_value then
    v_problems := v_problems || public.recon_problem('worth',
      'Total worth doesn''t equal money in − money out + earnings.',
      jsonb_build_object('by_vehicle_cents', v_savings + v_gic + v_fund_value,
                         'by_source_cents', v_cat + v_realised + (v_fund_value - v_fund_cost) + v_n));
  end if;

  -- 4. The app's figures match a fresh count -----------------------------------
  select * into v_db from public.daily_balances(p_account, p_date, p_date);
  if v_db.savings_cents <> v_savings or v_db.gic_cents <> v_gic or v_db.stock_cents <> v_fund_value
     or v_db.total_cents <> v_savings + v_gic + v_fund_value then
    v_problems := v_problems || public.recon_problem('app_figures', 'The graph figures don''t match the ledger.',
      jsonb_build_object('shown', to_jsonb(v_db), 'savings_cents', v_savings, 'gic_cents', v_gic,
                         'stock_cents', v_fund_value));
  end if;

  if v_is_today then
    select coalesce(sum(r.held_cents), 0) into v_held from public.requests r
     where r.account_id = p_account and r.status = 'pending';
    select * into v_view from public.account_balances ab where ab.account_id = p_account;
    if v_view.savings_cents <> v_savings or v_view.gic_cents <> v_gic or v_view.stock_value_cents <> v_fund_value
       or v_view.total_worth_cents <> v_savings + v_gic + v_fund_value
       or v_view.held_cents <> v_held or v_view.available_cents <> v_savings - v_held then
      v_problems := v_problems || public.recon_problem('app_figures', 'The balances shown don''t match the ledger.',
        jsonb_build_object('shown', to_jsonb(v_view), 'savings_cents', v_savings, 'gic_cents', v_gic,
                           'stock_cents', v_fund_value, 'held_cents', v_held));
    end if;

    for v_r in
      select fp.fund_id, fp.units, fp.value_cents,
             (select sum(t.units) from public.transactions t
               where t.account_id = p_account and t.fund_id = fp.fund_id and t.vehicle = 'stock') as ledger_units,
             (select round(sum(t.units) * (select p.close from public.fund_prices p
                                            where p.fund_id = fp.fund_id and p.price_date <= p_date
                                            order by p.price_date desc limit 1) * 100)
                from public.transactions t
               where t.account_id = p_account and t.fund_id = fp.fund_id and t.vehicle = 'stock') as ledger_value
        from public.fund_positions fp where fp.account_id = p_account
    loop
      if v_r.units <> v_r.ledger_units or v_r.value_cents <> coalesce(v_r.ledger_value, 0) then
        v_problems := v_problems || public.recon_problem('app_figures', 'A fund holding shown doesn''t match the ledger.',
          jsonb_build_object('fund', v_r.fund_id, 'shown_units', v_r.units, 'ledger_units', v_r.ledger_units,
                             'shown_cents', v_r.value_cents, 'ledger_cents', v_r.ledger_value));
      end if;
    end loop;

    for v_r in
      select gp.gic_id, gp.balance_cents,
             (select coalesce(sum(t.amount_cents), 0) from public.transactions t
               where t.gic_id = gp.gic_id and t.vehicle = 'gic') as ledger
        from public.gic_positions gp where gp.account_id = p_account
    loop
      if v_r.balance_cents <> v_r.ledger then
        v_problems := v_problems || public.recon_problem('app_figures', 'A GIC shown doesn''t match the ledger.',
          jsonb_build_object('gic_id', v_r.gic_id, 'shown_cents', v_r.balance_cents, 'ledger_cents', v_r.ledger));
      end if;
    end loop;

    -- Held money never exceeds what it's held against.
    if v_held > v_savings then
      v_problems := v_problems || public.recon_problem('held', 'More money is held than savings has.',
        jsonb_build_object('held_cents', v_held, 'savings_cents', v_savings));
    end if;
    for v_r in
      select r.fund_id, sum(r.held_units) as held,
             (select coalesce(sum(t.units), 0) from public.transactions t
               where t.account_id = p_account and t.fund_id = r.fund_id and t.vehicle = 'stock') as units
        from public.requests r
       where r.account_id = p_account and r.status = 'pending' and r.from_vehicle = 'stock'
       group by r.fund_id
    loop
      if v_r.held > v_r.units then
        v_problems := v_problems || public.recon_problem('held', 'More fund units are held for sales than she has.',
          jsonb_build_object('fund', v_r.fund_id, 'held_units', v_r.held, 'units', v_r.units));
      end if;
    end loop;
    for v_r in
      select r.id from public.requests r
       where r.account_id = p_account and r.status = 'pending'
         and r.held_cents <> case when r.type = 'withdraw' or r.to_vehicle = 'stock' then r.amount_cents else 0 end
    loop
      v_problems := v_problems || public.recon_problem('held', 'A pending request holds the wrong amount.',
        jsonb_build_object('request_id', v_r.id));
    end loop;
  end if;

  -- 5. Every GIC adds up --------------------------------------------------------
  for v_r in
    select g.*,
           (select coalesce(sum(t.amount_cents), 0) from public.transactions t
             where t.gic_id = g.id and t.vehicle = 'gic' and t.effective_at < v_end) as balance,
           (select coalesce(sum(t.amount_cents), 0) from public.transactions t
             where t.gic_id = g.id and t.vehicle = 'gic' and t.type = 'interest' and t.effective_at < v_end) as interest,
           exists (select 1 from public.transactions t
                    where t.gic_id = g.id and t.vehicle = 'gic' and t.type = 'transfer_in'
                      and t.amount_cents = g.principal_cents) as has_purchase
      from public.gic_holdings g
     where g.account_id = p_account and g.start_date <= p_date
  loop
    if not v_r.has_purchase then
      v_problems := v_problems || public.recon_problem('gic', 'A GIC has no purchase line for its principal.',
        jsonb_build_object('gic_id', v_r.id, 'principal_cents', v_r.principal_cents));
    elsif v_is_today and v_r.balance <> (case
            when v_r.status = 'active' then v_r.principal_cents
            when v_r.status = 'matured' and v_r.maturity_choice is null then v_r.principal_cents + v_r.interest
            else 0 end) then
      v_problems := v_problems || public.recon_problem('gic', 'A GIC''s balance doesn''t match its status.',
        jsonb_build_object('gic_id', v_r.id, 'status', v_r.status, 'balance_cents', v_r.balance));
    end if;
    if v_r.status = 'active' and v_r.maturity_date <= p_jobs_done and v_r.maturity_date <= p_date then
      v_problems := v_problems || public.recon_problem('missed', 'A GIC passed its maturity date without maturing.',
        jsonb_build_object('gic_id', v_r.id, 'maturity_date', v_r.maturity_date));
    end if;
  end loop;

  -- 6. Every day's interest accrual is there and right -------------------------
  -- A line reversed by a correction counts as never having happened, and so does
  -- the correction that reverses it: otherwise a mistake fixed today would leave
  -- every day between the mistake and the fix looking wrong forever.
  for v_r in
    with days as (
      select d::date as day
        from generate_series(v_opened, least(p_date - 1, p_interest_done), interval '1 day') d),
    ledger as (
      select t.* from public.transactions t
       where t.account_id = p_account and t.reverses_id is null
         and not exists (select 1 from public.transactions c where c.reverses_id = t.id)),
    -- Block 2, M1 (d): each line's Alberta date once; "effective_at < edmonton_start(day + 1)" is
    -- "its Alberta date <= day". A GIC line counts as waiting from the later of that date and its
    -- maturity date. Then running totals over the days: each line and each day touched once.
    dated as (
      select t.vehicle, t.amount_cents, public.edmonton_local(t.effective_at)::date as d,
             g.status as gic_status, g.maturity_date
        from ledger t left join public.gic_holdings g on g.id = t.gic_id),
    per_day as (
      select x.d,
             coalesce(sum(x.amount_cents) filter (where x.vehicle = 'savings'), 0) as s,
             0::bigint as w
        from dated x group by x.d
      union all
      select greatest(x.d, x.maturity_date), 0, sum(x.amount_cents)
        from dated x where x.vehicle = 'gic' and x.gic_status = 'matured'
       group by greatest(x.d, x.maturity_date)),
    running as (
      select dd.day,
             coalesce(sum(sum(p.s)) over (order by dd.day), 0) as savings_run,
             coalesce(sum(sum(p.w)) over (order by dd.day), 0) as waiting_run
        from days dd left join per_day p on p.d = dd.day
       group by dd.day),
    before_days as (
      select coalesce(sum(p.s), 0) as s0, coalesce(sum(p.w), 0) as w0
        from per_day p where p.d < (select min(day) from days)),
    expected as (
      select dd.day,
             (r.savings_run + bd.s0)::bigint as savings,
             (r.waiting_run + bd.w0)::bigint as waiting,
             (select r.rate from public.rate_on('savings', null, dd.day) r) as rate,
             case when extract(doy from make_date(extract(year from dd.day)::int, 12, 31)) = 366
                  then 366 else 365 end as diy
        from days dd join running r on r.day = dd.day cross join before_days bd)
    select e.*, ia.balance_cents, ia.gic_waiting_cents, ia.rate as row_rate, ia.days_in_year, ia.accrued,
           ia.account_id is not null as has_row
      from expected e
      left join public.interest_accruals ia on ia.account_id = p_account and ia.accrual_date = e.day
     where (e.savings + e.waiting > 0) <> (ia.account_id is not null)
        or (ia.account_id is not null and (
              ia.balance_cents <> e.savings or ia.gic_waiting_cents <> e.waiting or ia.rate <> e.rate
              or ia.days_in_year <> e.diy
              or abs(ia.accrued - (e.savings + e.waiting) * e.rate / 100 / e.diy) > 0.000000001))
     order by e.day
     limit 5
  loop
    v_problems := v_problems || public.recon_problem('accrual',
      case when not v_r.has_row then 'A day''s savings interest is missing.'
           when v_r.savings + v_r.waiting = 0 then 'Interest was accrued on an empty balance.'
           else 'A day''s savings interest was worked out on the wrong balance or rate.' end,
      jsonb_build_object('date', v_r.day, 'expected_balance_cents', v_r.savings + v_r.waiting,
                         'row_balance_cents', coalesce(v_r.balance_cents, 0) + coalesce(v_r.gic_waiting_cents, 0),
                         'accrued', v_r.accrued));
  end loop;

  -- Each finished month with interest earned has its "Interest paid" line.
  for v_r in
    select date_trunc('month', ia.accrual_date)::date as month_from, ceil(sum(ia.accrued)) as due
      from public.interest_accruals ia
     where ia.account_id = p_account
       and (date_trunc('month', ia.accrual_date) + interval '1 month')::date <= least(p_date, p_jobs_done)
     group by 1
    having ceil(sum(ia.accrued)) > 0
  loop
    if not exists (select 1 from public.transactions t
                    where t.posting_key = 'interest:' || to_char(v_r.month_from, 'YYYY-MM') || ':' || p_account) then
      v_problems := v_problems || public.recon_problem('missed', 'A month''s savings interest was never paid.',
        jsonb_build_object('month', to_char(v_r.month_from, 'YYYY-MM'), 'due_cents', v_r.due));
    end if;
  end loop;

  -- 7. No posting key used twice (the table refuses it; this is a second look) --
  for v_r in
    select t.posting_key from public.transactions t
     where t.account_id = p_account and t.posting_key is not null
     group by t.posting_key having count(*) > 1
  loop
    v_problems := v_problems || public.recon_problem('duplicate', 'Something was posted twice.',
      jsonb_build_object('posting_key', v_r.posting_key));
  end loop;

  return v_problems;
end;
$$;

revoke all on function public.reconcile_account_core(uuid, date, date, date) from public, anon, authenticated, service_role;

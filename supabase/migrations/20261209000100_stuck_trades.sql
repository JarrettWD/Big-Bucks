-- R1 (review fixes, docs/plans/review-fixes-plan.md; Moose's decisions, 2026-12-08):
-- a sale of units that cost $0, and one trade that can't settle no longer stops the rest.
--
-- 1. The ledger rule: a $0 line is allowed ONLY for a sale's fund-side cost line where units still
--    move (transfer_out, stock, units < 0, part of a trade, under that trade's own fund key). Units that
--    "Fix a close" added, or a crumb whose share of cost rounded away, cost $0, and selling them posted
--    exactly that line, which the rule refused (Fable's review, 3.1). $0 stays refused everywhere else.
-- 2. settle_trades: each request settles on its own. One that can't is recorded in trade_failures (once)
--    and raises one trade_failed alert naming the kid, the fund and the reason; it stays pending. Her
--    later requests in the same fund wait behind it (her average cost depends on order); everything
--    else settles. Once it settles, its alert settles itself.
-- 3. pay_quarterly_dividends: a fund's dividend waits while a trade in it, due at or before the
--    quarter's last close, is still pending; while it waits it retries settling it, so the night can
--    move on once her money is back or Dad cancels. Late, with late interest, never lost.
-- 4. cancel_stuck_trade (parent, authenticator code, logged): cancels a stuck trade with his reason,
--    which frees her hold; she's told why, and its alert settles.
-- 5. The pre-launch reset clears trade_failures with the requests it points to.

-- 1. The ledger rule --------------------------------------------------------------------------------

alter table public.transactions drop constraint tx_sign;
alter table public.transactions add constraint tx_sign check (
  case type
    when 'deposit'      then amount_cents > 0
    when 'interest'     then amount_cents > 0
    when 'dividend'     then amount_cents > 0
    when 'transfer_in'  then amount_cents > 0 and (units is null or units > 0)
    when 'withdraw'     then amount_cents < 0
    when 'penalty'      then amount_cents < 0
    when 'transfer_out' then (amount_cents < 0 and (units is null or units < 0))
                          -- A sale of units that cost $0: the fund-side cost line of that trade only.
                          or (amount_cents = 0 and vehicle = 'stock' and units < 0 and request_id is not null
                              and posting_key = 'trade:' || request_id || ':fund')
    when 'split_adjust' then amount_cents = 0 and units <> 0
    when 'correction'   then amount_cents <> 0 or coalesce(units, 0) <> 0
  end
);

-- 2. Stuck trades -----------------------------------------------------------------------------------

-- One row per trade that couldn't settle, the first time it failed (parent only, append-only).
create table public.trade_failures (
  id          bigint generated always as identity primary key,
  request_id  bigint not null unique references public.requests (id),
  account_id  uuid not null references public.accounts (id),
  fund_id     text not null references public.funds (id),
  close_date  date not null,
  error       text not null,
  sqlstate    text,
  failed_at   timestamptz not null default public.app_now()
);
create trigger trade_failures_no_update_delete before update or delete on public.trade_failures
  for each row execute function public.reject_append_only_change();
create trigger trade_failures_no_truncate before truncate on public.trade_failures
  for each statement execute function public.reject_append_only_change();
alter table public.trade_failures enable row level security;
create policy trade_failures_read on public.trade_failures for select to authenticated
  using ((select public.is_parent()));
revoke all on public.trade_failures from public, anon, authenticated, service_role;
grant select on public.trade_failures to authenticated, service_role;
revoke all on sequence public.trade_failures_id_seq from public, anon, authenticated, service_role;

-- Records a trade that couldn't settle (once) and raises its one alert. Called by settle_trades only.
create function public.record_stuck_trade(p_request_id bigint, p_close_date date, p_error text, p_sqlstate text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_req public.requests;
  v_kid text;
  v_fund text;
  v_test boolean;
begin
  select * into v_req from public.requests r where r.id = p_request_id;
  insert into public.trade_failures (request_id, account_id, fund_id, close_date, error, sqlstate)
  values (v_req.id, v_req.account_id, v_req.fund_id, p_close_date, coalesce(nullif(btrim(p_error), ''), 'unknown'), p_sqlstate)
  on conflict (request_id) do nothing;

  if exists (select 1 from public.alerts al
              where al.kind = 'trade_failed' and al.details ->> 'request_id' = v_req.id::text) then
    return;
  end if;
  select coalesce((select p.display_name from public.profiles p where p.account_id = a.id and p.role = 'investor' limit 1), a.name),
         a.is_test
    into v_kid, v_test
    from public.accounts a where a.id = v_req.account_id;
  select f.name into v_fund from public.funds f where f.id = v_req.fund_id;
  insert into public.alerts (kind, account_id, is_quiet, message, details)
  values ('trade_failed', v_req.account_id, v_test,
          v_kid || '''s ' || v_fund || ' ' || case when v_req.to_vehicle = 'stock' then 'buy' else 'sale' end
            || ' (request #' || v_req.id || ', for the ' || public.fmt_date(p_close_date)
            || ' close) couldn''t settle: ' || coalesce(nullif(btrim(p_error), ''), 'unknown')
            || ' Her other trades carry on; her later ' || v_fund || ' trades wait behind it. '
            || 'It stays waiting: cancel it from the Dashboard, or ask Buck.',
          jsonb_build_object('request_id', v_req.id, 'fund_id', v_req.fund_id, 'close_date', p_close_date,
                             'error', p_error, 'sqlstate', p_sqlstate));
end;
$$;
revoke all on function public.record_stuck_trade(bigint, date, text, text) from public, anon, authenticated, service_role;

-- settle_trades: from 20261019010000_audit2_prices.sql, each request in its own protected block.
CREATE OR REPLACE FUNCTION public.settle_trades(p_date date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_req record;
  v_close_at timestamptz;
  v_close_date date;
  v_close numeric;
  v_savings_at timestamptz;
  v_units numeric;
  v_total numeric;
  v_free numeric;
  v_need numeric;
  v_sold_all_short boolean;
  v_cost_total bigint;
  v_cost_out bigint;
  v_exact numeric;
  v_proceeds bigint;
  v_note text;
  v_settled integer := 0;
  v_waiting integer := 0;
  v_stuck integer := 0;
  v_behind integer := 0;
  v_blocked text[] := '{}';  -- her fund ("account:fund") with a request that didn't settle this run
  v_pair text;
  v_err text;
  v_state text;
begin
  for v_req in
    select r.*, f.market, f.name as fund_name
      from public.requests r join public.funds f on f.id = r.fund_id
     where r.status = 'pending' and r.type = 'move' and r.fund_id is not null
     order by r.id
       for update of r
  loop
    v_close_at := public.next_close(v_req.market, v_req.created_at);
    v_close_date := (v_close_at at time zone 'America/Toronto')::date;
    continue when v_close_date > p_date;
    -- Her trades in one fund settle in order (her average cost depends on it): a later request
    -- waits behind an earlier one that didn't settle this run (R1, review fixes, Moose 2026-12-08).
    v_pair := v_req.account_id || ':' || v_req.fund_id;
    if v_pair = any (v_blocked) then
      v_behind := v_behind + 1;
      continue;
    end if;

    -- Only a final close: one fetched after the market closed. Never a guess.
    -- One at a time with a fix to this close (correct_fund_price), so a trade never
    -- settles at a close that is being changed.
    perform pg_advisory_xact_lock(hashtext('close:' || v_req.fund_id || ':' || v_close_date));
    v_close := public.final_close(v_req.fund_id, v_close_date);
    if v_close is null or v_close_at > public.app_now() then
      v_waiting := v_waiting + 1;
      v_blocked := v_blocked || v_pair;
      continue;
    end if;

    -- Each request settles on its own (R1): one that can't is recorded and alerted, stays pending
    -- (Dad can cancel it), and every other request still settles.
    begin
      perform 1 from public.accounts a where a.id = v_req.account_id for update;
      -- The fund side counts from the close; the savings side too, unless that day's
      -- interest is already worked out (a late close).
      v_savings_at := public.savings_moment(v_close_at);
  
      if v_req.to_vehicle = 'stock' then
        -- Buy: units = amount ÷ close, rounded up at 8 decimal places.
        v_units := public.round_up_units(v_req.amount_cents / 100.0 / v_close);
        if public.vehicle_cents(v_req.account_id, 'savings') < v_req.amount_cents then
          raise exception 'Request %: savings has less than the % held for this buy.', v_req.id, public.fmt_money(v_req.amount_cents);
        end if;
        v_note := 'Bought ' || public.fmt_units(v_units) || ' units of ' || v_req.fund_name || ' at '
                  || public.fmt_money(v_close * 100) || ' each.';
        insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, request_id, posting_key, effective_at, note)
        values (v_req.account_id, 'savings', v_req.fund_id, 'transfer_out', -v_req.amount_cents, v_req.id,
                'trade:' || v_req.id || ':savings', v_savings_at, v_note);
        -- The fund row's amount is what she paid: the fund's amounts add up to the cost of the units she holds.
        insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, units, unit_price, request_id,
                                         posting_key, effective_at, note)
        values (v_req.account_id, 'stock', v_req.fund_id, 'transfer_in', v_req.amount_cents, v_units, v_close, v_req.id,
                'trade:' || v_req.id || ':fund', v_close_at, v_note);
        perform public.notify(v_req.account_id, 'request', 'Your ' || v_req.fund_name || ' buy is done',
          'You bought ' || public.fmt_units(v_units) || ' units at ' || public.fmt_money(v_close * 100)
            || ' each for ' || public.fmt_money(v_req.amount_cents) || '.',
          'trade:' || v_req.id, p_request_id => v_req.id);
      else
        -- Sell. Units she can sell now: everything not held by her other pending sales.
        v_total := public.fund_units(v_req.account_id, v_req.fund_id);
        v_free := v_total - (public.held_units(v_req.account_id, v_req.fund_id) - v_req.held_units);
        v_sold_all_short := false;
        if v_req.sell_all then
          v_units := least(v_req.held_units, v_free);
        else
          -- By amount: the units the amount needs at this close, rounded down so she
          -- keeps more. If the price fell and that's more than she has, sell them all.
          v_need := public.round_down_units(v_req.amount_cents / 100.0 / v_close);
          v_units := least(v_need, v_free);
          v_sold_all_short := v_need > v_free;
        end if;
        if v_units <= 0 then
          raise exception 'Request %: no units left to sell.', v_req.id;
        end if;
  
        v_exact := v_units * v_close * 100;
        v_proceeds := ceil(v_exact)::bigint;
        select coalesce(sum(t.amount_cents), 0) into v_cost_total
          from public.transactions t
         where t.account_id = v_req.account_id and t.fund_id = v_req.fund_id and t.vehicle = 'stock';
        -- Average cost: the cost leaving the books is in proportion to the units sold.
        v_cost_out := case when v_units = v_total then v_cost_total
                           else least(greatest(round(v_cost_total * v_units / v_total), 1), v_cost_total) end;
  
        v_note := public.fmt_units(v_units) || ' units × ' || public.fmt_money(v_close * 100) || ' = '
                  || public.fmt_money4(v_exact)
                  || case when v_proceeds <> v_exact then ', rounded up to ' || public.fmt_money(v_proceeds) else '' end
                  || case when v_sold_all_short then '. The price fell, so ' || public.fmt_money(v_req.amount_cents)
                            || ' needed more units than you had: you sold all of them.' else '' end;
        insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, units, unit_price, request_id,
                                         posting_key, effective_at, note)
        values (v_req.account_id, 'stock', v_req.fund_id, 'transfer_out', -v_cost_out, -v_units, v_close, v_req.id,
                'trade:' || v_req.id || ':fund', v_close_at, v_note);
        insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, request_id, posting_key, effective_at, note)
        values (v_req.account_id, 'savings', v_req.fund_id, 'transfer_in', v_proceeds, v_req.id,
                'trade:' || v_req.id || ':savings', v_savings_at, v_note);
        -- Late: the interest her money would have earned while it waited.
        perform public.post_late_interest(v_req.account_id, v_proceeds, public.edmonton_local(v_close_at)::date,
                                          v_savings_at, 'trade:' || v_req.id, 'your sale''s money');
        perform public.notify(v_req.account_id, 'request', 'Your ' || v_req.fund_name || ' sale is done',
          'You sold ' || public.fmt_units(v_units) || ' units at ' || public.fmt_money(v_close * 100)
            || ' each, and ' || public.fmt_money(v_proceeds) || ' went into your savings.',
          'trade:' || v_req.id, p_request_id => v_req.id);
      end if;
  
      update public.requests
         set status = 'settled', settled_at = v_close_at, decided_at = v_req.created_at
       where id = v_req.id;
      v_settled := v_settled + 1;
      -- If it was stuck on an earlier night, its alert settles itself.
      update public.alerts al set resolved_at = public.app_now()
       where al.kind = 'trade_failed' and al.resolved_at is null and al.details ->> 'request_id' = v_req.id::text;
    exception when others then
      get stacked diagnostics v_err = message_text, v_state = returned_sqlstate;
      v_stuck := v_stuck + 1;
      v_blocked := v_blocked || v_pair;
      perform public.record_stuck_trade(v_req.id, v_close_date, v_err, v_state);
    end;
  end loop;

  -- A stuck request isn't "waiting for a close": the job is ok, and the rest of the night carries on.
  return jsonb_build_object('status', case when v_waiting > 0 then 'waiting' else 'ok' end,
                            'settled', v_settled, 'waiting_for_close', v_waiting,
                            'stuck', v_stuck, 'behind_stuck', v_behind);
end;
$function$;
revoke all on function public.settle_trades(date) from public, anon, authenticated, service_role;
grant execute on function public.settle_trades(date) to service_role;

-- 3. pay_quarterly_dividends: from 20261019010000_audit2_prices.sql, waiting for a stuck trade.
CREATE OR REPLACE FUNCTION public.pay_quarterly_dividends(p_date date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_quarter_start date := date_trunc('quarter', p_date)::date;
  v_quarter text := to_char(p_date, 'YYYY') || 'Q' || extract(quarter from p_date);
  v_qfrom date := (date_trunc('quarter', p_date) - interval '3 months')::date;
  v_qto date := (date_trunc('quarter', p_date) - interval '1 day')::date;
  v_days integer := (date_trunc('quarter', p_date)::date - (date_trunc('quarter', p_date) - interval '3 months')::date);
  v_fund public.funds;
  v_last date;
  v_close numeric;
  v_yield numeric;
  v_holder record;
  v_ud record;
  v_end_units numeric;
  v_avg numeric;
  v_exact numeric;
  v_amount bigint;
  v_at timestamptz;
  v_posted bigint;
  v_paid integer := 0;
  v_waiting integer := 0;
begin
  if extract(month from p_date) not in (1, 4, 7, 10) then
    return jsonb_build_object('status', 'ok', 'paid', 0);
  end if;

  for v_fund in select * from public.funds f order by f.sort_order loop
    continue when public.first_trading_day_from(v_fund.market, v_quarter_start) <> p_date;

    v_last := public.last_trading_day_before(v_fund.market, v_quarter_start);
    perform pg_advisory_xact_lock(hashtext('close:' || v_fund.id || ':' || v_last));
    -- A trade in this fund due at or before the quarter's last close and still pending (stuck, or
    -- waiting behind a stuck one) changes who held what, so this fund's dividend waits until it's
    -- settled or Dad cancels it: late, never lost (R1, review fixes, Moose 2026-12-08). While it waits,
    -- the night stays on this day, so try settling it first: once her money is back, it settles here,
    -- at its own close, and the dividend counts it.
    if exists (select 1 from public.requests r
                where r.status = 'pending' and r.type = 'move' and r.fund_id = v_fund.id
                  and (public.next_close(v_fund.market, r.created_at) at time zone 'America/Toronto')::date <= v_last) then
      perform public.settle_trades(p_date);
      if exists (select 1 from public.requests r
                  where r.status = 'pending' and r.type = 'move' and r.fund_id = v_fund.id
                    and (public.next_close(v_fund.market, r.created_at) at time zone 'America/Toronto')::date <= v_last) then
        v_waiting := v_waiting + 1;
        continue;
      end if;
    end if;
    v_close := public.final_close(v_fund.id, v_last);
    v_yield := coalesce(public.setting_on('dividend_yield:' || v_fund.id, p_date)::numeric, 0);
    v_at := public.savings_moment(public.edmonton_start(p_date));

    for v_holder in
      select t.account_id
        from public.transactions t
       where t.fund_id = v_fund.id and t.vehicle = 'stock'
         and t.effective_at < public.edmonton_start(v_quarter_start)
       group by t.account_id
       order by t.account_id
    loop
      if v_close is null then
        v_waiting := v_waiting + 1;
        exit;
      end if;
      select * into v_ud from public.dividend_unit_days(v_holder.account_id, v_fund.id, v_qfrom, v_qto, v_last);
      continue when v_ud.unit_days_x_den <= 0;
      -- In cents: (unit-days ÷ days) × close × 100 × (yield ÷ 100) ÷ 4, rounded up exactly.
      v_amount := public.ceil_div(v_ud.unit_days_x_den * v_close * v_yield, 4 * v_days * v_ud.den);
      continue when v_amount <= 0;
      v_exact := v_ud.unit_days_x_den * v_close * v_yield / (4 * v_days * v_ud.den);
      v_avg := v_ud.unit_days_x_den / (v_days * v_ud.den);
      select coalesce(sum(t.units), 0) into v_end_units from public.transactions t
       where t.account_id = v_holder.account_id and t.fund_id = v_fund.id and t.vehicle = 'stock'
         and t.effective_at < public.edmonton_start(v_quarter_start);
      insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, posting_key, effective_at, note)
      values (v_holder.account_id, 'savings', v_fund.id, 'dividend', v_amount,
              'dividend:' || v_quarter || ':' || v_fund.id || ':' || v_holder.account_id, v_at,
              case
                -- The same units all quarter: the full quarter's working.
                when v_ud.unit_days_x_den = v_end_units * v_days * v_ud.den then
                  public.fmt_units(v_end_units) || ' units × ' || public.fmt_money(v_close * 100) || ' × '
                    || public.fmt_rate(v_yield) || ' ÷ 4 = '
                -- The same units on every day she had any: that share of the quarter.
                when v_end_units > 0 and v_ud.unit_days_x_den = v_end_units * v_ud.days_held * v_ud.den then
                  'You owned ' || public.fmt_units(v_end_units) || ' units for ' || v_ud.days_held || ' of the quarter''s '
                    || v_days || ' days: ' || public.fmt_units(v_end_units) || ' × ' || public.fmt_money(v_close * 100)
                    || ' × ' || public.fmt_rate(v_yield) || ' ÷ 4 × ' || v_ud.days_held || '/' || v_days || ' = '
                -- Otherwise: the average she held over the quarter.
                else
                  'Your units changed during the quarter: on average '
                    || case when v_avg = round(v_avg, 8) then '' else 'about ' end
                    || public.fmt_units(round(v_avg, 8)) || ' over its ' || v_days || ' days. '
                    || public.fmt_units(round(v_avg, 8)) || ' × ' || public.fmt_money(v_close * 100) || ' × '
                    || public.fmt_rate(v_yield) || ' ÷ 4 = '
              end
                || case when v_exact = v_amount then public.fmt_money(v_amount)
                        else public.fmt_money4(v_exact) || ', rounded up to ' || public.fmt_money(v_amount) end)
      on conflict (posting_key) do nothing
      returning id into v_posted;
      -- Only a dividend posted now can be late (a re-run while another fund waits posts nothing).
      if v_posted is not null then
        perform public.post_late_interest(v_holder.account_id, v_amount, p_date, v_at,
                                          'dividend:' || v_quarter || ':' || v_fund.id || ':' || v_holder.account_id,
                                          'your dividend');
        v_paid := v_paid + 1;
      end if;
      v_posted := null;
    end loop;
  end loop;

  return jsonb_build_object('status', case when v_waiting > 0 then 'waiting' else 'ok' end,
                            'paid', v_paid, 'waiting_for_close', v_waiting);
end;
$function$;
revoke all on function public.pay_quarterly_dividends(date) from public, anon, authenticated, service_role;
grant execute on function public.pay_quarterly_dividends(date) to service_role;

-- 4. Dad cancels a stuck trade --------------------------------------------------------------------------

-- The parent log's actions: from 20261028000000_badges.sql, plus cancelling a stuck trade.
alter table public.parent_actions drop constraint parent_actions_action_check;
alter table public.parent_actions add constraint parent_actions_action_check
  check (action in ('approve_request', 'decline_request', 'answer_question', 'acknowledge_alert',
                    'add_rate', 'set_setting', 'edit_note', 'edit_glossary', 'cancel_change',
                    'correct_savings', 'countersign_agreement', 'correct_fund_price', 'record_market_closure',
                    'reset_kid_pin', 'record_early_close', 'download_backup', 'wishlist_mark', 'check_badges',
                    'cancel_stuck_trade'));

create function public.cancel_stuck_trade(p_request_id bigint, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_req public.requests;
  v_reason text := nullif(btrim(coalesce(p_reason, '')), '');
  v_fund text;
  v_kid text;
  v_side text;
begin
  perform public.require_parent();
  if v_reason is null then
    raise exception 'Please give a reason, so she knows why.';
  end if;
  select * into v_req from public.requests r where r.id = p_request_id for update;
  if not found then
    raise exception 'There''s no request %.', p_request_id;
  end if;
  if v_req.status <> 'pending' or v_req.type <> 'move' or v_req.fund_id is null
     or not exists (select 1 from public.trade_failures tf where tf.request_id = v_req.id) then
    raise exception 'Only a trade that couldn''t go through can be cancelled here, and request % isn''t one.', p_request_id;
  end if;
  perform 1 from public.accounts a where a.id = v_req.account_id for update;

  -- Declined, with his reason: a request that isn't pending holds nothing, so her money or units are free.
  update public.requests
     set status = 'declined', decided_at = public.app_now(), parent_note = v_reason
   where id = v_req.id;
  update public.alerts al set resolved_at = public.app_now(), resolved_by = auth.uid()
   where al.kind = 'trade_failed' and al.resolved_at is null and al.details ->> 'request_id' = v_req.id::text;

  select f.name into v_fund from public.funds f where f.id = v_req.fund_id;
  v_side := case when v_req.to_vehicle = 'stock' then 'buy' else 'sale' end;
  perform public.notify(v_req.account_id, 'request', 'Your ' || v_fund || ' ' || v_side || ' was cancelled',
    'It couldn''t go through, so Dad cancelled it. Dad said: "' || v_reason || '" Nothing was taken: '
      || case when v_side = 'buy' then 'the money set aside for it is yours to use again.'
              else 'the units set aside for it are yours to use again.' end,
    'cancelled:' || v_req.id, p_request_id => v_req.id);

  select coalesce((select p.display_name from public.profiles p where p.account_id = a.id and p.role = 'investor' limit 1), a.name)
    into v_kid from public.accounts a where a.id = v_req.account_id;
  perform public.log_parent_action('cancel_stuck_trade', v_req.account_id, v_req.id,
    'Cancelled ' || v_kid || '''s stuck ' || v_fund || ' ' || v_side || ' (request #' || v_req.id || '): ' || v_reason,
    jsonb_build_object('request_id', v_req.id, 'fund_id', v_req.fund_id, 'reason', v_reason,
                       'error', (select tf.error from public.trade_failures tf where tf.request_id = v_req.id)));
end;
$$;
comment on function public.cancel_stuck_trade(bigint, text) is
  'Parent with MFA: cancels a trade that couldn''t settle (in trade_failures), with a reason she reads. Logged.';
revoke all on function public.cancel_stuck_trade(bigint, text) from public, anon, authenticated, service_role;
grant execute on function public.cancel_stuck_trade(bigint, text) to authenticated;

-- 5. The pre-launch reset: from 20261202000000_recent_alerts.sql, plus trade_failures. ----------------

create or replace function private.prelaunch_tables()
returns text[]
language sql
immutable
set search_path = ''
as $$
  select array['public.transactions', 'public.interest_accruals', 'public.gic_holdings', 'public.requests',
               'public.notifications', 'public.questions', 'public.goals', 'public.badges',
               'public.wishlist_items', 'public.wishlist_parent_marks', 'public.wishlist_photos',
               'public.agreement_signatures', 'public.whats_new_seen', 'public.alerts', 'public.login_attempts',
               'public.outbox', 'private.kid_pin_resets', 'public.sell_reflections', 'public.screen_errors',
               'public.trade_failures'];
$$;
revoke all on function private.prelaunch_tables() from public, anon, authenticated, service_role;

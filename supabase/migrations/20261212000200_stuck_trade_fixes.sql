-- Fable review 3 (Moose's triage, Dec 12): four fixes to stuck trades (R1). Each from its latest copy,
-- with only the change named.
--   F1: acknowledge_alert (from 20261011000000_parent_audit_approvals.sql) refuses a stuck trade's alert
--       while the trade is still waiting: acknowledging it took away the Dashboard's Cancel button, and
--       record_stuck_trade never raised it again.
--   F2: the $0 rule (tx_sign, from 20261209000100_stuck_trades.sql): a $0 sale line needs the trade's own
--       key; with no key the comparison was "unknown", which a CHECK rule lets through.
--   F3: settle_trades (from 20261209000100): a deadlock, a serialization failure or a lock timeout passes,
--       so it fails the run (tried again next run, R3 alerts if it keeps failing) instead of being recorded
--       as a stuck trade.
--   F4: record_stuck_trade (from 20261209000100) keeps its one alert's reason current; cancel_stuck_trade
--       (from 20261209000100) logs that latest reason. trade_failures keeps the first night's.

-- F2 -------------------------------------------------------------------------------------------------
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
                              and posting_key is not distinct from ('trade:' || request_id || ':fund'))
    when 'split_adjust' then amount_cents = 0 and units <> 0
    when 'correction'   then amount_cents <> 0 or coalesce(units, 0) <> 0
  end
);

-- F4 -------------------------------------------------------------------------------------------------
create or replace function public.record_stuck_trade(p_request_id bigint, p_close_date date, p_error text, p_sqlstate text)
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
  v_message text;
  v_details jsonb;
  v_alert public.alerts;
begin
  select * into v_req from public.requests r where r.id = p_request_id;
  insert into public.trade_failures (request_id, account_id, fund_id, close_date, error, sqlstate)
  values (v_req.id, v_req.account_id, v_req.fund_id, p_close_date, coalesce(nullif(btrim(p_error), ''), 'unknown'), p_sqlstate)
  on conflict (request_id) do nothing;

  select coalesce((select p.display_name from public.profiles p where p.account_id = a.id and p.role = 'investor' limit 1), a.name),
         a.is_test
    into v_kid, v_test
    from public.accounts a where a.id = v_req.account_id;
  select f.name into v_fund from public.funds f where f.id = v_req.fund_id;
  v_message := v_kid || '''s ' || v_fund || ' ' || case when v_req.to_vehicle = 'stock' then 'buy' else 'sale' end
            || ' (request #' || v_req.id || ', for the ' || public.fmt_date(p_close_date)
            || ' close) couldn''t settle: ' || coalesce(nullif(btrim(p_error), ''), 'unknown')
            || ' Her other trades carry on; her later ' || v_fund || ' trades wait behind it. '
            || 'It stays waiting: cancel it from the Dashboard, or ask Buck.';
  v_details := jsonb_build_object('request_id', v_req.id, 'fund_id', v_req.fund_id, 'close_date', p_close_date,
                                  'error', p_error, 'sqlstate', p_sqlstate);
  -- F4 (Fable review 3): its one alert gives the latest reason. Once it has an alert (open, or settled
  -- when it settled or was cancelled), no second one.
  select * into v_alert from public.alerts al
   where al.kind = 'trade_failed' and al.details ->> 'request_id' = v_req.id::text
   order by al.id desc limit 1;
  if found then
    if v_alert.resolved_at is null and v_alert.details ->> 'error' is distinct from p_error then
      update public.alerts al set message = v_message, details = v_details where al.id = v_alert.id;
    end if;
    return;
  end if;
  insert into public.alerts (kind, account_id, is_quiet, message, details)
  values ('trade_failed', v_req.account_id, v_test, v_message, v_details);
end;
$$;
revoke all on function public.record_stuck_trade(bigint, date, text, text) from public, anon, authenticated, service_role;

-- F3 -------------------------------------------------------------------------------------------------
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
    exception
      -- F3 (Fable review 3): a deadlock, a serialization failure or a lock timeout passes: the whole
      -- settle fails and the next run tries again, so it isn't recorded as a stuck trade.
      when deadlock_detected or serialization_failure or lock_not_available then
        raise;
      when others then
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

-- F4 -------------------------------------------------------------------------------------------------
create or replace function public.cancel_stuck_trade(p_request_id bigint, p_reason text)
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
  v_error text;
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
  -- F4: its latest reason, from its alert (trade_failures keeps the first night's).
  v_error := coalesce((select al.details ->> 'error' from public.alerts al
                        where al.kind = 'trade_failed' and al.details ->> 'request_id' = v_req.id::text
                        order by al.id desc limit 1),
                      (select tf.error from public.trade_failures tf where tf.request_id = v_req.id));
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
                       'error', v_error));
end;
$$;
comment on function public.cancel_stuck_trade(bigint, text) is
  'Parent with MFA: cancels a trade that couldn''t settle (in trade_failures), with a reason she reads. Logged, with its latest reason.';
revoke all on function public.cancel_stuck_trade(bigint, text) from public, anon, authenticated, service_role;
grant execute on function public.cancel_stuck_trade(bigint, text) to authenticated;

-- F1 -------------------------------------------------------------------------------------------------
create or replace function public.acknowledge_alert(p_alert_id bigint)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_alert public.alerts;
begin
  perform public.require_parent();
  -- F1 (Fable review 3): a stuck trade's alert is where its Cancel button lives, and it doesn't come
  -- back once settled, so it stays up while the trade waits.
  if exists (select 1 from public.alerts al join public.requests r on r.id = (al.details ->> 'request_id')::bigint
              where al.id = p_alert_id and al.kind = 'trade_failed' and al.resolved_at is null and r.status = 'pending') then
    raise exception 'This trade is still waiting. Cancel the trade or let it settle first.';
  end if;
  perform public.acknowledge_alert_unlogged(p_alert_id);

  select * into v_alert from public.alerts al where al.id = p_alert_id;
  perform public.log_parent_action('acknowledge_alert', v_alert.account_id, v_alert.id,
    'Acknowledged an alert: ' || v_alert.message,
    jsonb_build_object('kind', v_alert.kind, 'is_quiet', v_alert.is_quiet));
end;
$$;
comment on function public.acknowledge_alert(bigint) is
  'Logged: acknowledge_alert_unlogged (unchanged from stage 3), then one parent_actions row. A stuck trade''s alert stays up while the trade waits (F1).';
revoke all on function public.acknowledge_alert(bigint) from public, anon, authenticated, service_role;
grant execute on function public.acknowledge_alert(bigint) to authenticated;

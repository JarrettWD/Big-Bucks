-- Block 2, S4 (block-2-plan, approved by Dad 2026-11-30; wording approved 2026-11-03):
--   1. Reasons to tap on "Why did you sell?": five reasons above the optional text box, stored with
--      the reflection and shown in her history ("You sold because: ...") and to Dad (View as).
--   2. Selling, the learning lines, all read-only:
--      kid_sale_units: "That's about 0.17 units at the latest price." under the amount, using the
--        same round-down rule as settle_trades (round_down_units(amount / close)).
--      kid_sale_results: on each settled sale, what it got against what its units cost (her two
--        ledger lines), and whether the price fell so a dollar sale sold everything (the ledger
--        note settle_trades wrote). Sales whose close was fixed are marked, and the app leaves the
--        line off them (the Graphs labels explain those).
-- No money function is changed or calls anything here; settle_trades is untouched.

-- 1. The reason ----------------------------------------------------------------------------------------------

-- A new column on an append-only table: existing rows keep everything, with no reason.
alter table public.sell_reflections add column reason text
  check (reason in ('keep_gain', 'worried', 'need_money', 'try_other', 'other'));
-- Her words become optional when she taps a reason; one or the other is always there.
alter table public.sell_reflections alter column reflection drop not null;
alter table public.sell_reflections drop constraint sell_reflections_reflection_check;
alter table public.sell_reflections add constraint sell_reflections_reflection_check
  check (reflection is null or (btrim(reflection) <> '' and char_length(reflection) <= 300));
alter table public.sell_reflections add constraint sell_reflections_reason_or_words
  check (reason is not null or reflection is not null);
comment on column public.sell_reflections.reason is
  'Block 2, S4: the reason she tapped (keep_gain, worried, need_money, try_other, other), or null.';

create function public.kid_save_reflection(p_request_id bigint, p_text text, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_acct uuid := public.kid_account();
  v_text text := nullif(btrim(coalesce(p_text, '')), '');
  v_reason text := nullif(btrim(coalesce(p_reason, '')), '');
begin
  if not exists (select 1 from public.requests r
                  where r.id = p_request_id and r.account_id = v_acct
                    and r.type = 'move' and r.from_vehicle = 'stock') then
    raise exception 'That isn''t one of your fund sales.' using errcode = '42501';
  end if;
  if not public.feature_enabled('reflection', v_acct) then
    raise exception 'Why did you sell? isn''t switched on for you yet.' using errcode = '42501';
  end if;
  if v_reason is not null and v_reason not in ('keep_gain', 'worried', 'need_money', 'try_other', 'other') then
    raise exception 'Tap one of the reasons, or type why.';
  end if;
  if v_text is null and v_reason is null then
    raise exception 'Tap a reason or type why, or tap Skip.';
  end if;
  if char_length(coalesce(v_text, '')) > 300 then
    raise exception 'Keep it to 300 letters or fewer.';
  end if;
  if exists (select 1 from public.sell_reflections s where s.request_id = p_request_id) then
    raise exception 'You already said why you sold.';
  end if;
  insert into public.sell_reflections (request_id, account_id, reflection, reason)
  values (p_request_id, v_acct, v_text, v_reason);
end;
$$;
comment on function public.kid_save_reflection(bigint, text, text) is
  'Block 2, S4: her reason (one of five, or none) and her words (optional when she tapped a reason) on why she sold.';
revoke all on function public.kid_save_reflection(bigint, text, text) from public, anon, authenticated, service_role;
grant execute on function public.kid_save_reflection(bigint, text, text) to authenticated;

-- The app that is live while the database changes still calls the old two-argument version: it
-- now goes through the new one, with no reason (the same refusal as before for empty words).
create or replace function public.kid_save_reflection(p_request_id bigint, p_text text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if btrim(coalesce(p_text, '')) = '' then
    raise exception 'Type why, or tap Skip.';
  end if;
  perform public.kid_save_reflection(p_request_id, p_text, null);
end;
$$;

create or replace function public.kid_reflections(p_account_id uuid)
returns jsonb
language plpgsql stable
security definer
set search_path = ''
as $$
begin
  if p_account_id is null or not coalesce(public.can_read_account(p_account_id), false) then
    raise exception 'You can only see your own reflections.' using errcode = '42501';
  end if;
  return coalesce((select jsonb_agg(jsonb_build_object('request_id', s.request_id, 'text', s.reflection,
                                                       'reason', s.reason, 'created_at', s.created_at)
                                    order by s.created_at desc, s.request_id desc)
                     from public.sell_reflections s where s.account_id = p_account_id), '[]'::jsonb);
end;
$$;

-- 2. The learning lines -----------------------------------------------------------------------------------------

-- About how many units a sale of this amount would sell at the latest stored close, rounded down
-- the way settle_trades rounds a sale by amount. Read-only; the sale itself happens at the next close.
create function public.kid_sale_units(p_account_id uuid, p_fund_id text, p_amount_cents bigint)
returns jsonb
language plpgsql stable
security definer
set search_path = ''
as $$
declare
  v_close numeric;
  v_day date;
begin
  if p_account_id is null or not coalesce(public.can_read_account(p_account_id), false) then
    raise exception 'You can only see your own account.' using errcode = '42501';
  end if;
  if p_amount_cents is null or p_amount_cents <= 0 then
    return null;
  end if;
  select fp.close, fp.price_date into v_close, v_day
    from public.fund_prices fp
   where fp.fund_id = p_fund_id and fp.price_date <= public.app_today()
   order by fp.price_date desc limit 1;
  if v_close is null then
    return null;
  end if;
  return jsonb_build_object('units', trim_scale(public.round_down_units(p_amount_cents / 100.0 / v_close)),
                            'close', trim_scale(v_close), 'close_date', v_day);
end;
$$;
comment on function public.kid_sale_units(uuid, text, bigint) is
  'Block 2, S4: about how many units a sale of this amount would sell at the latest stored close, rounded down as settle_trades does. Read-only.';
revoke all on function public.kid_sale_units(uuid, text, bigint) from public, anon, authenticated, service_role;
grant execute on function public.kid_sale_units(uuid, text, bigint) to authenticated, service_role;

-- Each settled sale: the money it put in her savings and what its units had cost (her two ledger
-- lines, trade:<request>:savings and trade:<request>:fund), what she asked for, whether the price
-- fell so it sold everything (settle_trades' note), and whether its close was later fixed.
create function public.kid_sale_results(p_account_id uuid)
returns jsonb
language plpgsql stable
security definer
set search_path = ''
as $$
begin
  if p_account_id is null or not coalesce(public.can_read_account(p_account_id), false) then
    raise exception 'You can only see your own account.' using errcode = '42501';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'request_id', r.id,
             'sold_cents', sv.amount_cents,
             'cost_cents', -fd.amount_cents,
             'asked_cents', r.amount_cents,
             'price_fell', coalesce(fd.note like '%The price fell, so%', false),
             'fixed', exists (select 1 from public.transactions c
                               where c.account_id = r.account_id and c.type = 'correction'
                                 and c.posting_key like 'fix:close:%:' || r.id || '%'))
             order by r.id)
      from public.requests r
      join public.transactions sv on sv.account_id = r.account_id and sv.posting_key = 'trade:' || r.id || ':savings'
      join public.transactions fd on fd.account_id = r.account_id and fd.posting_key = 'trade:' || r.id || ':fund'
     where r.account_id = p_account_id and r.type = 'move' and r.from_vehicle = 'stock' and r.status = 'settled'),
    '[]'::jsonb);
end;
$$;
comment on function public.kid_sale_results(uuid) is
  'Block 2, S4: each settled sale''s money in and the cost of its units, from her ledger lines; whether the price fell so it sold everything; whether its close was fixed. Read-only.';
revoke all on function public.kid_sale_results(uuid) from public, anon, authenticated, service_role;
grant execute on function public.kid_sale_results(uuid) to authenticated, service_role;

-- "View as": parent_view from 20261103000000_rate_help.sql (1 change: kid_sale_results).
create or replace function public.parent_view(p_account uuid, p_read text, p_args jsonb default '{}'::jsonb)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  a jsonb := coalesce(p_args, '{}'::jsonb);
  r jsonb;
begin
  perform public.require_parent();
  if p_account is null or not exists (select 1 from public.accounts x where x.id = p_account) then
    raise exception 'There''s no account to view.';
  end if;

  case p_read
    when 'account' then
      select jsonb_build_object('account_id', x.id, 'name', x.name, 'is_test', x.is_test)
        into r from public.accounts x where x.id = p_account;
    when 'app_today' then
      r := to_jsonb(public.app_today());
    -- Her Home: the same rows her app reads from these views and her notices.
    when 'balances' then
      select to_jsonb(b) into r from public.account_balances b where b.account_id = p_account;
    when 'home_gics' then
      select coalesce(jsonb_agg(to_jsonb(g) order by g.maturity_date, g.gic_id), '[]'::jsonb) into r
        from public.gic_positions g
       where g.account_id = p_account
         and (g.status = 'active' or (g.status = 'matured' and g.maturity_choice is null));
    when 'unread_notices' then
      select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'type', n.type, 'title', n.title, 'body', n.body,
                                                   'related_gic_id', n.related_gic_id)
                                order by n.created_at desc, n.id desc), '[]'::jsonb) into r
        from public.notifications n where n.account_id = p_account and n.read_at is null;
    when 'unread_count' then
      r := to_jsonb((select count(*) from public.notifications n where n.account_id = p_account and n.read_at is null));
    when 'figures_updating' then
      r := to_jsonb(public.figures_updating(p_account));
    when 'feature_enabled' then
      r := to_jsonb(public.feature_enabled(a ->> 'p_feature', p_account));
    when 'current_rates' then
      select coalesce(jsonb_agg(to_jsonb(t) - 'ordinality' order by t.ordinality), '[]'::jsonb) into r
        from public.current_rates() with ordinality t;
    when 'fund_overview' then
      select coalesce(jsonb_agg(to_jsonb(t) - 'ordinality' order by t.ordinality), '[]'::jsonb) into r
        from public.fund_overview(p_account) with ordinality t;
    when 'my_activity' then
      select coalesce(jsonb_agg(to_jsonb(t) - 'ordinality' order by t.ordinality), '[]'::jsonb) into r
        from public.my_activity(p_account, coalesce((a ->> 'p_limit')::integer, 20),
                                (a ->> 'p_before_at')::timestamptz, a ->> 'p_before_key') with ordinality t;
    when 'my_notices' then
      select coalesce(jsonb_agg(to_jsonb(t) - 'ordinality' order by t.ordinality), '[]'::jsonb) into r
        from public.my_notices(p_account, coalesce((a ->> 'p_limit')::integer, 50),
                               (a ->> 'p_before_id')::bigint) with ordinality t;
    when 'my_questions' then
      select coalesce(jsonb_agg(to_jsonb(t) - 'ordinality' order by t.ordinality), '[]'::jsonb) into r
        from public.my_questions(p_account) with ordinality t;
    -- B4: her onboarding and her signed agreements.
    when 'onboarding_state' then
      r := public.onboarding_state(p_account);
    when 'my_agreements' then
      r := public.my_agreements(p_account);
    -- Stage 9: her goal card on Home (never the "Got it" marker).
    when 'kid_goal' then
      r := public.kid_goal(p_account);
    -- Stage 10: her look and her badges.
    when 'kid_look' then
      r := public.kid_look(p_account);
    when 'kid_badges' then
      r := public.kid_badges(p_account);
    -- Stage 11: the learning features, read exactly as she reads them.
    when 'kid_features' then
      r := public.kid_features(p_account);
    when 'kid_view_mode' then
      r := to_jsonb(public.kid_view_mode(p_account));
    when 'kid_statement_months' then
      r := public.kid_statement_months(p_account);
    when 'kid_statement' then
      r := public.kid_statement(p_account, (a ->> 'p_month')::date);
    when 'kid_what_if' then
      r := public.kid_what_if(p_account);
    when 'kid_market_compare' then
      r := public.kid_market_compare(p_account, a ->> 'p_range');
    when 'kid_inflation' then
      r := public.kid_inflation(p_account);
    -- 2026-10-26: the live figures in the Interest rate and Inflation ?s.
    when 'kid_rate_help' then
      r := public.kid_rate_help(p_account);
    when 'kid_reflections' then
      r := public.kid_reflections(p_account);
    -- Block 2, S4: what each of her sales got against what its units cost.
    when 'kid_sale_results' then
      r := public.kid_sale_results(p_account);
    -- Her Graphs.
    when 'graph_ranges' then
      r := public.graph_ranges(p_account);
    when 'daily_balances' then
      select coalesce(jsonb_agg(to_jsonb(t) - 'ordinality' order by t.ordinality), '[]'::jsonb) into r
        from public.daily_balances(p_account, (a ->> 'p_from')::date, (a ->> 'p_to')::date) with ordinality t;
    when 'growth_by_option' then
      select coalesce(jsonb_agg(to_jsonb(t) - 'ordinality' order by t.ordinality), '[]'::jsonb) into r
        from public.growth_by_option(p_account, (a ->> 'p_from')::date, (a ->> 'p_to')::date) with ordinality t;
    when 'money_in_vs_earned' then
      select coalesce(jsonb_agg(to_jsonb(t) - 'ordinality' order by t.ordinality), '[]'::jsonb) into r
        from public.money_in_vs_earned(p_account) with ordinality t;
    when 'my_mix' then
      select coalesce(jsonb_agg(to_jsonb(t) - 'ordinality' order by t.ordinality), '[]'::jsonb) into r
        from public.my_mix(p_account) with ordinality t;
    when 'gic_ladder' then
      select coalesce(jsonb_agg(to_jsonb(t) - 'ordinality' order by t.ordinality), '[]'::jsonb) into r
        from public.gic_ladder(p_account) with ordinality t;
    when 'fund_chart' then
      r := public.fund_chart(p_account, a ->> 'p_fund_id', (a ->> 'p_from')::date);
    else
      raise exception 'There''s no "%" to view.', p_read;
  end case;
  return r;
end;
$$;

revoke all on function public.parent_view(uuid, text, jsonb) from public, anon, authenticated, service_role;
grant execute on function public.parent_view(uuid, text, jsonb) to authenticated;

-- The replaced reflection functions keep the grants they had (restated).
revoke all on function public.kid_save_reflection(bigint, text) from public, anon, authenticated, service_role;
grant execute on function public.kid_save_reflection(bigint, text) to authenticated;
revoke all on function public.kid_reflections(uuid) from public, anon, authenticated, service_role;
grant execute on function public.kid_reflections(uuid) to authenticated;

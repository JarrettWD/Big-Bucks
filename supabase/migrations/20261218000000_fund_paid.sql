-- "You paid" on the fund graph (Dad, 2026-12-18): her average price per unit, read-only.
--
-- It uses the same average cost as a sale: the fund rows' amounts add up to the cost of the units
-- she holds, and a sale takes out cost in proportion to its units (settle_trades). So the average
-- here times the units sold is the cost her history shows ("Those units cost you …"), to the cent.
-- Units "Fix a close" added cost $0, so they lower the average, and a split divides it.
--
-- Costs are whole cents. With under $1.00 of cost left (a crumb after a sale), that rounding could
-- bend the average a long way, so the answer is null and the graph draws no line.
--
-- parent_view: from 20261202010000_selling_lines.sql (1 change: kid_fund_paid).

create function public.kid_fund_paid(p_account_id uuid, p_fund_id text)
returns jsonb
language plpgsql stable
security definer
set search_path = ''
as $$
begin
  if p_account_id is null or not coalesce(public.can_read_account(p_account_id), false) then
    raise exception 'You can only see your own account.' using errcode = '42501';
  end if;
  if not exists (select 1 from public.funds f where f.id = p_fund_id) then
    raise exception 'There''s no fund called %.', coalesce(p_fund_id, 'that');
  end if;
  return (
    select jsonb_build_object('paid_cents', round(fp.cost_cents / fp.units)::bigint,
                              'cost_cents', fp.cost_cents,
                              'units', trim_scale(fp.units))
      from public.fund_positions fp
     where fp.account_id = p_account_id and fp.fund_id = p_fund_id
       and fp.units > 0 and fp.cost_cents >= 100);
end;
$$;
comment on function public.kid_fund_paid(uuid, text) is
  'What she paid for one unit of a fund she holds, on average, to the nearest cent, with the cost and units it comes from; null if she holds none or under $1.00 of cost is left. Read-only.';
revoke all on function public.kid_fund_paid(uuid, text) from public, anon, authenticated, service_role;
grant execute on function public.kid_fund_paid(uuid, text) to authenticated, service_role;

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
    -- 2026-12-18: what she paid for one unit, on average (the dashed line on the fund graph).
    when 'kid_fund_paid' then
      r := public.kid_fund_paid(p_account, a ->> 'p_fund_id');
    else
      raise exception 'There''s no "%" to view.', p_read;
  end case;
  return r;
end;
$$;

revoke all on function public.parent_view(uuid, text, jsonb) from public, anon, authenticated, service_role;
grant execute on function public.parent_view(uuid, text, jsonb) to authenticated;

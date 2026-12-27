-- R1 (review fixes, docs/plans/review-fixes-plan.md): the Dashboard's "Cancel this trade" button.
-- parent_dashboard: from 20261019010000_audit2_prices.sql, with each alert's request number when it's a
-- trade that couldn't settle (trade_failed), so the screen can offer to cancel it.
CREATE OR REPLACE FUNCTION public.parent_dashboard()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_now timestamptz := public.app_now();
  v_today date := public.app_today();
  v_kids jsonb;
  v_expiring jsonb;
  v_moves jsonb;
  v_maturities jsonb;
  v_alerts jsonb;
  v_notices jsonb;
  v_holidays jsonb;
begin
  perform public.require_parent();

  select coalesce(jsonb_agg(jsonb_build_object(
           'account_id', a.id, 'kid', a.name, 'is_test', a.is_test,
           'total_worth_cents', b.total_worth_cents, 'savings_cents', b.savings_cents,
           'gic_cents', b.gic_cents, 'stock_value_cents', b.stock_value_cents,
           'net_deposits_cents', b.net_deposits_cents)
         order by a.is_test, a.name), '[]'::jsonb)
    into v_kids
    from public.accounts a join public.account_balances b on b.account_id = a.id;

  -- Requests running out of time.
  select coalesce(jsonb_agg(jsonb_build_object(
           'request_id', x.id, 'kid', x.name, 'is_test', x.is_test, 'type', x.type,
           'amount_cents', x.amount_cents, 'expires', public.fmt_moment(x.expires_at),
           'seconds_left', x.secs,
           'text', x.name || '''s ' || public.fmt_money(x.amount_cents) || ' '
                   || case x.type when 'deposit' then 'deposit' else 'withdrawal' end
                   || case when x.secs <= 0
                        then ' ran out of time ' || public.fmt_relative(x.expires_at) || '. Tonight''s run cancels it.'
                        else ' expires ' || public.fmt_relative(x.expires_at)
                             || ' (in ' || public.fmt_time_left(x.secs) || ').' end)
         order by x.expires_at, x.id), '[]'::jsonb)
    into v_expiring
    from (select r.id, r.type, r.amount_cents, r.expires_at, a.name, a.is_test,
                 floor(extract(epoch from r.expires_at - v_now))::bigint as secs
            from public.requests r join public.accounts a on a.id = r.account_id
           where r.status = 'pending' and r.type in ('deposit', 'withdraw')
             and r.expires_at <= v_now + interval '48 hours') x;

  select coalesce(jsonb_agg(jsonb_build_object(
           'request_id', r.id, 'kid', a.name, 'is_test', a.is_test, 'when', public.fmt_moment(r.created_at),
           'from_vehicle', r.from_vehicle, 'to_vehicle', r.to_vehicle, 'fund_id', r.fund_id,
           'gic_term', r.gic_term, 'amount_cents', r.amount_cents, 'sell_all', r.sell_all, 'status', r.status)
         order by r.created_at desc, r.id desc), '[]'::jsonb)
    into v_moves
    from public.requests r join public.accounts a on a.id = r.account_id
   where r.type = 'move' and r.created_at >= v_now - interval '14 days';

  select coalesce(jsonb_agg(jsonb_build_object(
           'gic_id', g.gic_id, 'kid', a.name, 'is_test', a.is_test,
           'amount_cents', h.principal_cents, 'interest_cents', g.interest_at_maturity_cents,
           'term_months', h.term_months, 'rate', h.rate,
           'matures', public.fmt_date(h.maturity_date), 'days_left', h.maturity_date - v_today,
           'waiting', g.choose_by is not null, 'choose_by', public.fmt_date(g.choose_by))
         order by (g.choose_by is null), h.maturity_date, g.gic_id), '[]'::jsonb)
    into v_maturities
    from public.gic_positions g
    join public.gic_holdings h on h.id = g.gic_id
    join public.accounts a on a.id = h.account_id
   where g.choose_by is not null
      or (h.status = 'active' and h.maturity_date <= v_today + 30);

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', al.id, 'kind', al.kind, 'kid', a.name, 'message', al.message,
           'since', public.fmt_moment(al.created_at), 'is_quiet', al.is_quiet,
           'request_id', case when al.kind = 'trade_failed' then (al.details ->> 'request_id')::bigint end)
         order by al.created_at desc, al.id desc), '[]'::jsonb)
    into v_alerts
    from public.alerts al left join public.accounts a on a.id = al.account_id
   where al.resolved_at is null;

  -- Notices grouped by what was announced (their keys end with the kid's account id).
  select coalesce(jsonb_agg(jsonb_build_object('title', g.title, 'sent', public.fmt_moment(g.sent), 'kids', g.kids)
                            order by g.sent desc), '[]'::jsonb)
    into v_notices
    from (select regexp_replace(n.dedupe_key, ':[^:]+$', '') as k, min(n.title) as title, min(n.created_at) as sent,
                 jsonb_agg(jsonb_build_object('kid', a.name, 'is_test', a.is_test,
                                              'read', public.fmt_moment(n.read_at))
                           order by a.is_test, a.name) as kids
            from public.notifications n join public.accounts a on a.id = n.account_id
           where n.type in ('rate_change', 'rate_live', 'cap_change', 'rule_change')
             and n.created_at >= v_now - interval '30 days'
           group by 1) g;

  -- Each market's holiday dates are covered through the end of its last year in an
  -- unbroken run of confirmed years from this year on.
  select coalesce(jsonb_agg(jsonb_build_object(
           'market', m.market, 'through', to_char(m.through, 'Mon FMDD, YYYY'),
           'text', upper(m.market::text) || ' holiday dates are confirmed only through '
                   || to_char(m.through, 'Mon FMDD, YYYY') || '. When the ' || upper(m.market::text)
                   || ' publishes its ' || (extract(year from m.through)::int + 1)
                   || ' calendar, ask Claude Code to add it.')
         order by m.market), '[]'::jsonb)
    into v_holidays
    from (select mk.market,
                 make_date(coalesce((select min(y.y) - 1
                                       from generate_series(extract(year from v_today)::int,
                                                            extract(year from v_today)::int + 10) y(y)
                                      where not exists (select 1 from public.market_holidays h
                                                         where h.market = mk.market and h.source_url <> 'Recorded by Dad in Big Bucks'
                                                           and extract(year from h.holiday_date) = y.y)
                                         or exists (select 1 from public.market_holidays h
                                                     where h.market = mk.market and h.source_url <> 'Recorded by Dad in Big Bucks' and not h.confirmed
                                                       and extract(year from h.holiday_date) = y.y)),
                                     extract(year from v_today)::int + 10), 12, 31) as through
            from (select distinct h.market from public.market_holidays h) mk) m
   where m.through <= v_today + 60;

  return jsonb_build_object(
    'now', public.fmt_moment(v_now),
    'kids', v_kids,
    'liability_cents', public.liability_total(),
    'waiting', jsonb_build_object(
      'requests', (select count(*) from public.requests r where r.status = 'pending' and r.type in ('deposit', 'withdraw')),
      'questions', (select count(*) from public.questions q where q.status = 'open')),
    'expiring', coalesce((select jsonb_agg(e) from jsonb_array_elements(v_expiring) e where not (e ->> 'is_test')::boolean), '[]'::jsonb),
    'expiring_test', coalesce((select jsonb_agg(e) from jsonb_array_elements(v_expiring) e where (e ->> 'is_test')::boolean), '[]'::jsonb),
    'moves', v_moves,
    'maturities', v_maturities,
    'alerts', coalesce((select jsonb_agg(e) from jsonb_array_elements(v_alerts) e where not (e ->> 'is_quiet')::boolean), '[]'::jsonb),
    'alerts_quiet', coalesce((select jsonb_agg(e) from jsonb_array_elements(v_alerts) e where (e ->> 'is_quiet')::boolean), '[]'::jsonb),
    'notices', v_notices,
    'holidays', v_holidays);
end;
$function$;
revoke all on function public.parent_dashboard() from public, anon, authenticated, service_role;
grant execute on function public.parent_dashboard() to authenticated;

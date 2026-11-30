-- Stage 12 block 1, item 6: the "Record a market closure" screen's preview.
--
-- parent_change_preview gains two actions, record_market_closure and record_early_close. Each
-- runs the real (logged) function with in_preview() on, captures the girls' notices, the log line
-- and which waiting trades move, then always rolls it all back, exactly as the Settings previews
-- do. Nothing reaches outside the database. record_market_closure and record_early_close are
-- unchanged (audit 3). No money function changes.
--
-- The function below is 20261014000000_settings_screen.sql's version with only the new branch,
-- its four variables and the action list changed.

create or replace function public.parent_change_preview(p_action text, p_args jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_was text := coalesce(current_setting('bigbucks.preview', true), '');
  v_today date := public.app_today();
  v_args jsonb := coalesce(p_args, '{}'::jsonb);
  v_last_notice bigint;
  v_last_action bigint;
  v_mark bigint;
  v_id bigint;
  v_key text;
  v_effective date;
  v_end date;
  v_before text;
  v_vehicle public.vehicle;
  v_term integer;
  v_old numeric;
  v_s public.settings;
  v_r public.rates;
  v_problem text;
  v_notices jsonb := '[]'::jsonb;
  v_facts jsonb;
  v_summary text;
  v_market public.market;
  v_day date;
  v_closes time;
  v_staying jsonb;
begin
  perform public.require_parent();
  if p_action is null or p_action not in ('set_setting', 'add_rate', 'edit_note', 'edit_glossary', 'cancel_change',
                                          'record_market_closure', 'record_early_close') then
    raise exception 'There''s no preview for "%".', p_action;
  end if;

  select coalesce(max(n.id), 0) into v_last_notice from public.notifications n;
  select coalesce(max(pa.id), 0) into v_last_action from public.parent_actions pa;

  begin
    perform set_config('bigbucks.preview', 'on', true);

    if p_action = 'set_setting' then
      v_key := btrim(coalesce(v_args ->> 'key', ''));
      v_effective := nullif(v_args ->> 'effective_date', '')::date;
      v_before := coalesce(public.setting_on(v_key, coalesce(v_effective, v_today)),
                           case when v_key like 'feature:%' then 'off' end);  -- no switch yet means off
      v_id := public.set_setting(v_args ->> 'key', v_args ->> 'value', v_effective, v_args ->> 'note');
      select * into v_s from public.settings s where s.id = v_id;
      v_notices := public.preview_notices(v_last_notice, null);
      if v_s.key = 'request_expiry_days' and v_s.effective_date > v_today then
        select coalesce(max(n.id), 0) into v_mark from public.notifications n;
        perform public.send_expiry_notices(v_id);
        v_notices := v_notices || public.preview_notices(v_mark, public.fmt_date(v_s.effective_date));
      end if;
      if v_s.key like 'dividend_yield:%' and v_s.effective_date > v_today then
        select coalesce(max(n.id), 0) into v_mark from public.notifications n;
        perform public.send_rate_notices(v_s.effective_date);
        v_notices := v_notices || public.preview_notices(v_mark, public.fmt_date(v_s.effective_date), null,
                                                         'yield_live:' || v_id || ':%');
      end if;
      v_facts := jsonb_build_object('before', public.setting_text(v_s.key, v_before),
                                    'after', public.setting_text(v_s.key, v_s.value),
                                    'from', public.fmt_date(v_s.effective_date));

    elsif p_action = 'add_rate' then
      if coalesce(v_args ->> 'vehicle', '') not in ('savings', 'gic') then
        raise exception 'Rates are only for savings and GICs.';
      end if;
      if coalesce(v_args ->> 'rate', '') !~ '^\d{1,2}(\.\d+)?$' then
        raise exception 'Type the rate as a percent, like 2.5.';
      end if;
      v_vehicle := (v_args ->> 'vehicle')::public.vehicle;
      v_term := nullif(v_args ->> 'gic_term', '')::integer;
      v_effective := coalesce(nullif(v_args ->> 'effective_date', '')::date, v_today + 7);
      v_end := nullif(v_args ->> 'end_date', '')::date;
      -- The rate before the change, as her notice words it.
      v_old := (public.rate_on(v_vehicle, v_term, v_effective - 1)).rate;
      v_id := public.add_rate(v_vehicle, v_term, (v_args ->> 'rate')::numeric, v_effective,
                              v_args ->> 'note', v_end);
      select * into v_r from public.rates r where r.id = v_id;
      v_notices := public.preview_notices(v_last_notice, null);
      if v_r.effective_date > v_today then
        select coalesce(max(n.id), 0) into v_mark from public.notifications n;
        perform public.send_rate_notices(v_r.effective_date);
        v_notices := v_notices || public.preview_notices(v_mark, public.fmt_date(v_r.effective_date), v_id);
      end if;
      if v_r.is_special then
        select coalesce(max(n.id), 0) into v_mark from public.notifications n;
        perform public.send_rate_notices(v_r.end_date + 1);
        v_notices := v_notices || public.preview_notices(v_mark, public.fmt_date(v_r.end_date + 1), v_id);
      end if;
      v_facts := jsonb_build_object(
        'what', case when v_r.vehicle = 'savings' then 'Savings' else public.term_label(v_r.gic_term) || ' GIC' end,
        'before', case when v_old is not null then public.fmt_rate(v_old) end,
        'after', public.fmt_rate(v_r.rate),
        'from', public.fmt_date(v_r.effective_date),
        'special', v_r.is_special,
        'to', case when v_r.is_special then public.fmt_date(v_r.end_date) end,
        'back_to', case when v_r.is_special
                        then public.fmt_rate((public.rate_on(v_r.vehicle, v_r.gic_term, v_r.end_date + 1)).rate) end);

    elsif p_action = 'cancel_change' then
      v_id := public.cancel_change(v_args ->> 'kind', nullif(v_args ->> 'id', '')::bigint, v_args ->> 'note');
      v_notices := public.preview_notices(v_last_notice, null);

    elsif p_action in ('record_market_closure', 'record_early_close') then
      -- What the screen sends: {market: nyse | tsx, date: YYYY-MM-DD, closes_at: HH:MM (early close
      -- only, Toronto time), note}. Anything else gets a plain message, never a cast error.
      if coalesce(v_args ->> 'market', '') not in ('nyse', 'tsx') then
        raise exception 'Choose the market: New York or Toronto.';
      end if;
      if coalesce(v_args ->> 'date', '') !~ '^\d{4}-\d{2}-\d{2}$' then
        raise exception 'Choose the day.';
      end if;
      v_market := (v_args ->> 'market')::public.market;
      v_day := (v_args ->> 'date')::date;
      if p_action = 'record_market_closure' then
        perform public.record_market_closure(v_market, v_day, v_args ->> 'note');
      else
        if coalesce(v_args ->> 'closes_at', '') !~ '^([01]\d|2[0-3]):[0-5]\d$' then
          raise exception 'Choose the time it closed (Toronto time).';
        end if;
        v_closes := (v_args ->> 'closes_at')::time;
        perform public.record_early_close(v_market, v_day, v_closes, v_args ->> 'note');
      end if;
      v_notices := public.preview_notices(v_last_notice, null);
      -- Each girl's trade that moves to the next close, with her notice word for word.
      v_facts := jsonb_build_object('moving', coalesce((
        select jsonb_agg(jsonb_build_object(
                 'request_id', r.id, 'kid', a.name, 'is_test', a.is_test, 'fund', f.name,
                 'side', case when r.from_vehicle = 'stock' then 'sell' else 'buy' end,
                 'amount_cents', r.amount_cents, 'sell_all', r.sell_all,
                 'title', n.title, 'body', n.body)
               order by a.is_test, a.name, r.id)
          from public.notifications n
          join public.requests r on r.id = n.related_request_id
          join public.accounts a on a.id = r.account_id
          join public.funds f on f.id = r.fund_id
         where n.id > v_last_notice), '[]'::jsonb));
      -- An early close: the trades asked for before it still happen at it.
      if p_action = 'record_early_close' then
        select coalesce(jsonb_agg(jsonb_build_object(
                 'request_id', r.id, 'kid', a.name, 'is_test', a.is_test, 'fund', f.name,
                 'side', case when r.from_vehicle = 'stock' then 'sell' else 'buy' end,
                 'amount_cents', r.amount_cents, 'sell_all', r.sell_all)
               order by a.is_test, a.name, r.id), '[]'::jsonb)
          into v_staying
          from public.requests r
          join public.funds f on f.id = r.fund_id
          join public.accounts a on a.id = r.account_id
         where r.status = 'pending' and r.type = 'move' and f.market = v_market
           and (public.next_close(f.market, r.created_at) at time zone 'America/Toronto')::date = v_day;
        v_facts := v_facts || jsonb_build_object('staying', v_staying);
      end if;

    elsif p_action = 'edit_note' then
      select n.body into v_before from public.notes n where n.id = nullif(v_args ->> 'note_id', '')::bigint;
      perform public.edit_note(nullif(v_args ->> 'note_id', '')::bigint, v_args ->> 'body');
      v_facts := jsonb_build_object('before', v_before, 'after', btrim(v_args ->> 'body'));

    else
      select g.kid_text into v_before from public.glossary g where g.term = v_args ->> 'term';
      perform public.edit_glossary(v_args ->> 'term', v_args ->> 'text');
      v_facts := jsonb_build_object('before', v_before, 'after', btrim(v_args ->> 'text'));
    end if;

    select pa.summary into v_summary from public.parent_actions pa
     where pa.id > v_last_action order by pa.id desc limit 1;
    raise exception 'preview only' using errcode = 'BB000';
  exception
    when sqlstate 'BB000' then v_problem := null;
    when others then
      v_problem := sqlerrm;
      v_notices := '[]'::jsonb;
      v_facts := null;
      v_summary := null;
  end;
  perform set_config('bigbucks.preview', v_was, true);

  return jsonb_build_object('problem', v_problem, 'summary', v_summary, 'notices', v_notices, 'facts', v_facts);
end;
$$;
comment on function public.parent_change_preview(text, jsonb) is
  'Settings and Record a market closure: what a change would do (the real action, rolled back, in_preview on). Parent with MFA only.';

revoke all on function public.parent_change_preview(text, jsonb) from public, anon, authenticated, service_role;
grant execute on function public.parent_change_preview(text, jsonb) to authenticated;

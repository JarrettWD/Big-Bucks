-- R2, Half A (docs/plans/r2-build-plan.md; Dad and Moose, Dec 11):
--   * Fix a close types the close twice: correct_fund_price takes the close and the close again, and
--     refuses a missing repeat or a mismatch before anything is read or changed. The old four-argument
--     function is dropped, so nothing can skip the check.
--   * Anything unexpected while fixing (a unique-key clash, a check rule, a bug) comes back as "This fix
--     couldn't be saved. Nothing changed. Ask Buck." with the fund and day; the database's own words go in
--     the error's detail. Dad's own plain refusals (P0001) pass through unchanged. Nothing is saved.
--   * Until Half B (revisions) is built, a second fix of a close to a different value that would post
--     anything is refused in plain words, and close_fix_preview says so ('blocked') before he presses Yes.
--     A second fix where nothing changes for anyone still works, as before.

drop function public.correct_fund_price(text, date, numeric, text);

-- correct_fund_price: from 20261114000000_fix_dividends.sql. Changes: the p_close_again argument and its
-- checks; v_refixed and its refusal; the posting part inside a begin … exception block.
create function public.correct_fund_price(p_fund_id text, p_date date, p_close numeric, p_close_again numeric,
                                          p_note text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_fund public.funds;
  v_old public.fund_prices;
  v_a jsonb;
  v_key text;
  v_at timestamptz := public.savings_moment(public.app_now());
  v_body text;
  v_trades integer := 0;
  v_dividends integer := 0;
  v_same integer := 0;
  v_done jsonb := '[]'::jsonb;
  v_parts text[] := '{}';
  v_head text;
  v_refixed boolean;
  v_state text;
  v_error text;
begin
  perform public.require_parent();
  -- R2: the close typed twice, checked before anything is read or changed.
  if p_close_again is null then
    raise exception 'Type the close again, so a slip can''t change it.';
  end if;
  if p_close is distinct from p_close_again then
    raise exception 'The two closes don''t match, so nothing was saved. Type it again carefully.';
  end if;
  perform pg_advisory_xact_lock(hashtext('close:' || p_fund_id || ':' || p_date));
  select * into v_fund from public.funds f where f.id = p_fund_id;
  if not found then
    raise exception 'There''s no fund called "%".', p_fund_id;
  end if;
  select * into v_old from public.fund_prices fp where fp.fund_id = p_fund_id and fp.price_date = p_date for update;
  if not found then
    raise exception 'There''s no close stored for % on %.', v_fund.name, public.fmt_date(p_date);
  end if;
  if p_close is null or p_close <= 0 or p_close <> round(p_close, 8) then
    raise exception 'A close is a price above $0, with at most 8 decimal places.';
  end if;
  -- The same value confirms a close that isn't final yet.
  if p_close = v_old.close and v_old.fetched_at >= public.close_ready_at(v_fund.market, p_date) then
    raise exception 'That''s the close already stored, and it''s already final.';
  end if;
  if btrim(coalesce(p_note, '')) = '' then
    raise exception 'Say where the right close comes from, so the fix explains itself.';
  end if;
  if public.app_now() < public.close_time(v_fund.market, p_date) then
    raise exception 'The market hasn''t closed yet that day, so there''s no final close to type in.';
  end if;
  if public.app_now() < public.close_ready_at(v_fund.market, p_date) then
    raise exception 'The % close for % is confirmed at 9:00 pm Alberta time, so wait until then to fix it.',
      v_fund.name, public.fmt_date(p_date);
  end if;

  -- R2 (until revisions are built): was this close already fixed to a different value?
  v_refixed := exists (select 1 from public.fund_price_corrections c
                        where c.fund_id = p_fund_id and c.price_date = p_date and c.new_close <> c.old_close);

  -- R2: anything unexpected from here on comes back in plain words, and nothing is saved.
  begin
  -- Everything that used the close, in her favour.
  if p_close <> v_old.close then
    for v_a in select a from public.close_fix_adjustments(p_fund_id, p_date, p_close) a loop
      if v_a ->> 'kind' = 'no_change' then
        v_same := v_same + 1;
        v_done := v_done || v_a;
        continue;
      end if;
      if v_refixed then
        raise exception 'This close was already fixed once. Fixing it again needs a change that''s coming soon; nothing was saved. Ask Buck.';
      end if;
      perform 1 from public.accounts ac where ac.id = (v_a ->> 'account_id')::uuid for update;
      v_key := 'fix:close:' || p_fund_id || ':' || p_date || ':'
               || case when v_a ->> 'kind' = 'dividend' then 'dividend:' || (v_a ->> 'account_id')
                       else v_a ->> 'request_id' end;

      if v_a ->> 'vehicle' = 'stock' then
        -- Units, at no cost, on the fund side.
        if (v_a ->> 'extra_units')::numeric > 0 then
          insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, units,
                                           posting_key, effective_at, note, corrects_id)
          values ((v_a ->> 'account_id')::uuid, 'stock', p_fund_id, 'correction', 0, (v_a ->> 'extra_units')::numeric,
                  v_key, public.app_now(), v_a ->> 'note', (v_a ->> 'line_id')::bigint);
        end if;
        -- The dividends those units would have earned since the trade (Dad, 2026-11-14).
        if coalesce((v_a ->> 'dividend_cents')::bigint, 0) > 0 then
          insert into public.transactions (account_id, vehicle, type, amount_cents, posting_key,
                                           effective_at, note, corrects_id, counts_as)
          values ((v_a ->> 'account_id')::uuid, 'savings', 'correction',
                  (v_a ->> 'dividend_cents')::bigint + (v_a ->> 'dividend_interest_cents')::bigint,
                  v_key || ':dividends', v_at, v_a ->> 'note', (v_a ->> 'line_id')::bigint, 'earned');
        end if;
        -- And any missing money for a sale by amount.
        if (v_a ->> 'cents')::bigint > 0 then
          insert into public.transactions (account_id, vehicle, type, amount_cents, posting_key,
                                           effective_at, note, corrects_id, counts_as)
          values ((v_a ->> 'account_id')::uuid, 'savings', 'correction',
                  (v_a ->> 'cents')::bigint + (v_a ->> 'interest_cents')::bigint,
                  v_key || ':money', v_at, v_a ->> 'note', (v_a ->> 'savings_line')::bigint, 'earned');
        end if;
      else
        -- Money, with the interest it would have earned, in savings.
        insert into public.transactions (account_id, vehicle, type, amount_cents, posting_key,
                                         effective_at, note, corrects_id, counts_as)
        values ((v_a ->> 'account_id')::uuid, 'savings', 'correction',
                (v_a ->> 'cents')::bigint + (v_a ->> 'interest_cents')::bigint,
                v_key, v_at, v_a ->> 'note', (v_a ->> 'line_id')::bigint, 'earned');
      end if;

      -- Her notice: money first; the units and the working are under "How was this calculated?".
      v_body := 'The ' || v_fund.name || ' fund''s ' || public.fmt_date(p_date) || ' close was really '
                || public.fmt_money(p_close * 100) || ', not ' || public.fmt_money(v_old.close * 100) || ', so your '
                || case v_a ->> 'kind'
                     when 'buy' then 'buy should have got a little more. We added the missing bit'
                                     || case when coalesce((v_a ->> 'dividend_cents')::bigint, 0) > 0
                                             then ' and the dividends it would have earned' else '' end
                                     || ' — ' || (v_a ->> 'worth')
                     when 'sale' then 'sale should have used a little less of your fund. We put the extra back'
                                      || case when coalesce((v_a ->> 'dividend_cents')::bigint, 0) > 0
                                              then ' and the dividends it would have earned' else '' end
                                      || ' — ' || (v_a ->> 'worth')
                     when 'sale_all' then 'sale should have paid a little more. We added the missing money'
                                          || case when (v_a ->> 'interest_cents')::bigint > 0
                                                  then ' and the interest it would have earned' else '' end
                                          || ' — ' || (v_a ->> 'worth')
                     else 'dividend should have been a little more. We added the missing money'
                          || case when (v_a ->> 'interest_cents')::bigint > 0
                                  then ' and the interest it would have earned' else '' end
                          || ' — ' || (v_a ->> 'worth')
                   end
                || '. A fix like this can only add, never take away.';
      perform public.notify((v_a ->> 'account_id')::uuid, 'correction', 'A price was fixed', v_body, v_key,
                            p_request_id => (v_a ->> 'request_id')::bigint);
      if v_a ->> 'kind' = 'dividend' then
        v_dividends := v_dividends + 1;
      else
        v_trades := v_trades + 1;
      end if;
      v_done := v_done || v_a;
    end loop;
  end if;

  insert into public.fund_price_corrections (fund_id, price_date, old_close, new_close, note, corrected_by)
  values (p_fund_id, p_date, v_old.close, p_close, btrim(p_note), auth.uid());
  perform set_config('bigbucks.price_fix', 'on', true);
  update public.fund_prices set close = p_close, fetched_at = public.app_now()
   where fund_id = p_fund_id and price_date = p_date;
  perform set_config('bigbucks.price_fix', '', true);

  if v_trades > 0 then
    v_parts := v_parts || (v_trades || ' trade' || case when v_trades > 1 then 's' else '' end || ' corrected');
  end if;
  if v_dividends > 0 then
    v_parts := v_parts || (v_dividends || ' dividend' || case when v_dividends > 1 then 's' else '' end || ' corrected');
  end if;
  if v_same > 0 then
    v_parts := v_parts || (v_same || ' left as ' || case when v_same > 1 then 'they were' else 'it was' end
                           || ': no change (in her favour)');
  end if;
  v_head := case when p_close = v_old.close then 'Confirmed the ' else 'Fixed the ' end || v_fund.name || ' close for '
            || public.fmt_date(p_date) || ': ' || public.fmt_money4(v_old.close * 100) || ' → '
            || public.fmt_money4(p_close * 100) || '.';
  perform public.log_parent_action('correct_fund_price', null, null,
    v_head || case when cardinality(v_parts) > 0 then ' ' || array_to_string(v_parts, '; ') || '.' else '' end,
    jsonb_build_object('fund_id', p_fund_id, 'price_date', p_date, 'old_close', v_old.close,
                       'new_close', p_close, 'note', btrim(p_note), 'adjustments', v_done));
exception
    -- His own plain refusals (raise exception, P0001) keep their words.
    when raise_exception then
      raise;
    when others then
      get stacked diagnostics v_state = returned_sqlstate, v_error = message_text;
      raise exception 'This fix couldn''t be saved. Nothing changed. Ask Buck. (The % fund, %.)',
        v_fund.name, public.fmt_date(p_date)
        using detail = v_state || ': ' || v_error;
  end;
end;
$$;

comment on function public.correct_fund_price(text, date, numeric, numeric, text) is
  'Parent only: fixes a stored close (typed twice) and, in her favour, every trade and dividend that used it (or confirms a close that isn''t final yet). Logged.';
revoke all on function public.correct_fund_price(text, date, numeric, numeric, text) from public, anon, authenticated, service_role;
grant execute on function public.correct_fund_price(text, date, numeric, numeric, text) to authenticated;

-- close_fix_preview: from 20261113030000_fix_close_screen.sql. One change: 'blocked', when it applies.
create or replace function public.close_fix_preview(p_fund_id text, p_date date, p_close numeric)
returns jsonb
language plpgsql stable
security definer
set search_path = ''
as $$
declare
  v_fund public.funds;
  v_old public.fund_prices;
begin
  perform public.require_parent();
  select * into v_fund from public.funds f where f.id = p_fund_id;
  if not found then
    raise exception 'There''s no fund called "%".', p_fund_id;
  end if;
  if p_date is null then
    raise exception 'Choose the day of the close.';
  end if;
  select * into v_old from public.fund_prices fp where fp.fund_id = p_fund_id and fp.price_date = p_date;
  if not found then
    raise exception 'There''s no close stored for % on %.', v_fund.name, public.fmt_date(p_date);
  end if;
  if p_close is not null and (p_close <= 0 or p_close <> round(p_close, 8)) then
    raise exception 'A close is a price above $0, with at most 8 decimal places.';
  end if;
  return jsonb_build_object(
    'fund_id', p_fund_id, 'fund_name', v_fund.name, 'date', p_date, 'day_words', public.fmt_date(p_date),
    'old_close', v_old.close, 'old_close_words', public.fmt_money4(v_old.close * 100),
    'fetched_at', v_old.fetched_at, 'fetched_words', public.fmt_moment(v_old.fetched_at),
    'final', public.final_close(p_fund_id, p_date) is not null,
    'new_close', p_close,
    'new_close_words', case when p_close is not null then public.fmt_money4(p_close * 100) end,
    'adjustments', case when p_close is null or p_close = v_old.close then '[]'::jsonb
                        else coalesce((select jsonb_agg(a || jsonb_build_object(
                               'kid_name', (select ac.name from public.accounts ac where ac.id = (a ->> 'account_id')::uuid)))
                               from public.close_fix_adjustments(p_fund_id, p_date, p_close) a), '[]'::jsonb) end)
    -- R2 (until revisions are built): a second fix that would post anything can't be saved yet. Only
    -- there when it applies, so the preview's shape is otherwise unchanged.
    || case when p_close is not null and p_close <> v_old.close
                 and exists (select 1 from public.fund_price_corrections c
                              where c.fund_id = p_fund_id and c.price_date = p_date and c.new_close <> c.old_close)
                 and exists (select 1 from public.close_fix_adjustments(p_fund_id, p_date, p_close) a
                              where a ->> 'kind' <> 'no_change')
            then jsonb_build_object('blocked', 'This close was already fixed once. Fixing it again needs a change '
                                               || 'that''s coming soon; nothing was saved. Ask Buck.')
            else '{}'::jsonb end;
end;
$$;
comment on function public.close_fix_preview(text, date, numeric) is
  'Parent only: the stored close (p_close null), or what "Fix a close" would change trade by trade. Changes nothing.';
revoke all on function public.close_fix_preview(text, date, numeric) from public, anon, authenticated, service_role;
grant execute on function public.close_fix_preview(text, date, numeric) to authenticated;

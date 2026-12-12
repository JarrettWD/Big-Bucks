-- Fable review 3, F5 (Moose, Dec 12): dividends when two different closes are fixed for the same kid.
-- A dividend could end up short of what one correct history pays when both a buy's close and the
-- quarter-end close it earned a dividend at were fixed, in either order (close_fix_two_closes_test: 462¢
-- where one correct history pays 475¢). Two causes, both from Nov 14:
--   * fixing a buy's close topped up its dividends at the close each was first paid at, missing a fix of
--     the quarter-end close;
--   * fixing a quarter-end close topped up the dividend for the units counted when it was paid, missing
--     units a fix of a buy's close added later.
-- Now every dividend a fix touches is topped up to one correct history: every unit she holds or should
-- have held that quarter (units fixes added count from their trade, as before: D4), at the quarter-end
-- close (a buy's fix uses the highest it has had, since a fix only adds), less everything she has had
-- for that dividend. To know that, close_fix_dividend_parts records what each fix added to each
-- dividend. One correct history is also what R2's revisions came to, so a first fix and every R2 known
-- answer are unchanged. Also F6: inside a fix, only refusals written for Dad (errcode BB001) keep their
-- words; any other comes back as "This fix couldn't be saved. Nothing changed. Ask Buck.". And F7: the
-- unused v_rev in close_fix_adjustments is gone.

-- 1. What each fix added to each dividend --------------------------------------------------------------

create table public.close_fix_dividend_parts (
  id                bigint generated always as identity primary key,
  close_fix_line_id bigint not null references public.close_fix_lines (id),
  dividend_id       bigint not null references public.transactions (id),
  cents             bigint not null check (cents > 0),
  interest_cents    bigint not null default 0 check (interest_cents >= 0),
  created_at        timestamptz not null default public.app_now(),
  constraint close_fix_dividend_parts_once unique (close_fix_line_id, dividend_id)
);
comment on table public.close_fix_dividend_parts is
  'F5: what each fix of a close (a close_fix_lines row) added to each dividend, so a later fix of any close adds only what''s still missing. Append-only. Parent only.';
create index close_fix_dividend_parts_dividend on public.close_fix_dividend_parts (dividend_id);
create trigger close_fix_dividend_parts_no_update_delete before update or delete on public.close_fix_dividend_parts
  for each row execute function public.reject_append_only_change();
create trigger close_fix_dividend_parts_no_truncate before truncate on public.close_fix_dividend_parts
  for each statement execute function public.reject_append_only_change();
alter table public.close_fix_dividend_parts enable row level security;
create policy close_fix_dividend_parts_read on public.close_fix_dividend_parts for select to authenticated
  using ((select public.is_parent()));
revoke all on public.close_fix_dividend_parts from public, anon, authenticated, service_role;
grant select on public.close_fix_dividend_parts to authenticated, service_role;
revoke all on sequence public.close_fix_dividend_parts_id_seq from public, anon, authenticated, service_role;

-- 2. Fill in the fixes already made ---------------------------------------------------------------------
-- A quarter-end fix's row names its dividend. A buy's or sale's row with dividend money added it to the
-- dividends paid before that fix, for quarters ending on or after the trade day; when there is exactly one,
-- it all went there. When there are several, the split can't be known from what was stored, so the
-- migration stops (as R2's backfill does on any doubt) and Buck works it out from the parent log.
create function private.close_fix_dividend_parts_backfill()
returns integer
language plpgsql
set search_path = ''
as $$
declare
  v_l public.close_fix_lines;
  v_trade_day date;
  v_ids bigint[];
  v_added integer := 0;
begin
  for v_l in select * from public.close_fix_lines l order by l.id loop
    continue when exists (select 1 from public.close_fix_dividend_parts p where p.close_fix_line_id = v_l.id);
    if v_l.kind = 'dividend' then
      continue when v_l.cents = 0;
      insert into public.close_fix_dividend_parts (close_fix_line_id, dividend_id, cents, interest_cents, created_at)
      values (v_l.id, v_l.dividend_id, v_l.cents, v_l.interest_cents, v_l.created_at);
      v_added := v_added + 1;
      continue;
    end if;
    continue when v_l.dividend_cents = 0;
    select public.edmonton_local(r.settled_at)::date into v_trade_day from public.requests r where r.id = v_l.request_id;
    select array_agg(t.id order by t.id) into v_ids from public.transactions t
     where t.account_id = v_l.account_id and t.fund_id = v_l.fund_id and t.type = 'dividend'
       and t.posting_key = 'dividend:' || split_part(t.posting_key, ':', 2) || ':' || v_l.fund_id || ':' || v_l.account_id
       and public.dividend_quarter_start(t.posting_key) - 1 >= v_trade_day
       and t.posted_at < v_l.created_at;
    if coalesce(cardinality(v_ids), 0) <> 1 then
      raise exception 'close_fix_dividend_parts backfill: the % fix of request % added %¢ of dividends to % dividends; ask Buck to split it from the parent log.',
        v_l.fund_id, v_l.request_id, v_l.dividend_cents, coalesce(cardinality(v_ids), 0);
    end if;
    insert into public.close_fix_dividend_parts (close_fix_line_id, dividend_id, cents, interest_cents, created_at)
    values (v_l.id, v_ids[1], v_l.dividend_cents, v_l.dividend_interest_cents, v_l.created_at);
    v_added := v_added + 1;
  end loop;
  return v_added;
end;
$$;
comment on function private.close_fix_dividend_parts_backfill() is
  'F5: fills in close_fix_dividend_parts for fixes made before it, from close_fix_lines. Raises when a fix''s dividend money can''t be put to one dividend.';
revoke all on function private.close_fix_dividend_parts_backfill() from public, anon, authenticated, service_role;

-- 3. What one correct history pays for a dividend ---------------------------------------------------

-- What one correct history pays for a dividend, and what she has had for it. Should: every unit she
-- holds or should have held that quarter (units fixes added count from their trade, D4), plus p_extra
-- from p_from, at p_close, or else at the highest close the quarter's last day has had (a fix only adds,
-- so her dividend already stands at the highest). Had: the dividend, plus every amount fixes added to it.
create function public.close_fix_dividend_gap(p_dividend_id bigint, p_close numeric, p_extra numeric, p_from date,
                                              out should bigint, out had bigint, out fixes integer,
                                              out paid_on date, out pay_day date)
language plpgsql stable
set search_path = ''
as $$
declare
  v_d public.transactions;
  v_market public.market;
  v_qstart date;
  v_qfrom date;
  v_last date;
  v_yield numeric;
  v_close numeric;
  v_ud record;
begin
  select * into v_d from public.transactions t where t.id = p_dividend_id and t.type = 'dividend';
  if not found then
    return;
  end if;
  select f.market into v_market from public.funds f where f.id = v_d.fund_id;
  v_qstart := public.dividend_quarter_start(v_d.posting_key);
  v_qfrom := (v_qstart - interval '3 months')::date;
  v_last := public.last_trading_day_before(v_market, v_qstart);
  pay_day := public.first_trading_day_from(v_market, v_qstart);
  paid_on := public.edmonton_local(v_d.effective_at)::date;
  v_yield := coalesce(public.setting_on('dividend_yield:' || v_d.fund_id, pay_day)::numeric, 0);
  v_close := coalesce(p_close, (select max(c) from public.day_closes(v_d.fund_id, v_last) c));
  if v_close is null then
    return;
  end if;
  select * into v_ud from public.dividend_unit_days(v_d.account_id, v_d.fund_id, v_qfrom, v_qstart - 1, v_last,
                                                    public.app_now(), p_extra, p_from);
  should := public.ceil_div(v_ud.unit_days_x_den * v_close * v_yield, 4 * (v_qstart - v_qfrom) * v_ud.den);
  select coalesce(sum(p.cents), 0), count(*) into had, fixes
    from public.close_fix_dividend_parts p where p.dividend_id = v_d.id;
  had := had + v_d.amount_cents;
end;
$$;
revoke all on function public.close_fix_dividend_gap(bigint, numeric, numeric, date) from public, anon, authenticated, service_role;

-- 4. close_fix_dividends: a new body (from 20261211000300's). Each dividend already paid is topped up to
-- what one correct history pays with the added units; v_after and the close it was paid at are gone.
drop function public.close_fix_dividends(uuid, text, numeric, date, text);
create function public.close_fix_dividends(p_account uuid, p_fund text, p_extra numeric, p_from date,
                                           out cents bigint, out interest_cents bigint, out words text,
                                           out parts jsonb)
language plpgsql stable
set search_path = ''
as $$
declare
  v_to date := public.edmonton_local(public.savings_moment(public.app_now()))::date - 1;
  v_d public.transactions;
  v_g record;
  v_miss bigint;
  v_exact numeric;
  v_int bigint;
begin
  cents := 0;
  interest_cents := 0;
  parts := '[]'::jsonb;
  if coalesce(p_extra, 0) <= 0 then
    return;
  end if;
  for v_d in
    select t.* from public.transactions t
     where t.account_id = p_account and t.fund_id = p_fund and t.type = 'dividend'
       and t.posting_key = 'dividend:' || split_part(t.posting_key, ':', 2) || ':' || p_fund || ':' || p_account
     order by t.id
  loop
    continue when public.dividend_quarter_start(v_d.posting_key) - 1 < p_from;
    select * into v_g from public.close_fix_dividend_gap(v_d.id, null, p_extra, p_from);
    continue when v_g.should is null;
    v_miss := v_g.should - v_g.had;
    continue when v_miss <= 0;
    v_exact := case when v_to >= v_g.paid_on then public.late_interest_exact(v_miss, v_g.paid_on, v_to) else 0 end;
    v_int := ceil(v_exact)::bigint;
    cents := cents + v_miss;
    interest_cents := interest_cents + v_int;
    parts := parts || jsonb_build_object('dividend_id', v_d.id, 'cents', v_miss, 'interest_cents', v_int);
    words := concat_ws(' ', words,
      'Your ' || public.fmt_date(v_g.pay_day) || ' dividend with those units would have been '
        || public.fmt_money(v_g.should) || '; you got ' || public.fmt_money(v_g.had) || ', so '
        || public.fmt_money(v_miss) || ' was added'
        || case when v_int > 0 then ', with ' || public.fmt_money(v_int) || ' of interest from '
                  || public.fmt_date(v_g.paid_on) || ' (' || public.fmt_money4(v_exact) || ', rounded up)' else '' end
        || '.');
  end loop;
end;
$$;
comment on function public.close_fix_dividends(uuid, text, numeric, date) is
  'Internal: what p_extra more units from p_from add to each dividend already paid, topped up to one correct history, with interest; parts says how much went to each dividend.';
revoke all on function public.close_fix_dividends(uuid, text, numeric, date) from public, anon, authenticated, service_role;

-- 5. close_fix_adjustments: from 20261211000300_close_fix_revisions.sql. Changes: the unused v_rev is
-- gone (F7); close_fix_dividends' new form, and its parts carried as dividend_parts; a quarter's
-- dividend at a fixed close uses close_fix_dividend_gap (F5); the split refusal has its own code, BB001 (F6).
create or replace function public.close_fix_adjustments(p_fund_id text, p_date date, p_new_close numeric)
returns setof jsonb
language plpgsql stable
set search_path = ''
as $$
declare
  v_fund public.funds;
  v_at timestamptz := public.savings_moment(public.app_now());
  v_to date;
  v_t record;
  v_should numeric;
  v_extra numeric;
  v_cents bigint;
  v_exact numeric;
  v_interest_exact numeric;
  v_interest bigint;
  v_from date;
  v_qstart date;
  v_label text;
  v_qfrom date;
  v_days integer;
  v_last date;
  v_yield numeric;
  v_new_amount bigint;
  v_old_need numeric;
  v_line text;
  v_div record;
  v_base text;
  v_given record;
  v_same_words text;
  v_kept jsonb;
  v_got bigint;
  v_fixes integer;
begin
  select * into v_fund from public.funds f where f.id = p_fund_id;
  v_to := public.edmonton_local(v_at)::date - 1;
  -- A split since the close would change the units owed: Buck works that one out by hand.
  if exists (select 1 from public.fund_splits s where s.fund_id = p_fund_id and s.split_date > p_date) then
    raise exception 'The % fund split after %, so this fix needs working out by hand. Ask Buck.',
      v_fund.name, public.fmt_date(p_date) using errcode = 'BB001';
  end if;
  v_line := 'The ' || v_fund.name || ' close for ' || public.fmt_date(p_date) || ' was fixed to '
            || public.fmt_money(p_new_close * 100) || '. ';

  -- Trades that settled at this close.
  for v_t in
    select r.id as request_id, r.account_id, r.amount_cents, r.sell_all, r.to_vehicle,
           fl.id as fund_line, fl.units, fl.unit_price, sl.id as savings_line, sl.amount_cents as savings_cents,
           sl.effective_at as savings_at
      from public.transactions fl
      join public.requests r on r.id = fl.request_id
      join public.transactions sl on sl.posting_key = 'trade:' || r.id || ':savings'
     where fl.fund_id = p_fund_id and fl.vehicle = 'stock' and fl.posting_key = 'trade:' || r.id || ':fund'
       and fl.effective_at = public.close_time(v_fund.market, p_date)
     order by r.id
  loop
    -- R2: what earlier fixes of this close already gave this trade (nothing before the first).
    v_base := 'fix:close:' || p_fund_id || ':' || p_date || ':' || v_t.request_id;
    select coalesce(sum(l.units), 0) as units, coalesce(sum(l.cents), 0) as cents, count(*) as n into v_given
      from public.close_fix_lines l
     where l.fund_id = p_fund_id and l.price_date = p_date and l.request_id = v_t.request_id;
    v_same_words := case when v_given.n > 0 then 'No change: an earlier fix already gave her more.'
                         else 'No change: this one was in her favour.' end;
    -- Only on a later fix, so a first fix's answer is exactly as before.
    v_kept := case when v_given.n > 0 then jsonb_build_object('kept', true) else '{}'::jsonb end;
    if v_t.to_vehicle = 'stock' then
      -- A buy: units = amount ÷ close, rounded up, less what she got and earlier fixes added.
      v_should := round(public.round_up_units(v_t.amount_cents / 100.0 / p_new_close), 8);
      v_extra := v_should - v_t.units - v_given.units;
      if v_extra <= 0 then
        return next jsonb_build_object('kind', 'no_change', 'side', 'buy', 'account_id', v_t.account_id,
          'request_id', v_t.request_id, 'got_units', v_t.units + v_given.units, 'should_units', v_should,
          'words', v_same_words) || v_kept;
        continue;
      end if;
      select * into v_div from public.close_fix_dividends(v_t.account_id, p_fund_id, v_extra, p_date);
      return next jsonb_build_object('kind', 'buy', 'side', 'buy', 'account_id', v_t.account_id,
        'request_id', v_t.request_id, 'line_id', v_t.fund_line, 'vehicle', 'stock',
        'got_units', v_t.units + v_given.units, 'should_units', v_should, 'extra_units', v_extra, 'cents', 0, 'interest_cents', 0,
        'dividend_cents', v_div.cents, 'dividend_interest_cents', v_div.interest_cents,
        'dividend_parts', v_div.parts,
        'worth', public.fix_worth_words(v_extra * p_new_close * 100 + v_div.cents + v_div.interest_cents),
        'words', 'Adds ' || public.fmt_units(v_extra) || ' units'
                   || case when v_div.cents > 0 then ' and the dividends they would have earned ('
                             || public.fix_cents_words(v_div.cents + v_div.interest_cents) || ')' else '' end || ', '
                   || public.fix_worth_words(v_extra * p_new_close * 100 + v_div.cents + v_div.interest_cents) || '.',
        'note', v_line || public.fmt_money(v_t.amount_cents) || ' ÷ ' || public.fmt_money(p_new_close * 100) || ' = '
                  || public.fmt_units(v_should) || ' units, rounded up; you got ' || public.fmt_units(v_t.units + v_given.units)
                  || ', so ' || public.fmt_units(v_extra) || ' more units were added.' || coalesce(' ' || v_div.words, ''));
      continue;
    end if;

    -- A sale. Too high a close was in her favour.
    if p_new_close <= v_t.unit_price then
      return next jsonb_build_object('kind', 'no_change', 'side', 'sell', 'account_id', v_t.account_id,
        'request_id', v_t.request_id, 'words', v_same_words) || v_kept;
      continue;
    end if;
    v_from := public.edmonton_local(v_t.savings_at)::date;
    v_old_need := case when v_t.sell_all then null
                       else public.round_down_units(v_t.amount_cents / 100.0 / v_t.unit_price) end;

    if not v_t.sell_all and v_old_need <= -v_t.units then
      -- By amount: she should have given up fewer units.
      v_should := round(public.round_down_units(v_t.amount_cents / 100.0 / p_new_close), 8);
      v_extra := -v_t.units - v_should - v_given.units;
      v_cents := greatest(greatest(ceil(v_should * p_new_close * 100)::bigint - v_t.savings_cents, 0) - v_given.cents, 0);
      v_interest_exact := case when v_cents > 0 and v_to >= v_from then public.late_interest_exact(v_cents, v_from, v_to) else 0 end;
      v_interest := ceil(v_interest_exact)::bigint;
      if v_extra <= 0 and v_cents = 0 then
        return next jsonb_build_object('kind', 'no_change', 'side', 'sell', 'account_id', v_t.account_id,
          'request_id', v_t.request_id, 'words', v_same_words) || v_kept;
        continue;
      end if;
      select * into v_div from public.close_fix_dividends(v_t.account_id, p_fund_id, greatest(v_extra, 0), p_date);
      return next jsonb_build_object('kind', 'sale', 'side', 'sell', 'account_id', v_t.account_id,
        'request_id', v_t.request_id, 'line_id', v_t.fund_line, 'savings_line', v_t.savings_line, 'vehicle', 'stock',
        'got_units', -v_t.units - v_given.units, 'should_units', v_should, 'extra_units', greatest(v_extra, 0),
        'cents', v_cents, 'interest_cents', v_interest,
        'dividend_cents', v_div.cents, 'dividend_interest_cents', v_div.interest_cents,
        'dividend_parts', v_div.parts,
        'worth', public.fix_worth_words(greatest(v_extra, 0) * p_new_close * 100 + v_cents + v_interest
                                        + v_div.cents + v_div.interest_cents),
        'words', 'Puts back ' || public.fmt_units(greatest(v_extra, 0)) || ' units'
                   || case when v_cents + v_div.cents > 0
                           then ' and adds ' || public.fix_cents_words(v_cents + v_interest + v_div.cents + v_div.interest_cents)
                           else '' end
                   || ', ' || public.fix_worth_words(greatest(v_extra, 0) * p_new_close * 100 + v_cents + v_interest
                                                     + v_div.cents + v_div.interest_cents) || '.',
        'note', v_line || public.fmt_money(v_t.amount_cents) || ' ÷ ' || public.fmt_money(p_new_close * 100) || ' = '
                  || public.fmt_units(v_should) || ' units, rounded down; your sale used ' || public.fmt_units(-v_t.units - v_given.units)
                  || ', so ' || public.fmt_units(greatest(v_extra, 0)) || ' units were put back.'
                  || case when v_cents > 0 then ' Its money should have been ' || public.fmt_money(v_t.savings_cents + v_given.cents + v_cents)
                            || ', so ' || public.fmt_money(v_cents) || ' was added, with '
                            || public.fmt_money(v_interest) || ' of interest.' else '' end
                  || coalesce(' ' || v_div.words, ''));
      continue;
    end if;

    -- Everything (or by amount, but the price had fallen so she sold everything): the missing money.
    v_exact := -v_t.units * p_new_close * 100;
    v_cents := ceil(v_exact)::bigint - v_t.savings_cents - v_given.cents;
    if v_cents <= 0 then
      return next jsonb_build_object('kind', 'no_change', 'side', 'sell', 'account_id', v_t.account_id,
        'request_id', v_t.request_id, 'words', v_same_words) || v_kept;
      continue;
    end if;
    v_interest_exact := case when v_to >= v_from then public.late_interest_exact(v_cents, v_from, v_to) else 0 end;
    v_interest := ceil(v_interest_exact)::bigint;
    return next jsonb_build_object('kind', 'sale_all', 'side', 'sell', 'account_id', v_t.account_id,
      'request_id', v_t.request_id, 'line_id', v_t.savings_line, 'vehicle', 'savings',
      'got_cents', v_t.savings_cents + v_given.cents, 'should_cents', v_t.savings_cents + v_given.cents + v_cents,
      'cents', v_cents, 'interest_cents', v_interest,
      'worth', public.fix_cents_words(v_cents + v_interest),
      'words', 'Adds ' || public.fix_cents_words(v_cents + v_interest) || ' (' || public.fix_cents_words(v_cents)
                 || ' missing, plus ' || public.fix_cents_words(v_interest) || ' of interest).',
      'note', v_line || public.fmt_units(-v_t.units) || ' units × ' || public.fmt_money(p_new_close * 100) || ' = '
                || public.fmt_money4(v_exact) || ', rounded up to ' || public.fmt_money(v_t.savings_cents + v_given.cents + v_cents)
                || '; you got ' || public.fmt_money(v_t.savings_cents + v_given.cents) || ', so ' || public.fmt_money(v_cents)
                || ' was missing.'
                || case when v_interest > 0 then ' The interest it would have earned from ' || public.fmt_date(v_from)
                          || ' to ' || public.fmt_date(v_to) || ' at the savings rate: ' || public.fmt_money4(v_interest_exact)
                          || ', rounded up to ' || public.fmt_money(v_interest) || '.' else '' end);
  end loop;

  -- Dividends paid from this close: it's a quarter's last close and that quarter's dividend is paid.
  v_qstart := (date_trunc('quarter', p_date) + interval '3 months')::date;
  if p_date = public.last_trading_day_before(v_fund.market, v_qstart) then
    v_label := to_char(v_qstart, 'YYYY') || 'Q' || extract(quarter from v_qstart);
    v_qfrom := (v_qstart - interval '3 months')::date;
    v_days := v_qstart - v_qfrom;
    v_last := p_date;
    v_yield := coalesce(public.setting_on('dividend_yield:' || p_fund_id,
                                          public.first_trading_day_from(v_fund.market, v_qstart))::numeric, 0);
    for v_t in
      select t.id, t.account_id, t.amount_cents, t.effective_at, t.posted_at from public.transactions t
       where t.type = 'dividend' and t.fund_id = p_fund_id and t.posting_key like 'dividend:' || v_label || ':' || p_fund_id || ':%'
       order by t.id
    loop
      -- F5 (Fable review 3): every unit she should have held, fixes' too, less everything she has had
      -- for this dividend (earlier fixes of this close, and dividends fixes of her trades added).
      select g.should, g.had, g.fixes into v_new_amount, v_got, v_fixes
        from public.close_fix_dividend_gap(v_t.id, p_new_close, 0, null) g;
      v_cents := v_new_amount - v_got;
      if v_cents <= 0 then
        return next jsonb_build_object('kind', 'no_change', 'side', 'dividend', 'account_id', v_t.account_id,
          'dividend_id', v_t.id, 'words', case when v_fixes > 0 then 'No change: an earlier fix already gave her more.'
                                                else 'No change: this one was in her favour.' end)
          || case when v_fixes > 0 then jsonb_build_object('kept', true) else '{}'::jsonb end;
        continue;
      end if;
      v_from := public.edmonton_local(v_t.effective_at)::date;
      v_interest_exact := case when v_to >= v_from then public.late_interest_exact(v_cents, v_from, v_to) else 0 end;
      v_interest := ceil(v_interest_exact)::bigint;
      return next jsonb_build_object('kind', 'dividend', 'side', 'dividend', 'account_id', v_t.account_id,
        'dividend_id', v_t.id, 'line_id', v_t.id, 'vehicle', 'savings',
        'got_cents', v_got, 'should_cents', v_new_amount, 'cents', v_cents, 'interest_cents', v_interest,
        'worth', public.fix_cents_words(v_cents + v_interest),
        'words', 'Adds ' || public.fix_cents_words(v_cents + v_interest) || ' (' || public.fix_cents_words(v_cents)
                   || ' missing, plus ' || public.fix_cents_words(v_interest) || ' of interest).',
        'note', v_line || 'Your dividend at that close is ' || public.fmt_money(v_new_amount) || '; you got '
                  || public.fmt_money(v_got) || ', so ' || public.fmt_money(v_cents) || ' was missing.'
                  || case when v_interest > 0 then ' The interest it would have earned from ' || public.fmt_date(v_from)
                            || ' to ' || public.fmt_date(v_to) || ' at the savings rate: ' || public.fmt_money4(v_interest_exact)
                            || ', rounded up to ' || public.fmt_money(v_interest) || '.' else '' end);
    end loop;
  end if;
end;
$$;
revoke all on function public.close_fix_adjustments(text, date, numeric) from public, anon, authenticated, service_role;

-- 6. correct_fund_price: from 20261211000300_close_fix_revisions.sql. Changes: each fix's dividend
-- parts are recorded in close_fix_dividend_parts; only BB001 refusals pass through in their own words (F6).
create or replace function public.correct_fund_price(p_fund_id text, p_date date, p_close numeric, p_close_again numeric,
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
  v_state text;
  v_error text;
  v_rev integer;
  v_sfx text;
  v_ids bigint[];
  v_id bigint;
  v_kept integer := 0;
  v_line_id bigint;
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

  -- R2: which fix of this close this is. The first keeps the keys fixes have always had, so fixes made
  -- before revisions stay valid; later ones add :r2, :r3… to every key and to her notice's.
  v_rev := 1 + (select count(*) from public.fund_price_corrections c
                 where c.fund_id = p_fund_id and c.price_date = p_date and c.new_close <> c.old_close);
  v_sfx := case when v_rev > 1 then ':r' || v_rev else '' end;

  -- R2: anything unexpected from here on comes back in plain words, and nothing is saved.
  begin
  -- Everything that used the close, in her favour.
  if p_close <> v_old.close then
    for v_a in select a from public.close_fix_adjustments(p_fund_id, p_date, p_close) a loop
      if v_a ->> 'kind' = 'no_change' then
        -- R2 (Dad, Dec 11): an earlier fix already gave her more, said as "no change to her units".
        if coalesce((v_a ->> 'kept')::boolean, false) then
          v_kept := v_kept + 1;
        else
          v_same := v_same + 1;
        end if;
        v_done := v_done || v_a;
        continue;
      end if;
      v_ids := '{}';
      perform 1 from public.accounts ac where ac.id = (v_a ->> 'account_id')::uuid for update;
      v_key := 'fix:close:' || p_fund_id || ':' || p_date || ':'
               || case when v_a ->> 'kind' = 'dividend' then 'dividend:' || (v_a ->> 'account_id')
                       else v_a ->> 'request_id' end
               || v_sfx;

      if v_a ->> 'vehicle' = 'stock' then
        -- Units, at no cost, on the fund side.
        if (v_a ->> 'extra_units')::numeric > 0 then
          insert into public.transactions (account_id, vehicle, fund_id, type, amount_cents, units,
                                           posting_key, effective_at, note, corrects_id)
          values ((v_a ->> 'account_id')::uuid, 'stock', p_fund_id, 'correction', 0, (v_a ->> 'extra_units')::numeric,
                  v_key, public.app_now(), v_a ->> 'note', (v_a ->> 'line_id')::bigint)
          returning id into v_id;
          v_ids := v_ids || v_id;
        end if;
        -- The dividends those units would have earned since the trade (Dad, 2026-11-14).
        if coalesce((v_a ->> 'dividend_cents')::bigint, 0) > 0 then
          insert into public.transactions (account_id, vehicle, type, amount_cents, posting_key,
                                           effective_at, note, corrects_id, counts_as)
          values ((v_a ->> 'account_id')::uuid, 'savings', 'correction',
                  (v_a ->> 'dividend_cents')::bigint + (v_a ->> 'dividend_interest_cents')::bigint,
                  v_key || ':dividends', v_at, v_a ->> 'note', (v_a ->> 'line_id')::bigint, 'earned')
          returning id into v_id;
          v_ids := v_ids || v_id;
        end if;
        -- And any missing money for a sale by amount.
        if (v_a ->> 'cents')::bigint > 0 then
          insert into public.transactions (account_id, vehicle, type, amount_cents, posting_key,
                                           effective_at, note, corrects_id, counts_as)
          values ((v_a ->> 'account_id')::uuid, 'savings', 'correction',
                  (v_a ->> 'cents')::bigint + (v_a ->> 'interest_cents')::bigint,
                  v_key || ':money', v_at, v_a ->> 'note', (v_a ->> 'savings_line')::bigint, 'earned')
          returning id into v_id;
          v_ids := v_ids || v_id;
        end if;
      else
        -- Money, with the interest it would have earned, in savings.
        insert into public.transactions (account_id, vehicle, type, amount_cents, posting_key,
                                         effective_at, note, corrects_id, counts_as)
        values ((v_a ->> 'account_id')::uuid, 'savings', 'correction',
                (v_a ->> 'cents')::bigint + (v_a ->> 'interest_cents')::bigint,
                v_key, v_at, v_a ->> 'note', (v_a ->> 'line_id')::bigint, 'earned')
        returning id into v_id;
        v_ids := v_ids || v_id;
      end if;

      -- R2: what this fix gave, so a later fix of this close adds only what's still missing.
      insert into public.close_fix_lines (fund_id, price_date, revision, account_id, request_id, dividend_id, kind,
                                          units, cents, interest_cents, dividend_cents, dividend_interest_cents,
                                          transaction_ids)
      values (p_fund_id, p_date, v_rev, (v_a ->> 'account_id')::uuid,
              case when v_a ->> 'kind' <> 'dividend' then (v_a ->> 'request_id')::bigint end,
              case when v_a ->> 'kind' = 'dividend' then (v_a ->> 'dividend_id')::bigint end,
              v_a ->> 'kind', coalesce((v_a ->> 'extra_units')::numeric, 0), coalesce((v_a ->> 'cents')::bigint, 0),
              coalesce((v_a ->> 'interest_cents')::bigint, 0), coalesce((v_a ->> 'dividend_cents')::bigint, 0),
              coalesce((v_a ->> 'dividend_interest_cents')::bigint, 0), v_ids)
      returning id into v_line_id;
      -- F5: what this fix added to each dividend, so a later fix of any close adds only what's missing.
      insert into public.close_fix_dividend_parts (close_fix_line_id, dividend_id, cents, interest_cents)
      select v_line_id, (p ->> 'dividend_id')::bigint, (p ->> 'cents')::bigint, (p ->> 'interest_cents')::bigint
        from jsonb_array_elements(case when v_a ->> 'kind' = 'dividend'
                                       then jsonb_build_array(jsonb_build_object('dividend_id', v_a -> 'dividend_id',
                                              'cents', v_a -> 'cents', 'interest_cents', v_a -> 'interest_cents'))
                                       else coalesce(v_a -> 'dividend_parts', '[]'::jsonb) end) p;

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
  if v_kept > 0 then
    v_parts := v_parts || (v_kept || ' left as ' || case when v_kept > 1 then 'they were' else 'it was' end
                           || ': no change to her units (an earlier fix already gave her more)');
  end if;
  v_head := case when p_close = v_old.close then 'Confirmed the ' else 'Fixed the ' end || v_fund.name || ' close for '
            || public.fmt_date(p_date) || ': ' || public.fmt_money4(v_old.close * 100) || ' → '
            || public.fmt_money4(p_close * 100) || '.'
            || case when p_close <> v_old.close and v_rev > 1 then ' (Fix ' || v_rev || ' of this close.)' else '' end;
  perform public.log_parent_action('correct_fund_price', null, null,
    v_head || case when cardinality(v_parts) > 0 then ' ' || array_to_string(v_parts, '; ') || '.' else '' end,
    jsonb_build_object('fund_id', p_fund_id, 'price_date', p_date, 'old_close', v_old.close,
                       'new_close', p_close, 'note', btrim(p_note), 'adjustments', v_done,
                       'revision', case when p_close <> v_old.close then v_rev end));
exception
    -- F6 (Fable review 3): only refusals written for Dad (BB001) keep their words. Any other, such as
    -- ceil_div's or the append-only rule's, is written for Buck: it comes back in plain words too.
    when sqlstate 'BB001' then
      raise;
    when others then
      get stacked diagnostics v_state = returned_sqlstate, v_error = message_text;
      raise exception 'This fix couldn''t be saved. Nothing changed. Ask Buck. (The % fund, %.)',
        v_fund.name, public.fmt_date(p_date)
        using detail = v_state || ': ' || v_error;
  end;
end;
$$;
revoke all on function public.correct_fund_price(text, date, numeric, numeric, text) from public, anon, authenticated, service_role;
grant execute on function public.correct_fund_price(text, date, numeric, numeric, text) to authenticated;

-- 7. close_fix_preview: from 20261211000300_close_fix_revisions.sql. One change: dividend_parts stays out.
create or replace function public.close_fix_preview(p_fund_id text, p_date date, p_close numeric)
returns jsonb
language plpgsql stable
security definer
set search_path = ''
as $$
declare
  v_fund public.funds;
  v_old public.fund_prices;
  v_rev integer;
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
  v_rev := 1 + (select count(*) from public.fund_price_corrections c
                 where c.fund_id = p_fund_id and c.price_date = p_date and c.new_close <> c.old_close);
  return jsonb_build_object(
    'fund_id', p_fund_id, 'fund_name', v_fund.name, 'date', p_date, 'day_words', public.fmt_date(p_date),
    'old_close', v_old.close, 'old_close_words', public.fmt_money4(v_old.close * 100),
    'fetched_at', v_old.fetched_at, 'fetched_words', public.fmt_moment(v_old.fetched_at),
    'final', public.final_close(p_fund_id, p_date) is not null,
    'new_close', p_close,
    'new_close_words', case when p_close is not null then public.fmt_money4(p_close * 100) end,
    'adjustments', case when p_close is null or p_close = v_old.close then '[]'::jsonb
                        else coalesce((select jsonb_agg((a - 'dividend_parts') || jsonb_build_object(
                               'kid_name', (select ac.name from public.accounts ac where ac.id = (a ->> 'account_id')::uuid)))
                               from public.close_fix_adjustments(p_fund_id, p_date, p_close) a), '[]'::jsonb) end)
    -- R2: the second (or later) fix of a close says so, and when it adds nothing for anyone, why.
    -- Only there when it applies, so the preview's shape is otherwise unchanged.
    || case when p_close is not null and p_close <> v_old.close and v_rev > 1
            then jsonb_build_object('revision', v_rev,
                   'revision_words', 'This is the ' || case v_rev when 2 then 'second' when 3 then 'third'
                                                         when 4 then 'fourth' else v_rev || 'th' end
                                     || ' fix of this close: it adds only what earlier fixes didn''t.')
                 || case when not exists (select 1 from public.close_fix_adjustments(p_fund_id, p_date, p_close) a
                                           where a ->> 'kind' <> 'no_change')
                          and exists (select 1 from public.close_fix_adjustments(p_fund_id, p_date, p_close) a
                                       where coalesce((a ->> 'kept')::boolean, false))
                         then jsonb_build_object('nothing_words',
                                'An earlier fix already gave her more than this one would. A fix can only add, so '
                                || 'nothing changes. If the earlier fix was a mistake, ask Buck.')
                         else '{}'::jsonb end
            else '{}'::jsonb end;
end;
$$;
revoke all on function public.close_fix_preview(text, date, numeric) from public, anon, authenticated, service_role;
grant execute on function public.close_fix_preview(text, date, numeric) to authenticated;

-- 8. Fill in the fixes already made --------------------------------------------------------------------

do $$
declare v_n integer;
begin
  v_n := private.close_fix_dividend_parts_backfill();
  raise notice 'close_fix_dividend_parts: % dividend amounts from earlier fixes filled in.', v_n;
end;
$$;

-- 9. The pre-launch reset: from 20261211000300_close_fix_revisions.sql, plus close_fix_dividend_parts. --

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
               'public.trade_failures', 'public.close_fix_lines', 'public.close_fix_dividend_parts'];
$$;
revoke all on function private.prelaunch_tables() from public, anon, authenticated, service_role;

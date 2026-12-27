-- R2, Half B (docs/plans/r2-build-plan.md; Dad and Moose, Dec 11): fixing a close a second time.
--   * Each fix that changes a close's value is a revision: 1, 2, 3… for that fund and day (a fix that only
--     confirms the same value isn't one). Revision 1 keeps the keys fixes have always had, so every fix
--     already made stays valid; later revisions add :r2, :r3… to every key, and to her notice's.
--   * close_fix_lines records what each revision gave each trade or dividend: units, missing money and its
--     interest, and the dividends on added units with theirs. A later fix works out what she should have
--     at the new close, as before, takes off what earlier revisions gave, and posts only what's still
--     missing; interest is on the newly missing money only, from the trade day.
--   * Dividends on added units (D2): worked out on all the units added so far and less what she has had,
--     so two fixes give exactly what one fix straight to the final close would.
--   * A fix only adds. A revision that adds nothing for anyone still stores the corrected close and is
--     logged, "no change to her units" (D1). Units added by a fix keep counting for dividends from the
--     trade day (D4, unchanged).
--   * Fixes already made are filled in as revision 1 from their parent-log rows, checked line by line
--     against the ledger; any mismatch stops the migration and nothing is applied (D3).
--   * Half A's refusal of a second fix is gone.

-- 1. What each fix gave ------------------------------------------------------------------------------

create table public.close_fix_lines (
  id                      bigint generated always as identity primary key,
  fund_id                 text not null references public.funds (id),
  price_date              date not null,
  revision                integer not null check (revision >= 1),
  account_id              uuid not null references public.accounts (id),
  request_id              bigint references public.requests (id),
  dividend_id             bigint references public.transactions (id),
  kind                    text not null check (kind in ('buy', 'sale', 'sale_all', 'dividend')),
  units                   numeric(20,8) not null default 0 check (units >= 0),
  cents                   bigint not null default 0 check (cents >= 0),
  interest_cents          bigint not null default 0 check (interest_cents >= 0),
  dividend_cents          bigint not null default 0 check (dividend_cents >= 0),
  dividend_interest_cents bigint not null default 0 check (dividend_interest_cents >= 0),
  transaction_ids         bigint[] not null default '{}',
  created_at              timestamptz not null default public.app_now(),
  constraint close_fix_lines_what check ((kind = 'dividend') = (dividend_id is not null and request_id is null)
                                         and (kind = 'dividend' or request_id is not null)),
  constraint close_fix_lines_once unique nulls not distinct (fund_id, price_date, revision, request_id, dividend_id)
);
comment on table public.close_fix_lines is
  'R2: what each fix of a close (revision 1, 2, 3…) gave each trade or dividend, so a later fix adds only what''s still missing. Append-only. Parent only.';
create index close_fix_lines_close on public.close_fix_lines (fund_id, price_date);
create trigger close_fix_lines_no_update_delete before update or delete on public.close_fix_lines
  for each row execute function public.reject_append_only_change();
create trigger close_fix_lines_no_truncate before truncate on public.close_fix_lines
  for each statement execute function public.reject_append_only_change();
alter table public.close_fix_lines enable row level security;
create policy close_fix_lines_read on public.close_fix_lines for select to authenticated
  using ((select public.is_parent()));
revoke all on public.close_fix_lines from public, anon, authenticated, service_role;
grant select on public.close_fix_lines to authenticated, service_role;
revoke all on sequence public.close_fix_lines_id_seq from public, anon, authenticated, service_role;

-- Fills in fixes made before revisions as revision 1, from each fix's parent-log row, and checks every
-- one against the ledger: each piece's line exists with exactly that amount (and none where the piece is
-- 0), and every fix:close line is accounted for. Any mismatch raises, so nothing is applied. Safe to run
-- again: a fix already filled in is skipped. Returns how many rows it added.
create function private.close_fix_lines_backfill()
returns integer
language plpgsql
set search_path = ''
as $$
declare
  v_r record;
  v_a jsonb;
  v_key text;
  v_kind text;
  v_acct uuid;
  v_units numeric;
  v_cents bigint;
  v_int bigint;
  v_div bigint;
  v_divint bigint;
  v_ids bigint[];
  v_line public.transactions;
  v_added integer := 0;
  v_stray text;
begin
  for v_r in
    select pa.id, pa.details ->> 'fund_id' as fund_id, (pa.details ->> 'price_date')::date as price_date,
           pa.details -> 'adjustments' as adjustments
      from public.parent_actions pa
     where pa.action = 'correct_fund_price' and jsonb_typeof(pa.details -> 'adjustments') = 'array'
       -- Only fixes logged before revisions (a fix since records its own rows and its revision).
       and not (pa.details ? 'revision')
     order by pa.id
  loop
    for v_a in select a from jsonb_array_elements(v_r.adjustments) a loop
      v_kind := v_a ->> 'kind';
      continue when v_kind = 'no_change';
      v_acct := (v_a ->> 'account_id')::uuid;
      v_key := 'fix:close:' || v_r.fund_id || ':' || v_r.price_date || ':'
               || case when v_kind = 'dividend' then 'dividend:' || v_acct else v_a ->> 'request_id' end;
      -- Already filled in (this fix, or one made after revisions)?
      continue when exists (
        select 1 from public.close_fix_lines l
         where l.fund_id = v_r.fund_id and l.price_date = v_r.price_date and l.revision = 1
           and l.request_id is not distinct from case when v_kind <> 'dividend' then (v_a ->> 'request_id')::bigint end
           and l.dividend_id is not distinct from case when v_kind = 'dividend' then (v_a ->> 'dividend_id')::bigint end);
      v_units := coalesce((v_a ->> 'extra_units')::numeric, 0);
      v_cents := coalesce((v_a ->> 'cents')::bigint, 0);
      v_int := coalesce((v_a ->> 'interest_cents')::bigint, 0);
      v_div := coalesce((v_a ->> 'dividend_cents')::bigint, 0);
      v_divint := coalesce((v_a ->> 'dividend_interest_cents')::bigint, 0);
      v_ids := '{}';

      if v_a ->> 'vehicle' = 'stock' then
        -- The units line (when units were added), the dividends line and the money line (when there were any).
        select * into v_line from public.transactions t where t.posting_key = v_key;
        if (v_units > 0) <> (v_line.id is not null)
           or (v_line.id is not null and (v_line.units <> v_units or v_line.amount_cents <> 0
                                          or v_line.account_id <> v_acct or v_line.vehicle <> 'stock')) then
          raise exception 'close_fix_lines backfill: % doesn''t match parent log row % (units %).', v_key, v_r.id, v_units;
        end if;
        if v_line.id is not null then v_ids := v_ids || v_line.id; end if;
        select * into v_line from public.transactions t where t.posting_key = v_key || ':dividends';
        if (v_div + v_divint > 0) <> (v_line.id is not null)
           or (v_line.id is not null and (v_line.amount_cents <> v_div + v_divint or v_line.account_id <> v_acct)) then
          raise exception 'close_fix_lines backfill: %:dividends doesn''t match parent log row % (% + %¢).',
            v_key, v_r.id, v_div, v_divint;
        end if;
        if v_line.id is not null then v_ids := v_ids || v_line.id; end if;
        select * into v_line from public.transactions t where t.posting_key = v_key || ':money';
        if (v_cents > 0) <> (v_line.id is not null)
           or (v_line.id is not null and (v_line.amount_cents <> v_cents + v_int or v_line.account_id <> v_acct)) then
          raise exception 'close_fix_lines backfill: %:money doesn''t match parent log row % (% + %¢).',
            v_key, v_r.id, v_cents, v_int;
        end if;
        if v_line.id is not null then v_ids := v_ids || v_line.id; end if;
      else
        -- A sale of everything or a dividend: one savings line, the money plus its interest.
        select * into v_line from public.transactions t where t.posting_key = v_key;
        if v_line.id is null or v_line.amount_cents <> v_cents + v_int or v_line.account_id <> v_acct
           or v_line.vehicle <> 'savings' then
          raise exception 'close_fix_lines backfill: % doesn''t match parent log row % (% + %¢).',
            v_key, v_r.id, v_cents, v_int;
        end if;
        v_ids := v_ids || v_line.id;
      end if;

      insert into public.close_fix_lines (fund_id, price_date, revision, account_id, request_id, dividend_id, kind,
                                          units, cents, interest_cents, dividend_cents, dividend_interest_cents,
                                          transaction_ids, created_at)
      values (v_r.fund_id, v_r.price_date, 1, v_acct,
              case when v_kind <> 'dividend' then (v_a ->> 'request_id')::bigint end,
              case when v_kind = 'dividend' then (v_a ->> 'dividend_id')::bigint end,
              v_kind, v_units, v_cents, v_int, v_div, v_divint, v_ids,
              (select pa.done_at from public.parent_actions pa where pa.id = v_r.id));
      v_added := v_added + 1;
    end loop;
  end loop;

  -- Every fix line in the ledger is one a fix recorded.
  select string_agg(t.posting_key, ', ' order by t.id) into v_stray
    from public.transactions t
   where t.type = 'correction' and t.posting_key like 'fix:close:%'
     and not exists (select 1 from public.close_fix_lines l where t.id = any (l.transaction_ids));
  if v_stray is not null then
    raise exception 'close_fix_lines backfill: these fix lines aren''t in any parent log row: %.', v_stray;
  end if;
  return v_added;
end;
$$;
comment on function private.close_fix_lines_backfill() is
  'R2: fills in close_fix_lines for fixes made before revisions, from the parent log, checked against the ledger. Raises on any mismatch.';
revoke all on function private.close_fix_lines_backfill() from public, anon, authenticated, service_role;

-- 2. close_fix_dividends: from 20261114000000_fix_dividends.sql. Changes: p_key_base, and v_after / v_had:
-- units earlier fixes of this close added after a dividend was paid count as already paid for.
drop function public.close_fix_dividends(uuid, text, numeric, date);
create function public.close_fix_dividends(p_account uuid, p_fund text, p_extra numeric, p_from date,
                                           p_key_base text,
                                           out cents bigint, out interest_cents bigint, out words text)
language plpgsql stable
set search_path = ''
as $$
declare
  v_market public.market;
  v_to date := public.edmonton_local(public.savings_moment(public.app_now()))::date - 1;
  v_d record;
  v_qstart date;
  v_qfrom date;
  v_last date;
  v_days integer;
  v_yield numeric;
  v_old record;
  v_new record;
  v_close numeric;
  v_amount bigint;
  v_miss bigint;
  v_exact numeric;
  v_int bigint;
  v_paid_on date;
  v_after numeric;
  v_was record;
  v_had bigint;
begin
  cents := 0;
  interest_cents := 0;
  if coalesce(p_extra, 0) <= 0 then
    return;
  end if;
  select f.market into v_market from public.funds f where f.id = p_fund;
  for v_d in
    select t.* from public.transactions t
     where t.account_id = p_account and t.fund_id = p_fund and t.type = 'dividend'
       and t.posting_key = 'dividend:' || split_part(t.posting_key, ':', 2) || ':' || p_fund || ':' || p_account
     order by t.id
  loop
    v_qstart := public.dividend_quarter_start(v_d.posting_key);
    continue when v_qstart - 1 < p_from;
    v_qfrom := (v_qstart - interval '3 months')::date;
    v_days := v_qstart - v_qfrom;
    v_last := public.last_trading_day_before(v_market, v_qstart);
    v_yield := coalesce(public.setting_on('dividend_yield:' || p_fund,
                                          public.first_trading_day_from(v_market, v_qstart))::numeric, 0);
    select * into v_old from public.dividend_unit_days(p_account, p_fund, v_qfrom, v_qstart - 1, v_last,
                                                       v_d.posted_at, 0, null);
    -- The close it was paid at (a later fix of that close has its own correction).
    select c into v_close from public.day_closes(p_fund, v_last) c
     where public.ceil_div(v_old.unit_days_x_den * c * v_yield, 4 * v_days * v_old.den) = v_d.amount_cents
     limit 1;
    v_close := coalesce(v_close, public.final_close(p_fund, v_last));
    continue when v_close is null;
    -- R2: units earlier fixes of this close added after this dividend was paid. The dividend didn't count
    -- them, but those fixes already added what they'd have earned, so she has had the dividend with them.
    v_after := case when p_key_base is null then 0 else coalesce((
                 select sum(t.units) from public.transactions t
                  where t.account_id = p_account and t.fund_id = p_fund and t.vehicle = 'stock'
                    and t.type = 'correction' and t.posted_at > v_d.posted_at
                    and (t.posting_key = p_key_base or t.posting_key like p_key_base || ':r%')), 0) end;
    v_had := v_d.amount_cents;
    if v_after > 0 then
      select * into v_was from public.dividend_unit_days(p_account, p_fund, v_qfrom, v_qstart - 1, v_last,
                                                         v_d.posted_at, v_after, p_from);
      v_had := public.ceil_div(v_was.unit_days_x_den * v_close * v_yield, 4 * v_days * v_was.den);
    end if;
    select * into v_new from public.dividend_unit_days(p_account, p_fund, v_qfrom, v_qstart - 1, v_last,
                                                       v_d.posted_at, v_after + p_extra, p_from);
    v_amount := public.ceil_div(v_new.unit_days_x_den * v_close * v_yield, 4 * v_days * v_new.den);
    v_miss := v_amount - v_had;
    continue when v_miss <= 0;
    v_paid_on := public.edmonton_local(v_d.effective_at)::date;
    v_exact := case when v_to >= v_paid_on then public.late_interest_exact(v_miss, v_paid_on, v_to) else 0 end;
    v_int := ceil(v_exact)::bigint;
    cents := cents + v_miss;
    interest_cents := interest_cents + v_int;
    words := concat_ws(' ', words,
      'Your ' || public.fmt_date(public.first_trading_day_from(v_market, v_qstart)) || ' dividend with those units would have been '
        || public.fmt_money(v_amount) || '; you got ' || public.fmt_money(v_had) || ', so '
        || public.fmt_money(v_miss) || ' was added'
        || case when v_int > 0 then ', with ' || public.fmt_money(v_int) || ' of interest from '
                  || public.fmt_date(v_paid_on) || ' (' || public.fmt_money4(v_exact) || ', rounded up)' else '' end
        || '.');
  end loop;
end;
$$;
comment on function public.close_fix_dividends(uuid, text, numeric, date, text) is
  'Internal: the dividends p_extra more units from p_from would have earned, less what she has had (R2: including earlier fixes of the close p_key_base names), with their interest.';
revoke all on function public.close_fix_dividends(uuid, text, numeric, date, text) from public, anon, authenticated, service_role;

-- 3. close_fix_adjustments: from 20261114000000_fix_dividends.sql. Changes: v_rev, v_base, v_given (what
-- earlier fixes gave each trade or dividend, from close_fix_lines) taken off every piece; "an earlier fix"
-- words; p_key_base passed to close_fix_dividends. A first fix works out exactly as before.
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
  v_ud record;
  v_new_amount bigint;
  v_old_need numeric;
  v_line text;
  v_div record;
  v_rev integer;
  v_base text;
  v_given record;
  v_same_words text;
  v_kept jsonb;
begin
  select * into v_fund from public.funds f where f.id = p_fund_id;
  v_to := public.edmonton_local(v_at)::date - 1;
  -- A split since the close would change the units owed: Buck works that one out by hand.
  if exists (select 1 from public.fund_splits s where s.fund_id = p_fund_id and s.split_date > p_date) then
    raise exception 'The % fund split after %, so this fix needs working out by hand. Ask Buck.',
      v_fund.name, public.fmt_date(p_date);
  end if;
  -- R2: which fix of this close this is (fixes that only confirmed the same value don't count).
  v_rev := 1 + (select count(*) from public.fund_price_corrections c
                 where c.fund_id = p_fund_id and c.price_date = p_date and c.new_close <> c.old_close);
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
      select * into v_div from public.close_fix_dividends(v_t.account_id, p_fund_id, v_extra, p_date, v_base);
      return next jsonb_build_object('kind', 'buy', 'side', 'buy', 'account_id', v_t.account_id,
        'request_id', v_t.request_id, 'line_id', v_t.fund_line, 'vehicle', 'stock',
        'got_units', v_t.units + v_given.units, 'should_units', v_should, 'extra_units', v_extra, 'cents', 0, 'interest_cents', 0,
        'dividend_cents', v_div.cents, 'dividend_interest_cents', v_div.interest_cents,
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
      select * into v_div from public.close_fix_dividends(v_t.account_id, p_fund_id, greatest(v_extra, 0), p_date,
                                                          v_base);
      return next jsonb_build_object('kind', 'sale', 'side', 'sell', 'account_id', v_t.account_id,
        'request_id', v_t.request_id, 'line_id', v_t.fund_line, 'savings_line', v_t.savings_line, 'vehicle', 'stock',
        'got_units', -v_t.units - v_given.units, 'should_units', v_should, 'extra_units', greatest(v_extra, 0),
        'cents', v_cents, 'interest_cents', v_interest,
        'dividend_cents', v_div.cents, 'dividend_interest_cents', v_div.interest_cents,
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
      select * into v_ud from public.dividend_unit_days(v_t.account_id, p_fund_id, v_qfrom, v_qstart - 1, v_last,
                                                        v_t.posted_at, 0, null);
      v_new_amount := public.ceil_div(v_ud.unit_days_x_den * p_new_close * v_yield, 4 * v_days * v_ud.den);
      -- R2: less what earlier fixes of this close already added to this dividend.
      select coalesce(sum(l.cents), 0) as cents, count(*) as n into v_given
        from public.close_fix_lines l
       where l.fund_id = p_fund_id and l.price_date = p_date and l.dividend_id = v_t.id;
      v_cents := v_new_amount - v_t.amount_cents - v_given.cents;
      if v_cents <= 0 then
        return next jsonb_build_object('kind', 'no_change', 'side', 'dividend', 'account_id', v_t.account_id,
          'dividend_id', v_t.id, 'words', case when v_given.n > 0 then 'No change: an earlier fix already gave her more.'
                                                else 'No change: this one was in her favour.' end)
          || case when v_given.n > 0 then jsonb_build_object('kept', true) else '{}'::jsonb end;
        continue;
      end if;
      v_from := public.edmonton_local(v_t.effective_at)::date;
      v_interest_exact := case when v_to >= v_from then public.late_interest_exact(v_cents, v_from, v_to) else 0 end;
      v_interest := ceil(v_interest_exact)::bigint;
      return next jsonb_build_object('kind', 'dividend', 'side', 'dividend', 'account_id', v_t.account_id,
        'dividend_id', v_t.id, 'line_id', v_t.id, 'vehicle', 'savings',
        'got_cents', v_t.amount_cents + v_given.cents, 'should_cents', v_new_amount, 'cents', v_cents, 'interest_cents', v_interest,
        'worth', public.fix_cents_words(v_cents + v_interest),
        'words', 'Adds ' || public.fix_cents_words(v_cents + v_interest) || ' (' || public.fix_cents_words(v_cents)
                   || ' missing, plus ' || public.fix_cents_words(v_interest) || ' of interest).',
        'note', v_line || 'Your dividend at that close is ' || public.fmt_money(v_new_amount) || '; you got '
                  || public.fmt_money(v_t.amount_cents + v_given.cents) || ', so ' || public.fmt_money(v_cents) || ' was missing.'
                  || case when v_interest > 0 then ' The interest it would have earned from ' || public.fmt_date(v_from)
                            || ' to ' || public.fmt_date(v_to) || ' at the savings rate: ' || public.fmt_money4(v_interest_exact)
                            || ', rounded up to ' || public.fmt_money(v_interest) || '.' else '' end);
    end loop;
  end if;
end;
$$;
revoke all on function public.close_fix_adjustments(text, date, numeric) from public, anon, authenticated, service_role;

-- 4. correct_fund_price: from 20261211000200_close_fix_twice.sql. Changes: the Half A refusal of a second
-- fix is gone; v_rev and v_sfx (revision keys); v_ids and the close_fix_lines row; v_kept and its words in
-- the log; "(Fix n of this close.)"; the log's revision.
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
              coalesce((v_a ->> 'dividend_interest_cents')::bigint, 0), v_ids);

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
  'Parent only: fixes a stored close (typed twice) and, in her favour, every trade and dividend that used it (or confirms a close that isn''t final yet); a later fix adds only what earlier ones didn''t. Logged.';
revoke all on function public.correct_fund_price(text, date, numeric, numeric, text) from public, anon, authenticated, service_role;
grant execute on function public.correct_fund_price(text, date, numeric, numeric, text) to authenticated;

-- 5. close_fix_preview: from 20261211000200_close_fix_twice.sql. Changes: 'blocked' is gone; 'revision',
-- 'revision_words' and 'nothing_words', when they apply.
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
                        else coalesce((select jsonb_agg(a || jsonb_build_object(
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
comment on function public.close_fix_preview(text, date, numeric) is
  'Parent only: the stored close (p_close null), or what "Fix a close" would change trade by trade. Changes nothing.';
revoke all on function public.close_fix_preview(text, date, numeric) from public, anon, authenticated, service_role;
grant execute on function public.close_fix_preview(text, date, numeric) to authenticated;

-- 6. Fill in the fixes already made (production has 23 fixed closes, three with trades) ----------------

do $$
declare v_n integer;
begin
  v_n := private.close_fix_lines_backfill();
  raise notice 'close_fix_lines: % fixes made before revisions filled in as revision 1, all matching the ledger.', v_n;
end;
$$;

-- 7. The pre-launch reset: from 20261209000100_stuck_trades.sql, plus close_fix_lines. ---------------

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
               'public.trade_failures', 'public.close_fix_lines'];
$$;
revoke all on function private.prelaunch_tables() from public, anon, authenticated, service_role;

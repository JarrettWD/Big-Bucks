-- Block 2, M2: the maturity notice says "matured" (Dad, 2026-10-20; block-2-plan M2, approved
-- 2026-11-30). A reviewed money-function change, not a wording patch: mature_gics is the nightly's
-- maturity job (it posts GIC interest).
--
-- mature_gics: from 20261018020000_audit_jobs.sql, word for word, with ONE change in the notice:
--   'Your {term} GIC finished and earned ...'  becomes  'Your {term} GIC matured and earned ...'.
-- The interest, its posting key, the choice deadline, the notice's title and its key are unchanged.
-- Only notices sent from now on change; ones already sent stay as they are. Known answers:
-- supabase/tests/matured_notice_test.sql (including a fingerprint: with the word swapped back, the
-- function is exactly the committed one).

create or replace function public.mature_gics(p_date date)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_gic public.gic_holdings;
  v_exact numeric;
  v_interest bigint;
  v_ends date;
  v_count integer := 0;
begin
  for v_gic in
    select * from public.gic_holdings g
     where g.status = 'active' and g.maturity_date <= p_date
     order by g.id
       for update
  loop
    v_exact := v_gic.principal_cents * v_gic.rate * v_gic.term_months / 1200;
    v_interest := public.gic_interest_cents(v_gic.principal_cents, v_gic.rate, v_gic.term_months);
    if v_interest > 0 then
      insert into public.transactions (account_id, vehicle, gic_id, type, amount_cents, posting_key, effective_at, note)
      values (v_gic.account_id, 'gic', v_gic.id, 'interest', v_interest, 'gic_interest:' || v_gic.id,
              public.edmonton_start(v_gic.maturity_date),
              public.fmt_money(v_gic.principal_cents) || ' × ' || public.fmt_rate(v_gic.rate) || ' × '
                || v_gic.term_months || '/12 = '
                || case when v_exact = v_interest then public.fmt_money(v_interest)
                        else public.fmt_money4(v_exact) || ', rounded up to ' || public.fmt_money(v_interest) end)
      on conflict (posting_key) do nothing;
    end if;
    -- She hears about it today: if that's later than the maturity date, she still gets her 7 days.
    v_ends := v_gic.maturity_date + 7 + greatest(public.app_today() - v_gic.maturity_date, 0);
    update public.gic_holdings set status = 'matured', choice_ends = v_ends where id = v_gic.id;

    perform public.notify(v_gic.account_id, 'gic_maturity', 'Your GIC is ready!',
      'Your ' || public.term_label(v_gic.term_months) || ' GIC matured and earned ' || public.fmt_money(v_interest)
        || ', so you now have ' || public.fmt_money(v_gic.principal_cents + v_interest)
        || '. Choose what happens next by ' || public.fmt_date(v_ends - 1)
        || ': renew it, pick a new term, or move it to savings. Until you choose, it earns the savings rate.',
      'gic_matured:' || v_gic.id, p_gic_id => v_gic.id);
    v_count := v_count + 1;
  end loop;
  return jsonb_build_object('status', 'ok', 'matured', v_count);
end;
$$;

revoke all on function public.mature_gics(date) from public, anon, authenticated, service_role;
grant execute on function public.mature_gics(date) to service_role;

-- Block 2, M4: "Sign your Big Bucks agreement with Mom or Dad" (Dad, 2026-11-27; block-2-plan M4,
-- approved 2026-11-30). "Mom or Dad" wherever it's about reading, talking or asking; "Dad" only for
-- what only his sign-in can do. require_agreement guards every deposit and move, so this is a
-- money-path change (time machine to the cent).
--
-- require_agreement: from 20261020000000_audit3.sql, word for word, with TWO changes, the refusals
-- before she has signed anything:
--   'Before you can put money in, sign your Big Bucks agreement with Dad.'  ->  '... with Mom or Dad.'
--   'Sign your Big Bucks agreement with Dad first.'                          ->  '... with Mom or Dad first.'
-- Nothing else changes (its other refusals are about Dad's own signature). The same sentence in
-- save_onboarding_step already says "Mom or Dad" (block 1, agreement v2); no other live function
-- says it. Known answers: supabase/tests/mom_or_dad_test.sql (with a fingerprint).

CREATE OR REPLACE FUNCTION public.require_agreement(p_account uuid, p_kind text)
 RETURNS void
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
declare
  v_latest integer := (select max(v.version) from public.agreement_versions v);
  v_signed integer := (select max(s.version) from public.agreement_signatures s
                        where s.account_id = p_account and s.signer = 'kid');
  v_first boolean;
begin
  if v_latest is null then
    raise exception 'The Big Bucks agreement isn''t set up yet, so nothing can move.';
  end if;
  if v_signed is null then
    raise exception '%', case when p_kind = 'deposit'
                              then 'Before you can put money in, sign your Big Bucks agreement with Mom or Dad.'
                              else 'Sign your Big Bucks agreement with Mom or Dad first.' end;
  end if;
  -- Her first agreement: the only version she has signed, and no earlier one.
  v_first := not exists (select 1 from public.agreement_signatures s
                          where s.account_id = p_account and s.signer = 'kid' and s.version < v_signed);

  if p_kind = 'deposit' then
    if v_signed < v_latest then
      raise exception 'Dad changed the house rules. Read your new agreement and sign it with Dad. New deposits wait until you have both signed.';
    end if;
    if not v_first and not exists (select 1 from public.agreement_signatures s
                                    where s.account_id = p_account and s.version = v_latest and s.signer = 'parent') then
      raise exception 'You signed the new agreement! New deposits wait until Dad signs it too.';
    end if;
    -- Her first agreement, before Dad signs: one first deposit at a time.
    if v_first and not exists (select 1 from public.agreement_signatures s
                                where s.account_id = p_account and s.version = v_signed and s.signer = 'parent')
       and exists (select 1 from public.requests r
                    where r.account_id = p_account and r.type = 'deposit' and r.status = 'pending') then
      raise exception 'Your first deposit is already waiting for Dad.';
    end if;
    return;
  end if;

  if not exists (select 1 from public.agreement_signatures k
                  join public.agreement_signatures p
                    on p.account_id = k.account_id and p.version = k.version and p.signer = 'parent'
                 where k.account_id = p_account and k.signer = 'kid') then
    raise exception 'Dad hasn''t signed your agreement yet. As soon as he does, this will work.';
  end if;
end;
$function$;

revoke all on function public.require_agreement(uuid, text) from public, anon, authenticated, service_role;

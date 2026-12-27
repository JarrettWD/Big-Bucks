-- Block 2, N1: the agreement's title shows "(version N)" only when she re-signs a changed
-- agreement, never on her first one (Dad, 2026-11-27; block-2-plan N1, approved 2026-11-30). At
-- launch the girls' first agreement is version 2, which would otherwise read "Your Big Bucks
-- agreement (version 2)". Read-only; no money function.
--
-- agreement_render: from 20261016000000_onboarding.sql, word for word, with ONE change, the title:
-- "(version N)" only when this account has signed an earlier version. Known answers:
-- supabase/tests/mom_or_dad_test.sql (with a fingerprint).

create or replace function public.agreement_render(p_version integer, p_account_id uuid)
returns jsonb
language plpgsql stable
set search_path = ''
as $$
declare
  v public.agreement_versions;
  h jsonb := public.house_rules();
  r jsonb;
  t text;
  v_rules jsonb := '[]'::jsonb;
begin
  select * into v from public.agreement_versions a where a.version = p_version;
  if not found then
    raise exception 'There''s no agreement version %.', p_version;
  end if;
  for r in select x from jsonb_array_elements(v.rules) x loop
    t := r ->> 'text';
    if r ? 'if_off' and not coalesce(public.feature_enabled(r -> 'if_off' ->> 'feature', p_account_id), false) then
      t := r -> 'if_off' ->> 'text';
    end if;
    v_rules := v_rules || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
      'icon', r ->> 'icon',
      'title', public.fill_house_rules(r ->> 'title', h),
      'text', public.fill_house_rules(t, h),
      'glossary', r ->> 'glossary',
      'mark', r ->> 'mark')));
  end loop;
  return jsonb_build_object(
    'version', v.version,
    'title', case when exists (select 1 from public.agreement_signatures s
                                where s.account_id = p_account_id and s.signer = 'kid' and s.version < v.version)
                  then 'Your Big Bucks agreement (version ' || v.version || ')'
                  else 'Your Big Bucks agreement' end,
    'intro', public.fill_house_rules(v.intro, h),
    'rules', v_rules,
    'promises', v.promises,
    'sign_line', v.sign_line,
    'name', (select a.name from public.accounts a where a.id = p_account_id));
end;
$$;

revoke all on function public.agreement_render(integer, uuid) from public, anon, authenticated, service_role;

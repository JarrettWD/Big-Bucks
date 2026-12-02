-- Block 2, S3 (block-2-plan, approved by Dad 2026-11-30):
--   1. Recent alerts on the Dashboard (Dad, 2026-10-29): "3 alerts in the last 24 hours, all
--      resolved", tap for details, so alerts that clear within a run aren't invisible.
--   2. The safety net records that it fired (Dad, 2026-10-19): when anyone sees "Something went
--      wrong on this screen", the app records which screen and when. No error text is stored (it
--      could contain anything), and nothing personal: the screen is the app's own path with any
--      ids taken out, and who is the sign-in (Dad sees her name through it).
-- No money function touched; no change to the nightly.

-- 1. The safety net's record ------------------------------------------------------------------------

create table public.screen_errors (
  id         bigint generated always as identity primary key,
  user_id    uuid not null references auth.users (id) on delete cascade,
  screen     text not null check (screen ~ '^/[a-z0-9/:_-]{0,79}$'),
  created_at timestamptz not null default public.app_now()
);
comment on table public.screen_errors is
  'Each time the app''s safety net showed "Something went wrong on this screen": the screen (its path, ids taken out) and who. No error text. Append-only; parent only. Block 2, S3.';
create index screen_errors_recent_idx on public.screen_errors (created_at desc);
create index screen_errors_user_idx on public.screen_errors (user_id, created_at desc);
create trigger screen_errors_no_update_delete before update or delete on public.screen_errors
  for each row execute function public.reject_append_only_change();
create trigger screen_errors_no_truncate before truncate on public.screen_errors
  for each statement execute function public.reject_append_only_change();
alter table public.screen_errors enable row level security;
create policy screen_errors_read on public.screen_errors for select to authenticated
  using ((select public.is_parent()));
revoke all on public.screen_errors from public, anon, authenticated, service_role;
grant select on public.screen_errors to authenticated, service_role;
revoke all on sequence public.screen_errors_id_seq from public, anon, authenticated, service_role;

-- Anyone signed in (a girl or Dad) records the screen it happened on. At most 20 an hour per
-- sign-in, so a screen failing in a loop can't fill the table; past that it quietly records nothing.
create function public.record_screen_error(p_screen text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_screen text;
begin
  if v_user is null then
    return false;
  end if;
  -- Only the path's own words: anything else (an id, a query) becomes ":id".
  select '/' || coalesce(string_agg(case when s ~ '^[a-z][a-z-]{0,29}$' then s else ':id' end, '/' order by n), '')
    into v_screen
    from unnest(string_to_array(btrim(split_part(split_part(coalesce(p_screen, '/'), '?', 1), '#', 1), '/'), '/'))
         with ordinality as x(s, n)
   where s <> '';
  v_screen := left(coalesce(v_screen, '/'), 80);
  if (select count(*) from public.screen_errors e
       where e.user_id = v_user and e.created_at > public.app_now() - interval '1 hour') >= 20 then
    return false;
  end if;
  insert into public.screen_errors (user_id, screen) values (v_user, v_screen);
  return true;
end;
$$;
comment on function public.record_screen_error(text) is
  'The safety net fired on this screen (block 2, S3). Anyone signed in; at most 20 an hour per sign-in. Stores the path with ids taken out, never the error.';
revoke all on function public.record_screen_error(text) from public, anon, authenticated, service_role;
grant execute on function public.record_screen_error(text) to authenticated;

-- The pre-launch reset clears it with the rest of the test history.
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
               'public.outbox', 'private.kid_pin_resets', 'public.sell_reflections', 'public.screen_errors'];
$$;

-- 2. Recent alerts: every alert raised in the last 24 hours (open or resolved), and every time the
-- safety net fired. Read-only, parent only.
create function public.parent_recent_alerts()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_since timestamptz := public.app_now() - interval '24 hours';
begin
  perform public.require_parent();
  return jsonb_build_object(
    'hours', 24,
    'alerts', coalesce((
      select jsonb_agg(jsonb_build_object(
               'id', al.id,
               'kind', al.kind,
               'kid', a.name,
               'is_test', coalesce(a.is_test, false) or al.is_quiet,
               'message', al.message,
               'raised', public.fmt_moment(al.created_at),
               'resolved', case when al.resolved_at is not null then public.fmt_moment(al.resolved_at) end,
               'open', al.resolved_at is null)
             order by al.created_at desc, al.id desc)
        from public.alerts al left join public.accounts a on a.id = al.account_id
       where al.created_at >= v_since), '[]'::jsonb),
    'screens', coalesce((
      select jsonb_agg(jsonb_build_object(
               'screen', e.screen,
               'who', case when p.role = 'parent' then null else a.name end,
               'is_test', coalesce(a.is_test, false),
               'at', public.fmt_moment(e.created_at))
             order by e.created_at desc, e.id desc)
        from public.screen_errors e
        left join public.profiles p on p.user_id = e.user_id
        left join public.accounts a on a.id = p.account_id
       where e.created_at >= v_since), '[]'::jsonb));
end;
$$;
comment on function public.parent_recent_alerts() is
  'The Dashboard''s recent alerts (block 2, S3): every alert raised in the last 24 hours, open or resolved, and every time the safety net fired. Read-only; parent only.';
revoke all on function public.parent_recent_alerts() from public, anon, authenticated, service_role;
grant execute on function public.parent_recent_alerts() to authenticated, service_role;

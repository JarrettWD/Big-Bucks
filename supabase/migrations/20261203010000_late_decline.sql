-- Block 2, M3: the database refuses a late Decline (Dad, 2026-11-27; block-2-plan M3, approved
-- 2026-11-30). Until now decline_request still worked on a request past its expires_at, until the
-- evening run expired it: the request then ended "declined" instead of "ran out of time", and a
-- withdrawal's hold came off at the Decline instead of at the run. Decline releases a hold, so
-- this is a money-path change.
--
-- decline_request_unlogged: the committed function (20261002100000_parent_actions.sql, renamed in
-- 20261011000000_parent_audit_approvals.sql), word for word, with ONE addition: the same expiry
-- check approve_request_unlogged has (20261012000000_request_expiry_dashboard.sql), with the same
-- words. decline_request (the logged wrapper) and parent_decision_preview call it, so both refuse.
-- Known answers: supabase/tests/late_decline_test.sql (with a fingerprint of the committed body).

create or replace function public.decline_request_unlogged(p_request_id bigint, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_req public.requests;
  v_reason text := nullif(btrim(coalesce(p_reason, '')), '');
begin
  perform public.require_parent();
  if v_reason is null then
    raise exception 'Please give a reason, so she knows why.';
  end if;

  select * into v_req from public.requests r where r.id = p_request_id for update;
  if not found then
    raise exception 'There''s no request %.', p_request_id;
  end if;
  if v_req.status <> 'pending' then
    raise exception 'This request isn''t waiting for an answer (it''s %).', v_req.status;
  end if;
  if v_req.type = 'move' then
    raise exception 'Moves go through on their own: only deposits and withdrawals need your approval.';
  end if;
  if public.app_now() >= v_req.expires_at then
    raise exception 'This request ran out of time on % (after % days), so it has expired. She can make a new one.',
      public.fmt_moment(v_req.expires_at), public.request_days(v_req);
  end if;

  update public.requests
     set status = 'declined', decided_at = public.app_now(), parent_note = v_reason
   where id = v_req.id;

  perform public.notify(v_req.account_id, 'request', 'Dad said not this time',
    'Your request to ' || case v_req.type when 'deposit' then 'put in ' else 'take out ' end
      || public.fmt_money(v_req.amount_cents) || ' wasn''t approved. Dad said: "' || v_reason || '"',
    'declined:' || v_req.id, p_request_id => v_req.id);
end;
$$;

revoke all on function public.decline_request_unlogged(bigint, text) from public, anon, authenticated, service_role;

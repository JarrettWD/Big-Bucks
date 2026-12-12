-- R2 follow-up (Moose, Dec 11): a sale's "price fixed" flag matched its fix lines by a pattern, so a
-- fix of request 120 also marked request 12 (and a dividend fix, whose key ends in the account's id,
-- could mark a request its id starts with). It now compares the key's request part exactly.
-- kid_sale_results: from 20261202010000_selling_lines.sql. One change: the 'fixed' test.

create or replace function public.kid_sale_results(p_account_id uuid)
returns jsonb
language plpgsql stable
security definer
set search_path = ''
as $$
begin
  if p_account_id is null or not coalesce(public.can_read_account(p_account_id), false) then
    raise exception 'You can only see your own account.' using errcode = '42501';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'request_id', r.id,
             'sold_cents', sv.amount_cents,
             'cost_cents', -fd.amount_cents,
             'asked_cents', r.amount_cents,
             'price_fell', coalesce(fd.note like '%The price fell, so%', false),
             -- A fix of this sale's own close: its key is fix:close:<fund>:<date>:<request>, then
             -- nothing or :r2… / :money / :dividends. The request is the fifth part exactly, so
             -- request 120 (or a dividend fix, which ends in her account's id) never marks request 12.
             'fixed', exists (select 1 from public.transactions c
                               where c.account_id = r.account_id and c.type = 'correction'
                                 and c.posting_key like 'fix:close:%'
                                 and split_part(c.posting_key, ':', 5) = r.id::text))
             order by r.id)
      from public.requests r
      join public.transactions sv on sv.account_id = r.account_id and sv.posting_key = 'trade:' || r.id || ':savings'
      join public.transactions fd on fd.account_id = r.account_id and fd.posting_key = 'trade:' || r.id || ':fund'
     where r.account_id = p_account_id and r.type = 'move' and r.from_vehicle = 'stock' and r.status = 'settled'),
    '[]'::jsonb);
end;
$$;
comment on function public.kid_sale_results(uuid) is
  'Block 2, S4: each settled sale''s money in and the cost of its units, from her ledger lines; whether the price fell so it sold everything; whether its close was fixed. Read-only.';
revoke all on function public.kid_sale_results(uuid) from public, anon, authenticated, service_role;
grant execute on function public.kid_sale_results(uuid) to authenticated, service_role;

-- ceil_div refuses a zero or negative divisor (Dad, Dec 11, from R6's finding). With a negative divisor it
-- rounded the wrong way (7 ÷ -2 gave -2, not -3), and zero crashed with a raw "division by zero". Every
-- caller divides by 4 × days × den, which is always above zero, so no amount changes. A null divisor still
-- gives null, as before.
--
-- ceil_div: from 20261018020000_audit_jobs.sql. One change: the guard.
create or replace function public.ceil_div(p_a numeric, p_b numeric)
returns bigint
language plpgsql immutable
set search_path = ''
as $$
declare
  v_q numeric;
begin
  -- A missing divisor still gives nothing back, as before.
  if p_b <= 0 then
    raise exception 'ceil_div needs a divisor above zero (got %).', p_b;
  end if;
  v_q := div(p_a, p_b);
  if v_q * p_b < p_a then
    v_q := v_q + 1;
  end if;
  return v_q::bigint;
end;
$$;

revoke all on function public.ceil_div(numeric, numeric) from public, anon, authenticated, service_role;

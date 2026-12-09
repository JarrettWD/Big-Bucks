-- R5 (review fixes, docs/plans/review-fixes-plan.md): kids can't read Dad's notes or "who changed it" (S3).
-- Row-level security hides rows, not columns. Signed-in callers (kids and parents alike: the app reads
-- none of these tables directly, and Dad's screens read them through the parent functions, which run
-- with the owner's rights) lose SELECT on these columns. Decided (Moose, 2026-12-08): every note
-- column, plus changed_by and cancelled_by (and rates.created_by, the same kind). Kept visible:
-- market_holidays.name (exchange holidays' names share it; Record a market closure now says "The girls
-- can see this.") and agreement_signatures.signed_by. Her own notes still reach her through the
-- functions that show them (my_activity and the rest), so the app doesn't change.
-- The table-level SELECT for authenticated becomes a column list. service_role and backup_reader keep
-- every column; anon gets nothing, as before. A column added later is hidden from signed-in callers
-- until a migration grants it.

-- settings: hides note, changed_by
revoke select on table public.settings from authenticated;
grant select (id, key, value, effective_date, created_at) on table public.settings to authenticated;

-- rates: hides note, created_by
revoke select on table public.rates from authenticated;
grant select (id, vehicle, gic_term, rate, effective_date, end_date, is_special, created_at) on table public.rates to authenticated;

-- cancellations: hides note, cancelled_by
revoke select on table public.cancellations from authenticated;
grant select (id, rate_id, setting_id, cancelled_at) on table public.cancellations to authenticated;

-- requests: hides parent_note
revoke select on table public.requests from authenticated;
grant select (id, account_id, type, from_vehicle, to_vehicle, fund_id, gic_term, gic_id, amount_cents, sell_all, status, held_cents, held_units, reflection, created_at, decided_at, settled_at, expires_at) on table public.requests to authenticated;

-- questions: hides parent_reply
revoke select on table public.questions from authenticated;
grant select (id, account_id, transaction_id, message, status, created_at, answered_at) on table public.questions to authenticated;

-- transactions: hides note
revoke select on table public.transactions from authenticated;
grant select (id, account_id, vehicle, fund_id, gic_id, type, amount_cents, units, unit_price, request_id, posting_key, reverses_id, posted_at, effective_at, corrects_id, corrects_request_id, question_id, counts_as) on table public.transactions to authenticated;

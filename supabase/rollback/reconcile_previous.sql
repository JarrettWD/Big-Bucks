-- Rollback for block 2, M1 (d) (20261204000000_reconcile_linear.sql): go back to the committed
-- reconcile check. NOT a migration: it lives outside supabase/migrations so nothing applies it by
-- itself. If it is ever needed, it becomes a new migration (committed migrations are never edited),
-- reviewed and pushed like any other.
--
-- What it does: the fast check is renamed out of the way and the kept old check takes its name back.
-- reconcile() calls reconcile_account_core by name, so the very next run uses the old check. The
-- dividend posting calculation was never changed, so nothing about money moves. The fast functions
-- stay in the database (owner only), unused.
--
-- Proved by supabase/tests/reconcile_rollback_test.sql: inside a transaction, this file's statements
-- give back the committed function body byte for byte, and reconcile still runs clean.

alter function public.reconcile_account_core(uuid, date, date, date) rename to reconcile_account_core_fast;
alter function public.reconcile_account_core_previous(uuid, date, date, date) rename to reconcile_account_core;
revoke all on function public.reconcile_account_core(uuid, date, date, date) from public, anon, authenticated, service_role;
revoke all on function public.reconcile_account_core_fast(uuid, date, date, date) from public, anon, authenticated, service_role;

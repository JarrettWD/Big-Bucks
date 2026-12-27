-- R1 (review fixes, docs/plans/review-fixes-plan.md): the alert raised when one trade can't settle.
-- In its own migration: a new enum value can be used only once the migration that adds it has committed.
alter type public.alert_kind add value if not exists 'trade_failed';

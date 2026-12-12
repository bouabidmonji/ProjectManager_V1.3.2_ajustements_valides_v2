-- Preserve the imported global consumed-credit amount while tracking payments entered afterwards.
-- Existing payment rows are treated as already included in the imported legacy total.
ALTER TABLE project_payments
  ADD COLUMN IF NOT EXISTS included_in_legacy_consumed BOOLEAN DEFAULT TRUE;

UPDATE project_payments
SET included_in_legacy_consumed = TRUE
WHERE included_in_legacy_consumed IS NULL;

-- New payments are incremental and must be added to the legacy consumed-credit amount.
ALTER TABLE project_payments
  ALTER COLUMN included_in_legacy_consumed SET DEFAULT FALSE,
  ALTER COLUMN included_in_legacy_consumed SET NOT NULL;

CREATE INDEX IF NOT EXISTS idx_project_payments_incremental
  ON project_payments(project_id, payment_date)
  WHERE included_in_legacy_consumed = FALSE;

COMMENT ON COLUMN project_payments.included_in_legacy_consumed IS
  'TRUE for payment rows already represented in projects.legacy_consumed_credits; FALSE for payments to add to that imported baseline.';

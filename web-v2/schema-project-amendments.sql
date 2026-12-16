-- Registre des avenants des marchés
CREATE TABLE IF NOT EXISTS project_amendments (
  id BIGSERIAL PRIMARY KEY,
  project_id BIGINT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  amendment_number VARCHAR(80) NOT NULL,
  reference VARCHAR(160),
  signed_date DATE NOT NULL,
  amount NUMERIC(15,3) NOT NULL CHECK (amount <> 0),
  attachment_filename TEXT,
  attachment_stored_filename TEXT,
  attachment_mime_type VARCHAR(120),
  attachment_size BIGINT,
  created_by BIGINT REFERENCES app_users(id),
  updated_by BIGINT REFERENCES app_users(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(project_id, amendment_number)
);
CREATE INDEX IF NOT EXISTS idx_project_amendments_project_date
  ON project_amendments(project_id, signed_date, id);

-- Le crédit actualisé devient le montant adjugé augmenté du cumul des avenants.
UPDATE projects p
SET updated_cost = COALESCE(p.awarded_amount, 0)
WHERE p.updated_cost IS DISTINCT FROM COALESCE(p.awarded_amount, 0);

-- Registre des crédits supplémentaires par exercice.
-- Chaque attribution est individuelle, cumulable et obligatoirement justifiée par le PV du conseil.
-- À exécuter une seule fois sur la base PostgreSQL V2.
CREATE TABLE IF NOT EXISTS project_credit_supplements (
  id BIGSERIAL PRIMARY KEY,
  project_id BIGINT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  fiscal_year INTEGER NOT NULL CHECK (fiscal_year BETWEEN 2000 AND 2200),
  decision_date DATE NOT NULL,
  amount NUMERIC(18,3) NOT NULL CHECK (amount > 0),
  pv_reference TEXT NOT NULL CHECK (length(trim(pv_reference)) BETWEEN 1 AND 160),
  pv_original_filename TEXT NOT NULL,
  pv_stored_filename TEXT NOT NULL UNIQUE,
  pv_mime_type TEXT NOT NULL CHECK (pv_mime_type IN ('application/pdf','image/jpeg','image/png')),
  pv_file_size BIGINT NOT NULL CHECK (pv_file_size > 0 AND pv_file_size <= 20971520),
  created_by BIGINT REFERENCES app_users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_project_credit_supplements_project_year
  ON project_credit_supplements(project_id, fiscal_year, decision_date, id);

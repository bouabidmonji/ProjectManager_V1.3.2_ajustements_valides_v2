-- MUNIPILOT — Gestion des marchés résiliés et de leur reprise
-- Migration additive : ne supprime ni ne modifie les données financières historiques.

CREATE TABLE IF NOT EXISTS project_markets (
  id bigserial PRIMARY KEY,
  project_id bigint NOT NULL REFERENCES projects(id) ON DELETE RESTRICT,
  sequence_no integer NOT NULL CHECK (sequence_no > 0),
  contract_reference varchar(160),
  company_name varchar(200),
  awarded_amount numeric(15,3) NOT NULL DEFAULT 0 CHECK (awarded_amount >= 0),
  status text NOT NULL CHECK (status IN ('active','terminated','completed')),
  award_date date,
  start_date date,
  termination_date date,
  termination_reason text,
  termination_settlement_amount numeric(15,3) NOT NULL DEFAULT 0 CHECK (termination_settlement_amount >= 0),
  guarantee_bond_presented boolean NOT NULL DEFAULT false,
  guarantee_bond_reference varchar(160),
  created_by bigint REFERENCES app_users(id),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(project_id, sequence_no)
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_project_markets_one_active
  ON project_markets(project_id) WHERE status='active';

ALTER TABLE project_payments
  ADD COLUMN IF NOT EXISTS market_id bigint REFERENCES project_markets(id) ON DELETE RESTRICT,
  ADD COLUMN IF NOT EXISTS retention_amount numeric(15,3) NOT NULL DEFAULT 0
    CHECK (retention_amount >= 0),
  ADD COLUMN IF NOT EXISTS guarantee_bond_presented boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS guarantee_bond_reference varchar(160);

CREATE INDEX IF NOT EXISTS idx_project_markets_project
  ON project_markets(project_id, sequence_no DESC);
CREATE INDEX IF NOT EXISTS idx_project_payments_market
  ON project_payments(market_id);

COMMENT ON TABLE project_markets IS
  'Historique des marchés successifs d’un même projet. La résiliation clôt le marché, pas le projet.';
COMMENT ON COLUMN project_payments.amount IS
  'Montant net effectivement payé à l’entreprise. Le montant de retenue de garantie est enregistré séparément.';
COMMENT ON COLUMN project_payments.retention_amount IS
  'Retenue de garantie réellement prélevée sur le décompte, à conserver jusqu’au règlement définitif.';

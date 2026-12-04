-- Suivi annuel des consommations et conservation des données financières globales.
-- Migration additive : ne modifie et ne remplace aucun champ financier de projects.
-- À exécuter une seule fois sur une base PostgreSQL V2 après validation sur une copie.

CREATE TABLE IF NOT EXISTS project_annual_payment_baselines (
  project_id BIGINT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  fiscal_year INTEGER NOT NULL DEFAULT 2026 CHECK (fiscal_year = 2026),
  payments_before_year NUMERIC(18,3) NOT NULL DEFAULT 0 CHECK (payments_before_year >= 0),
  note TEXT,
  entered_by BIGINT REFERENCES app_users(id) ON DELETE SET NULL,
  entered_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (project_id, fiscal_year)
);

-- Correction facultative du montant annuel 2026. NULL = calcul automatique.
CREATE TABLE IF NOT EXISTS project_annual_payment_adjustments (
  project_id BIGINT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  fiscal_year INTEGER NOT NULL DEFAULT 2026 CHECK (fiscal_year = 2026),
  year_payments_manual NUMERIC(18,3) CHECK (year_payments_manual IS NULL OR year_payments_manual >= 0),
  note TEXT,
  entered_by BIGINT REFERENCES app_users(id) ON DELETE SET NULL,
  entered_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (project_id, fiscal_year)
);

-- Mouvements datés des crédits actualisés : montant signé, positif ou négatif.
CREATE TABLE IF NOT EXISTS project_credit_movements (
  id BIGSERIAL PRIMARY KEY,
  project_id BIGINT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  effective_date DATE NOT NULL,
  movement_type TEXT NOT NULL CHECK (
    movement_type IN ('initial_allocation','additional_credit','credit_adjustment','transfer_in','transfer_out')
  ),
  amount_delta NUMERIC(18,3) NOT NULL CHECK (amount_delta <> 0),
  reference TEXT,
  source_entity TEXT,
  source_entity_id BIGINT,
  created_by BIGINT REFERENCES app_users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_credit_movements_project_date
  ON project_credit_movements(project_id, effective_date, id);

-- Résultat par exercice. Un exercice clôturé conserve son instantané.
CREATE TABLE IF NOT EXISTS project_annual_financials (
  project_id BIGINT NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  fiscal_year INTEGER NOT NULL CHECK (fiscal_year BETWEEN 2000 AND 2200),
  opening_credit NUMERIC(18,3) NOT NULL DEFAULT 0,
  net_credit_movements NUMERIC(18,3) NOT NULL DEFAULT 0,
  available_credit NUMERIC(18,3) NOT NULL DEFAULT 0,
  payments_before_year NUMERIC(18,3) NOT NULL DEFAULT 0,
  year_payments NUMERIC(18,3) NOT NULL DEFAULT 0,
  closing_balance NUMERIC(18,3) NOT NULL DEFAULT 0,
  annual_consumption_rate NUMERIC(9,4),
  global_consumed_credits NUMERIC(18,3) NOT NULL DEFAULT 0,
  is_complete BOOLEAN NOT NULL DEFAULT FALSE,
  calculated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  closed_at TIMESTAMPTZ,
  closed_by BIGINT REFERENCES app_users(id) ON DELETE SET NULL,
  PRIMARY KEY (project_id, fiscal_year)
);
CREATE INDEX IF NOT EXISTS idx_project_annual_financials_year
  ON project_annual_financials(fiscal_year, project_id);

COMMENT ON TABLE project_annual_payment_baselines IS
  'Cumul manuel des paiements antérieurs au 01/01/2026 ; le consommé global Excel reste inchangé.';
COMMENT ON TABLE project_annual_payment_adjustments IS
  'Correction manuelle facultative des paiements 2026 ; NULL signifie calcul automatique.';
COMMENT ON TABLE project_credit_movements IS
  'Historique daté des mouvements qui modifient le crédit actualisé d’un projet.';
COMMENT ON TABLE project_annual_financials IS
  'Calcul annuel complémentaire ; ne remplace jamais les données financières globales du projet.';

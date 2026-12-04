-- Suivi annuel de la consommation des crédits
-- À exécuter une seule fois sur la base PostgreSQL V2.
-- Les données globales de projects restent inchangées par cette migration.

-- Saisie de référence unique pour reconstituer les paiements antérieurs au 01/01/2026.
-- Le montant est un cumul manuel historique ; les paiements à partir de 2026 restent
-- enregistrés individuellement dans project_payments avec leur date réelle.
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

-- Mouvements datés des crédits actualisés : ajouts, ajustements et transferts.
-- amount_delta est signé : positif = crédit entrant ; négatif = crédit sortant.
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

-- Résultats calculés par exercice. Les valeurs sont recalculables tant que
-- closed_at est NULL ; une clôture annuelle pourra ensuite figer le résultat.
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
  'Cumul manuel des paiements antérieurs à 2026 ; ne remplace jamais le crédit consommé global.';
COMMENT ON TABLE project_credit_movements IS
  'Historique interne daté des mouvements affectant le crédit actualisé d’un projet.';
COMMENT ON TABLE project_annual_financials IS
  'Calcul annuel complémentaire ; ne remplace pas les données financières globales du projet.';

-- Correction manuelle facultative du total des paiements de l'exercice 2026.
-- Table distincte pour ne pas confondre cette correction avec la reconstitution antérieure à 2026.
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
COMMENT ON TABLE project_annual_payment_adjustments IS
  'Correction manuelle facultative du total des paiements 2026 ; NULL signifie calcul automatique.';

-- MUNIPILOT — Registre des reliquats et réaffectations par lots
-- À exécuter une seule fois sur la base PostgreSQL de l'application.

ALTER TABLE projects
  ADD COLUMN IF NOT EXISTS awarded_amount numeric(15,3),
  ADD COLUMN IF NOT EXISTS adjudication_residual_used numeric(15,3) NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS other_funding_origin text NOT NULL DEFAULT 'unknown',
  ADD COLUMN IF NOT EXISTS other_funding_provider text;

DO $constraint$
BEGIN
 IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='projects_other_funding_origin_check') THEN
  ALTER TABLE projects ADD CONSTRAINT projects_other_funding_origin_check
   CHECK (other_funding_origin IN ('unknown','transferred_fund','other_non_transferred'));
 END IF;
END
$constraint$;

CREATE TABLE IF NOT EXISTS project_residual_sources (
  id bigserial PRIMARY KEY,
  project_id bigint NOT NULL REFERENCES projects(id) ON DELETE RESTRICT,
  source_type text NOT NULL CHECK (source_type IN ('adjudication','final')),
  source_amount numeric(15,3) NOT NULL CHECK (source_amount >= 0),
  available_amount numeric(15,3) NOT NULL DEFAULT 0 CHECK (available_amount >= 0),
  status text NOT NULL CHECK (status IN ('reserved','available','partially_reallocated','reallocated','exhausted')),
  decision text,
  pv_reference varchar(160),
  pv_date date,
  release_reason text,
  released_at timestamptz,
  created_by bigint REFERENCES app_users(id),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(project_id, source_type),
  CHECK (available_amount <= source_amount)
);

CREATE TABLE IF NOT EXISTS reallocation_batches (
  id bigserial PRIMARY KEY,
  reference varchar(40) NOT NULL UNIQUE,
  pv_reference varchar(160) NOT NULL,
  pv_date date NOT NULL,
  notes text,
  status text NOT NULL DEFAULT 'validated' CHECK (status IN ('validated','cancelled')),
  total_amount numeric(15,3) NOT NULL CHECK (total_amount > 0),
  created_by bigint REFERENCES app_users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS reallocation_allocations (
  id bigserial PRIMARY KEY,
  batch_id bigint NOT NULL REFERENCES reallocation_batches(id) ON DELETE RESTRICT,
  source_id bigint NOT NULL REFERENCES project_residual_sources(id) ON DELETE RESTRICT,
  beneficiary_project_id bigint NOT NULL REFERENCES projects(id) ON DELETE RESTRICT,
  amount numeric(15,3) NOT NULL CHECK (amount > 0),
  funder_name varchar(200),
  funder_consent_reference varchar(160),
  funder_consent_date date,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE reallocation_allocations ADD COLUMN IF NOT EXISTS funder_name varchar(200);
ALTER TABLE reallocation_allocations ADD COLUMN IF NOT EXISTS funder_consent_reference varchar(160);
ALTER TABLE reallocation_allocations ADD COLUMN IF NOT EXISTS funder_consent_date date;

CREATE INDEX IF NOT EXISTS idx_residual_sources_status_type ON project_residual_sources(source_type,status);
CREATE INDEX IF NOT EXISTS idx_reallocation_allocations_source ON reallocation_allocations(source_id);
CREATE INDEX IF NOT EXISTS idx_reallocation_allocations_beneficiary ON reallocation_allocations(beneficiary_project_id);

COMMENT ON TABLE project_residual_sources IS 'Origine et disponibilité des reliquats après adjudication, clôture définitive ou annulation de projet. Pour un projet annulé, seul le crédit restant non consommé est réaffectable.';
COMMENT ON TABLE reallocation_batches IS 'Décisions de réaffectation budgétaire validées par PV du conseil.';
COMMENT ON TABLE reallocation_allocations IS 'Ancien modèle source-beneficiaire conservé en lecture pour préserver l’historique. Les nouveaux lots utilisent reallocation_batch_sources et reallocation_batch_beneficiaries sans appariement individuel.';


CREATE TABLE IF NOT EXISTS reallocation_batch_documents (
 id bigserial PRIMARY KEY,
 batch_id bigint NOT NULL UNIQUE REFERENCES reallocation_batches(id) ON DELETE CASCADE,
 original_filename varchar(255) NOT NULL,
 stored_filename varchar(255) NOT NULL,
 mime_type varchar(100) NOT NULL,
 file_size bigint NOT NULL,
 uploaded_by bigint REFERENCES app_users(id),
 created_at timestamptz NOT NULL DEFAULT now()
);


-- Reliquat distinct issu du règlement intégral du marché adjugé.
ALTER TABLE project_residual_sources DROP CONSTRAINT IF EXISTS project_residual_sources_source_type_check;
ALTER TABLE project_residual_sources ADD CONSTRAINT project_residual_sources_source_type_check CHECK (source_type IN ('adjudication','final','contract_settlement','cancelled_project'));


-- Réaffectations en deux tableaux indépendants : sources et bénéficiaires.
-- Les anciennes lignes reallocation_allocations sont conservées comme historique.
ALTER TABLE reallocation_batches
  ALTER COLUMN pv_reference DROP NOT NULL,
  ALTER COLUMN pv_date DROP NOT NULL,
  ADD COLUMN IF NOT EXISTS pv_required boolean NOT NULL DEFAULT true;
ALTER TABLE reallocation_batches DROP CONSTRAINT IF EXISTS reallocation_batches_status_check;
ALTER TABLE reallocation_batches ADD CONSTRAINT reallocation_batches_status_check
  CHECK (status IN ('pending_pv','validated','cancelled'));

CREATE TABLE IF NOT EXISTS reallocation_batch_sources (
  id bigserial PRIMARY KEY,
  batch_id bigint NOT NULL REFERENCES reallocation_batches(id) ON DELETE RESTRICT,
  source_id bigint NOT NULL REFERENCES project_residual_sources(id) ON DELETE RESTRICT,
  project_code_snapshot varchar(80),
  chapter_code varchar(160),
  paragraph_code varchar(160),
  amount numeric(15,3) NOT NULL CHECK (amount > 0),
  funder_name varchar(200),
  funder_consent_reference varchar(160),
  funder_consent_date date,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS reallocation_batch_beneficiaries (
  id bigserial PRIMARY KEY,
  batch_id bigint NOT NULL REFERENCES reallocation_batches(id) ON DELETE RESTRICT,
  beneficiary_project_id bigint NOT NULL REFERENCES projects(id) ON DELETE RESTRICT,
  project_code_snapshot varchar(80),
  chapter_code varchar(160),
  paragraph_code varchar(160),
  amount numeric(15,3) NOT NULL CHECK (amount > 0),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_reallocation_batch_sources_batch ON reallocation_batch_sources(batch_id);
CREATE INDEX IF NOT EXISTS idx_reallocation_batch_sources_source ON reallocation_batch_sources(source_id);
CREATE INDEX IF NOT EXISTS idx_reallocation_batch_beneficiaries_batch ON reallocation_batch_beneficiaries(batch_id);
CREATE INDEX IF NOT EXISTS idx_reallocation_batch_beneficiaries_project ON reallocation_batch_beneficiaries(beneficiary_project_id);

COMMENT ON TABLE reallocation_batch_sources IS 'Table 1 du lot : crédits prélevés sur les reliquats sources, avec photographie du chapitre et du paragraphe.';
COMMENT ON TABLE reallocation_batch_beneficiaries IS 'Table 2 du lot : crédits affectés aux projets bénéficiaires, sans lien individuel artificiel avec une ligne source.';

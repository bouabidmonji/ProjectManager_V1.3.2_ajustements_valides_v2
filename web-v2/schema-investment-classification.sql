-- Classification analytique des investissements communaux
-- À exécuter une fois sur PostgreSQL après sauvegarde.
ALTER TABLE projects
  ADD COLUMN IF NOT EXISTS investment_family varchar(30),
  ADD COLUMN IF NOT EXISTS investment_category varchar(30);

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='projects_investment_family_check') THEN
    ALTER TABLE projects ADD CONSTRAINT projects_investment_family_check
      CHECK (investment_family IS NULL OR investment_family IN ('infrastructure','embellishment','material'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='projects_investment_category_check') THEN
    ALTER TABLE projects ADD CONSTRAINT projects_investment_category_check
      CHECK (investment_category IS NULL OR investment_category IN ('roads','public_lighting','sanitation','drinking_water'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='projects_investment_classification_check') THEN
    ALTER TABLE projects ADD CONSTRAINT projects_investment_classification_check
      CHECK (
        (investment_family='infrastructure' AND investment_category IN ('roads','public_lighting','sanitation','drinking_water'))
        OR (investment_family IN ('embellishment','material') AND investment_category IS NULL)
        OR investment_family IS NULL
      );
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS projects_investment_family_idx
  ON projects(investment_family, investment_category);

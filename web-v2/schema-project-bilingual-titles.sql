-- Intitulés bilingues des projets (migration idempotente)
-- Les intitulés existants sont conservés en arabe ; les traductions françaises
-- seront renseignées progressivement depuis la fiche de chaque projet.
ALTER TABLE projects ADD COLUMN IF NOT EXISTS title_fr TEXT;
ALTER TABLE projects ADD COLUMN IF NOT EXISTS title_ar TEXT;

UPDATE projects
SET title_ar = title
WHERE NULLIF(BTRIM(title_ar), '') IS NULL
  AND NULLIF(BTRIM(title), '') IS NOT NULL;

-- title reste conservé pour compatibilité avec les anciennes intégrations.

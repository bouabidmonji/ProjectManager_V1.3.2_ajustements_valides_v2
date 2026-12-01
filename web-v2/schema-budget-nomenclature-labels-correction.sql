-- Correction de trois libellés du référentiel budgétaire.
-- Migration additive sur les libellés uniquement : aucun code ni projet n'est modifié.
BEGIN;

UPDATE app_settings
SET label_fr='Travaux d’aménagement et de réhabilitation',
    label_ar='أشغال التهيئة وإعادة التأهيل',
    updated_at=now()
WHERE group_key='project_category' AND code='06.614';

UPDATE app_settings
SET label_fr='Études des plans d’aménagement urbain',
    label_ar='دراسة مخططات التهيئة العمرانية',
    updated_at=now()
WHERE group_key='project_subcategory' AND code='06.600/01';

UPDATE app_settings
SET label_fr='Installation de régulateurs de tension',
    label_ar='تركيز معدلات التوتر الكهربائي',
    updated_at=now()
WHERE group_key='project_subcategory' AND code='06.610/02';

COMMIT;

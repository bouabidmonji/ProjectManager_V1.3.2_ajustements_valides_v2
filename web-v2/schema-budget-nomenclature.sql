-- Référentiel budgétaire communal (extrait du tableau C transmis).
-- Migration additive et idempotente : les anciennes valeurs des projets sont conservées.
-- Exécuter après web-v2/schema-app-settings.sql.

BEGIN;

-- Qualification des fonds inscrits sous « Autres sources ».
ALTER TABLE projects ADD COLUMN IF NOT EXISTS other_funding_origin TEXT NOT NULL DEFAULT 'unknown';
ALTER TABLE projects ADD COLUMN IF NOT EXISTS other_funding_provider TEXT;
DO $constraint$
BEGIN
 IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='projects_other_funding_origin_check') THEN
  ALTER TABLE projects ADD CONSTRAINT projects_other_funding_origin_check
   CHECK (other_funding_origin IN ('unknown','transferred_fund','other_non_transferred'));
 END IF;
END
$constraint$;

-- Les codes officiels sont enregistrés dans les groupes déjà utilisés par les fiches projet.
-- Les sous-paragraphes utilisent un code hiérarchique unique : CHAPITRE/PARAGRAPHE.
WITH chapters(code,label_fr,label_ar,sort_order) AS (
 VALUES
 ('06.600','Études','الدراسات',600),
 ('06.601','Acquisition de terrains','اقتناء أراضي',601),
 ('06.602','Acquisition de bâtiments','اقتناء مباني',602),
 ('06.603','Bâtiments administratifs : création, extension et aménagement','البنايات الإدارية: إحداث وتوسعة وتهيئة',603),
 ('06.604','Équipements administratifs','تجهيزات إدارية',604),
 ('06.605','Programmes et équipements informatiques','البرامج والتجهيزات الإعلامية',605),
 ('06.606','Acquisition de matériel et équipements','اقتناء معدات وتجهيزات',606),
 ('06.607','Frais de publicité et annonces','مصاريف الإشهار والإعلانات',607),
 ('06.608','Acquisition de moyens de transport','اقتناء وسائل النقل',608),
 ('06.609','Dépenses diverses','نفقات مختلفة',609),
 ('06.610','Éclairage','الإنارة',610),
 ('06.611','Eau potable','الماء الصالح للشراب',611),
 ('06.612','Assainissement','التطهير',612),
 ('06.613','Routes et pistes','الطرقات والمسالك',613),
 ('06.614','Travaux d’aménagement et d’embellissement','أشغال التهيئة والتهذيب',614),
 ('06.615','Espaces verts et entrées des villes','المساحات الخضراء ومداخل المدن',615),
 ('06.616','Équipements collectifs culturels, jeunesse, sport et enfance','بناء التجهيزات الجماعية للثقافة والشباب والرياضة والطفولة وتهيئتها',616),
 ('06.617','Construction et aménagement d’ouvrages à caractère économique','بناء وتهيئة المنشآت ذات الصبغة الاقتصادية',617)
)
INSERT INTO app_settings(group_key,code,label_fr,label_ar,metadata,sort_order,is_active,is_system)
SELECT 'project_category',code,label_fr,label_ar,
       jsonb_build_object('budget_level','chapter','budget_part','06','source','tableau C'),
       sort_order,true,true
FROM chapters
ON CONFLICT(group_key,code) DO UPDATE SET
 label_fr=EXCLUDED.label_fr,label_ar=EXCLUDED.label_ar,
 metadata=app_settings.metadata||EXCLUDED.metadata,sort_order=EXCLUDED.sort_order,
 is_active=true,is_system=true,updated_at=now();

WITH paragraphs(chapter_code,code,label_fr,label_ar,sort_order) AS (
 VALUES
 ('06.600','01','Études d’exemples d’aménagement urbain','دراسة أمثلة التهيئة العمرانية',10),
 ('06.600','02','Études des plans de circulation','دراسة مخططات المرور',20),
 ('06.600','03','Études informatiques','دراسات الإعلامية',30),
 ('06.600','20','Autres études','دراسات أخرى',200),
 ('06.603','01','Palais municipal','قصر البلدية',10),
 ('06.603','02','Circonscription municipale','الدائرة البلدية',20),
 ('06.603','03','Dépôt municipal','المستودع البلدي',30),
 ('06.603','04','Autres bâtiments administratifs','بنايات إدارية أخرى',40),
 ('06.603','05','Travaux d’aménagement divers','أشغال تهيئة مختلفة',50),
 ('06.603','06','Travaux d’entretien et de maintenance','أشغال الصيانة والتعهّد',60),
 ('06.605','01','Projets informatiques intégrés','مشاريع مندمجة للإعلامية',10),
 ('06.605','02','Systèmes d’échange d’informations','نظم تبادل المعلومات',20),
 ('06.605','20','Programmes et équipements informatiques divers','برامج وتجهيزات إعلامية مختلفة',200),
 ('06.606','01','Acquisition de matériel de propreté et de voirie','اقتناء معدات النظافة والطرقات',10),
 ('06.606','02','Acquisition d’autres matériels et équipements','اقتناء معدات وتجهيزات أخرى',20),
 ('06.610','01','Éclairage public','الإنارة العمومية',10),
 ('06.610','02','Installation de régulateurs de pression','تركيز معدلات الضغط',20),
 ('06.610','03','Installation de signalisations lumineuses','نصب الإشارات الضوئية',30),
 ('06.610','04','Travaux d’entretien et de maintenance','أشغال الصيانة والتعهّد',40),
 ('06.611','01','Entretien des ouvrages d’eau potable','صيانة هياكل الماء الصالح للشراب',10),
 ('06.611','02','Travaux divers','أشغال مختلفة',20),
 ('06.612','01','Réseau d’eaux usées','تركيز شبكة قنوات المياه المستعملة',10),
 ('06.612','02','Réseau d’évacuation des eaux pluviales','تركيز شبكة تصريف مياه الأمطار',20),
 ('06.612','03','Travaux d’entretien et de maintenance','أشغال الصيانة والتعهّد',30),
 ('06.613','01','Construction de trottoirs','بناء الأرصفة',10),
 ('06.613','02','Revêtement des routes','تعبيد الطرقات',20),
 ('06.613','03','Travaux d’entretien et de maintenance','أشغال الصيانة والتعهّد',30),
 ('06.614','01','Entretien et embellissement des logements','تعهّد المساكن وتهذيبها',10),
 ('06.614','02','Entretien des bâtiments menaçant ruine','تعهّد البنايات المتداعية للسقوط',20),
 ('06.614','03','Aménagement et équipement des plages','تهيئة الشواطئ وتجهيزها',30),
 ('06.614','04','Création et aménagement de décharges contrôlées et centres de transfert','إحداث المصبات المراقبة ومراكز التحويل وتهيئتها',40),
 ('06.614','05','Aménagement et entretien des cimetières','تهيئة المقابر وصيانتها',50),
 ('06.614','06','Autres opérations d’aménagement et d’embellissement','عمليات التهيئة والتهذيب الأخرى',60),
 ('06.615','01','Aménagement des jardins publics','تهيئة الحدائق العمومية',10),
 ('06.615','02','Aménagement des parcs','تهيئة المنتزهات',20),
 ('06.615','03','Embellissement des entrées des villes','تجميل مداخل المدن',30),
 ('06.615','04','Aménagement des espaces verts','تهيئة المساحات الخضراء',40),
 ('06.615','05','Autres opérations d’aménagement et d’embellissement','عمليات التهيئة والتجميل الأخرى',50),
 ('06.616','01','Construction et aménagement de bibliothèques publiques','بناء المكتبات العمومية وتهيئتها',10),
 ('06.616','02','Contribution à la construction de maisons de jeunes et de culture','المساهمة في بناء دور الشباب والثقافة',20),
 ('06.616','03','Construction et aménagement de clubs pour jeunes et enfants','بناء نوادي الشباب والطفولة وتهيئتها',30),
 ('06.616','04','Construction et aménagement d’installations sportives','بناء المنشآت الرياضية وتهيئتها',40),
 ('06.616','05','Acquisition d’équipements culturels et sportifs','اقتناء تجهيزات ثقافية ورياضية',50),
 ('06.616','06','Construction et aménagement de jardins d’enfants','بناء رياض الأطفال وتهيئتها',60),
 ('06.616','07','Construction et aménagement de salles de spectacles','بناء وتهيئة قاعات العروض',70),
 ('06.616','08','Construction et aménagement de théâtres de plein air','بناء مسارح الهواء الطلق وتهيئتها',80),
 ('06.616','09','Construction et aménagement de centres informatiques pour enfants','بناء مراكز الإعلامية الموجهة للطفل وتهيئتها',90),
 ('06.616','20','Autres équipements collectifs','بناء تجهيزات جماعية أخرى وتهيئتها',200),
 ('06.616','21','Travaux d’entretien et de maintenance','أشغال الصيانة والتعهّد',210),
 ('06.617','01','Construction et aménagement de marchés, quartiers et locaux commerciaux','بناء الأسواق والأحياء والمحلات التجارية وتهيئتها',10),
 ('06.617','02','Construction et aménagement de locaux industriels et artisanaux','بناء المحلات الصناعية والحرفية وتهيئتها',20),
 ('06.617','03','Construction et aménagement de zones industrielles et artisanales','بناء المناطق الصناعية والحرفية وتهيئتها',30),
 ('06.617','04','Construction et aménagement d’abattoirs','بناء المسالخ وتهيئتها',40),
 ('06.617','05','Construction et aménagement de salles des fêtes','بناء قاعات الأفراح وتهيئتها',50),
 ('06.617','06','Construction et aménagement de bains et douches','بناء الحمامات والأدواش وتهيئتها',60),
 ('06.617','07','Construction et aménagement de parkings','بناء مآوي السيارات وتهيئتها',70),
 ('06.617','20','Autres ouvrages économiques','بناء منشآت اقتصادية أخرى وتهيئتها',200),
 ('06.617','21','Travaux d’entretien et de maintenance','أشغال الصيانة والتعهّد',210)
),
parents AS (
 SELECT id,code FROM app_settings WHERE group_key='project_category'
)
INSERT INTO app_settings(group_key,code,label_fr,label_ar,parent_id,metadata,sort_order,is_active,is_system)
SELECT 'project_subcategory',p.chapter_code||'/'||p.code,p.label_fr,p.label_ar,c.id,
       jsonb_build_object('budget_level','paragraph','chapter_code',p.chapter_code,'paragraph_code',p.code,'source','tableau C'),
       p.sort_order,true,true
FROM paragraphs p JOIN parents c ON c.code=p.chapter_code
ON CONFLICT(group_key,code) DO UPDATE SET
 label_fr=EXCLUDED.label_fr,label_ar=EXCLUDED.label_ar,parent_id=EXCLUDED.parent_id,
 metadata=app_settings.metadata||EXCLUDED.metadata,sort_order=EXCLUDED.sort_order,
 is_active=true,is_system=true,updated_at=now();

-- Table de correspondance : les anciennes catégories restent inchangées tant qu'une
-- correspondance explicite n'a pas été validée par l'administrateur.
CREATE TABLE IF NOT EXISTS project_budget_legacy_mapping (
 id BIGSERIAL PRIMARY KEY,
 legacy_category TEXT NOT NULL,
 legacy_subcategory TEXT NOT NULL DEFAULT '',
 chapter_code TEXT NOT NULL,
 paragraph_code TEXT,
 created_by BIGINT REFERENCES app_users(id) ON DELETE SET NULL,
 created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
 UNIQUE(legacy_category,legacy_subcategory),
 CHECK(paragraph_code IS NULL OR paragraph_code LIKE chapter_code||'/%')
);

CREATE OR REPLACE VIEW project_budget_classification_pending AS
SELECT p.category AS legacy_category,p.subcategory AS legacy_subcategory,
       COUNT(*)::integer AS project_count,
       array_agg(p.project_code ORDER BY p.project_code) AS project_codes
FROM projects p
LEFT JOIN app_settings c
 ON c.group_key='project_category' AND c.code=p.category
AND c.metadata->>'budget_level'='chapter' AND c.is_active=true
LEFT JOIN app_settings sc
 ON sc.group_key='project_subcategory' AND sc.code=p.subcategory
AND sc.parent_id=c.id AND sc.metadata->>'budget_level'='paragraph' AND sc.is_active=true
WHERE NULLIF(trim(p.category),'') IS NOT NULL
  AND (c.id IS NULL OR (NULLIF(trim(p.subcategory),'') IS NOT NULL AND sc.id IS NULL))
GROUP BY p.category,p.subcategory
ORDER BY COUNT(*) DESC,p.category,p.subcategory;

COMMENT ON TABLE project_budget_legacy_mapping IS
'Correspondance validée entre anciennes catégories de projets et nomenclature budgétaire officielle. Les anciennes valeurs ne sont jamais écrasées automatiquement.';
COMMENT ON VIEW project_budget_classification_pending IS
'Anciennes classifications de projets restant à examiner et à rattacher manuellement à la nomenclature officielle.';

COMMIT;

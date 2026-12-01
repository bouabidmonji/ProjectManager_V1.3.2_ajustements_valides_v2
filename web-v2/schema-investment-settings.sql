-- Référentiels administrables : origines de financement et familles/catégories d'investissement.
-- À exécuter une seule fois après sauvegarde PostgreSQL.
BEGIN;
INSERT INTO app_settings(group_key,code,label_fr,label_ar,sort_order,is_active,is_system)
VALUES
 ('other_funding_origin','unknown','À qualifier','غير محدد',0,true,true),
 ('other_funding_origin','transferred_fund','Fonds transféré (bailleur)','تمويل محوّل من جهة مانحة',10,true,true),
 ('other_funding_origin','other_non_transferred','Autre source non transférée','مصدر آخر غير محوّل',20,true,true),
 ('investment_family','infrastructure','Infrastructure','البنية التحتية',10,true,true),
 ('investment_family','embellishment','Embellissement','التهيئة والتجميل',20,true,true),
 ('investment_family','material','Acquisition de matériel de propreté','اقتناء معدات النظافة',30,true,true),
 ('investment_category','roads','Routes et pistes','الطرقات والمسالك',10,true,true),
 ('investment_category','public_lighting','Éclairage public','الإنارة العمومية',20,true,true),
 ('investment_category','sanitation','Assainissement','التطهير',30,true,true),
 ('investment_category','drinking_water','Eau potable','الماء الصالح للشراب',40,true,true)
ON CONFLICT(group_key,code) DO NOTHING;
COMMIT;

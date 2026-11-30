-- Autoriser tous les types de documents actifs définis dans Paramètres.
-- À exécuter après schema-documents.sql et schema-payment-documents.sql.
-- Les valeurs déjà enregistrées sont conservées.
ALTER TABLE project_documents
  DROP CONSTRAINT IF EXISTS project_documents_document_type_check;

ALTER TABLE project_documents
  ADD CONSTRAINT project_documents_document_type_check
  CHECK (length(trim(document_type)) > 0);

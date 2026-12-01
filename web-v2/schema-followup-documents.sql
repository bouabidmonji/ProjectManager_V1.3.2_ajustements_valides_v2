-- Pièces jointes propres à chaque suivi technique.
-- À exécuter une seule fois dans la base Project Manager V2.
-- Les fichiers physiques restent dans DOCUMENT_STORAGE_DIR (storage/documents par défaut).
CREATE TABLE IF NOT EXISTS project_followup_documents (
 id BIGSERIAL PRIMARY KEY,
 followup_id BIGINT NOT NULL REFERENCES project_followups(id) ON DELETE CASCADE,
 original_filename TEXT NOT NULL,
 stored_filename TEXT NOT NULL UNIQUE,
 mime_type TEXT NOT NULL CHECK (mime_type IN ('application/pdf','image/jpeg','image/png','image/webp')),
 file_size BIGINT NOT NULL CHECK (file_size > 0 AND file_size <= 20971520),
 uploaded_by BIGINT REFERENCES app_users(id) ON DELETE SET NULL,
 created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_project_followup_documents_followup
 ON project_followup_documents(followup_id,created_at,id);

-- Rollback: Remove checklist_id column from photos table
DROP INDEX IF EXISTS idx_photos_checklist;

ALTER TABLE photos
DROP COLUMN IF EXISTS checklist_id;

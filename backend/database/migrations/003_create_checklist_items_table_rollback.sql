-- Rollback migration: Remove checklist_items table and related structures

-- Drop triggers
DROP TRIGGER IF EXISTS trigger_update_checklist_progress_on_delete ON checklist_items;
DROP TRIGGER IF EXISTS trigger_update_checklist_progress_on_update ON checklist_items;
DROP TRIGGER IF EXISTS trigger_update_checklist_progress_on_insert ON checklist_items;
DROP TRIGGER IF EXISTS update_checklist_items_updated_at ON checklist_items;
DROP TRIGGER IF EXISTS update_checklist_templates_updated_at ON checklist_templates;

-- Drop functions
DROP FUNCTION IF EXISTS update_checklist_progress();

-- Drop indexes
DROP INDEX IF EXISTS idx_checklist_items_checklist;
DROP INDEX IF EXISTS idx_checklist_items_completed;
DROP INDEX IF EXISTS idx_checklist_items_order;
DROP INDEX IF EXISTS idx_checklist_items_completed_by;
DROP INDEX IF EXISTS idx_checklist_items_priority;
DROP INDEX IF EXISTS idx_media_attachments_item;
DROP INDEX IF EXISTS idx_media_attachments_type;
DROP INDEX IF EXISTS idx_media_attachments_uploaded_by;
DROP INDEX IF EXISTS idx_template_items_template;
DROP INDEX IF EXISTS idx_template_items_order;
DROP INDEX IF EXISTS idx_checklist_templates_industry;
DROP INDEX IF EXISTS idx_checklist_templates_category;

-- Drop tables
DROP TABLE IF EXISTS template_items;
DROP TABLE IF EXISTS checklist_templates;
DROP TABLE IF EXISTS media_attachments;
DROP TABLE IF EXISTS checklist_items;

-- Remove columns added to checklists table
ALTER TABLE checklists
  DROP COLUMN IF EXISTS description,
  DROP COLUMN IF EXISTS industry,
  DROP COLUMN IF EXISTS is_archived,
  DROP COLUMN IF EXISTS is_default,
  DROP COLUMN IF EXISTS total_items,
  DROP COLUMN IF EXISTS completed_items,
  DROP COLUMN IF EXISTS progress_percentage;

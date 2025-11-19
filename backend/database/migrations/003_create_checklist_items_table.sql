-- Migration: Create separate checklist_items table with proper relationships
-- This replaces the JSONB items column in checklists table with a proper relational structure

-- Create checklist_items table
CREATE TABLE IF NOT EXISTS checklist_items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  checklist_id UUID NOT NULL REFERENCES checklists(id) ON DELETE CASCADE,
  title VARCHAR(500) NOT NULL,
  item_description TEXT,
  is_completed BOOLEAN DEFAULT FALSE,
  completed_at TIMESTAMP,
  completed_by UUID REFERENCES users(id) ON DELETE SET NULL,
  completion_method VARCHAR(50) CHECK (completion_method IN ('Manual', 'Voice', 'Photo Detection', 'Video Detection', 'Auto Completed')),
  order_index INTEGER NOT NULL,
  is_required BOOLEAN DEFAULT FALSE,
  is_blocked BOOLEAN DEFAULT FALSE,
  block_reason TEXT,
  estimated_duration INTEGER, -- in seconds
  actual_duration INTEGER, -- in seconds
  priority VARCHAR(20) DEFAULT 'medium' CHECK (priority IN ('low', 'medium', 'high', 'critical')),
  dependency_ids UUID[] DEFAULT '{}', -- Array of checklist_item ids this item depends on
  photo_ids TEXT[] DEFAULT '{}', -- Array of photo UUIDs
  video_ids TEXT[] DEFAULT '{}', -- Array of video UUIDs
  voice_note_urls TEXT[] DEFAULT '{}', -- Array of voice note URLs
  ai_detection_confidence DECIMAL(5, 4),
  ai_detection_method VARCHAR(100),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Update checklists table to add new fields
ALTER TABLE checklists
  ADD COLUMN IF NOT EXISTS description TEXT,
  ADD COLUMN IF NOT EXISTS industry VARCHAR(100),
  ADD COLUMN IF NOT EXISTS is_archived BOOLEAN DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS is_default BOOLEAN DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS total_items INTEGER DEFAULT 0,
  ADD COLUMN IF NOT EXISTS completed_items INTEGER DEFAULT 0,
  ADD COLUMN IF NOT EXISTS progress_percentage DECIMAL(5, 2) DEFAULT 0.00;

-- Create indexes for performance
CREATE INDEX IF NOT EXISTS idx_checklist_items_checklist ON checklist_items(checklist_id);
CREATE INDEX IF NOT EXISTS idx_checklist_items_completed ON checklist_items(is_completed);
CREATE INDEX IF NOT EXISTS idx_checklist_items_order ON checklist_items(checklist_id, order_index);
CREATE INDEX IF NOT EXISTS idx_checklist_items_completed_by ON checklist_items(completed_by);
CREATE INDEX IF NOT EXISTS idx_checklist_items_priority ON checklist_items(priority);

-- Create trigger to update updated_at
CREATE TRIGGER update_checklist_items_updated_at
  BEFORE UPDATE ON checklist_items
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- Function to update checklist progress when items change
CREATE OR REPLACE FUNCTION update_checklist_progress()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE checklists
  SET
    total_items = (SELECT COUNT(*) FROM checklist_items WHERE checklist_id = COALESCE(NEW.checklist_id, OLD.checklist_id)),
    completed_items = (SELECT COUNT(*) FROM checklist_items WHERE checklist_id = COALESCE(NEW.checklist_id, OLD.checklist_id) AND is_completed = TRUE),
    progress_percentage = CASE
      WHEN (SELECT COUNT(*) FROM checklist_items WHERE checklist_id = COALESCE(NEW.checklist_id, OLD.checklist_id)) > 0
      THEN ((SELECT COUNT(*) FROM checklist_items WHERE checklist_id = COALESCE(NEW.checklist_id, OLD.checklist_id) AND is_completed = TRUE)::DECIMAL / (SELECT COUNT(*) FROM checklist_items WHERE checklist_id = COALESCE(NEW.checklist_id, OLD.checklist_id))::DECIMAL) * 100
      ELSE 0
    END,
    updated_at = CURRENT_TIMESTAMP
  WHERE id = COALESCE(NEW.checklist_id, OLD.checklist_id);

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger to automatically update checklist progress
CREATE TRIGGER trigger_update_checklist_progress_on_insert
  AFTER INSERT ON checklist_items
  FOR EACH ROW
  EXECUTE FUNCTION update_checklist_progress();

CREATE TRIGGER trigger_update_checklist_progress_on_update
  AFTER UPDATE ON checklist_items
  FOR EACH ROW
  EXECUTE FUNCTION update_checklist_progress();

CREATE TRIGGER trigger_update_checklist_progress_on_delete
  AFTER DELETE ON checklist_items
  FOR EACH ROW
  EXECUTE FUNCTION update_checklist_progress();

-- Create media_attachments table for checklist items
CREATE TABLE IF NOT EXISTS media_attachments (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  checklist_item_id UUID NOT NULL REFERENCES checklist_items(id) ON DELETE CASCADE,
  media_type VARCHAR(20) NOT NULL CHECK (media_type IN ('Photo', 'Video', 'Voice Note')),
  url TEXT NOT NULL,
  thumbnail_url TEXT,
  file_name VARCHAR(255) NOT NULL,
  file_size BIGINT,
  mime_type VARCHAR(100),
  uploaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  uploaded_by UUID REFERENCES users(id) ON DELETE SET NULL,
  ai_analysis_result TEXT,
  ai_confidence DECIMAL(5, 4),
  detected_tasks TEXT[] DEFAULT '{}',
  analysis_completed_at TIMESTAMP,
  -- Video specific fields
  duration INTEGER, -- in seconds
  frame_count INTEGER,
  analyzed_frames JSONB DEFAULT '[]'
);

-- Create indexes for media_attachments
CREATE INDEX IF NOT EXISTS idx_media_attachments_item ON media_attachments(checklist_item_id);
CREATE INDEX IF NOT EXISTS idx_media_attachments_type ON media_attachments(media_type);
CREATE INDEX IF NOT EXISTS idx_media_attachments_uploaded_by ON media_attachments(uploaded_by);

-- Create checklist_templates table for reusable templates
CREATE TABLE IF NOT EXISTS checklist_templates (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(255) NOT NULL,
  description TEXT,
  industry VARCHAR(100),
  category VARCHAR(50) CHECK (category IN ('Installation', 'Inspection', 'Maintenance', 'Repair', 'Safety', 'Quality Control', 'Project Setup', 'Project Closeout', 'Custom')),
  is_default BOOLEAN DEFAULT FALSE,
  is_custom BOOLEAN DEFAULT FALSE,
  created_by UUID REFERENCES users(id) ON DELETE SET NULL,
  usage_count INTEGER DEFAULT 0,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create template_items table
CREATE TABLE IF NOT EXISTS template_items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  template_id UUID NOT NULL REFERENCES checklist_templates(id) ON DELETE CASCADE,
  title VARCHAR(500) NOT NULL,
  item_description TEXT,
  order_index INTEGER NOT NULL,
  is_required BOOLEAN DEFAULT FALSE,
  dependency_ids UUID[] DEFAULT '{}',
  estimated_duration INTEGER, -- in seconds
  suggested_photos TEXT[] DEFAULT '{}',
  ai_detection_keywords TEXT[] DEFAULT '{}'
);

-- Create indexes for templates
CREATE INDEX IF NOT EXISTS idx_template_items_template ON template_items(template_id);
CREATE INDEX IF NOT EXISTS idx_template_items_order ON template_items(template_id, order_index);
CREATE INDEX IF NOT EXISTS idx_checklist_templates_industry ON checklist_templates(industry);
CREATE INDEX IF NOT EXISTS idx_checklist_templates_category ON checklist_templates(category);

-- Create trigger for template updated_at
CREATE TRIGGER update_checklist_templates_updated_at
  BEFORE UPDATE ON checklist_templates
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

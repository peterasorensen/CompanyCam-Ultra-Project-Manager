-- Migration: Add checklist_id column to photos table
-- Date: 2025-11-19
-- Description: Photos can optionally be associated with a checklist

-- Add the checklist_id column if it doesn't exist
ALTER TABLE photos
ADD COLUMN IF NOT EXISTS checklist_id UUID REFERENCES checklists(id) ON DELETE SET NULL;

-- Create index for performance
CREATE INDEX IF NOT EXISTS idx_photos_checklist ON photos(checklist_id);

-- Migration successful

-- Add checklist_id column to photos table
ALTER TABLE photos
ADD COLUMN IF NOT EXISTS checklist_id UUID REFERENCES checklists(id) ON DELETE SET NULL;

-- Create index for better query performance
CREATE INDEX IF NOT EXISTS idx_photos_checklist ON photos(checklist_id);

-- Add comment for documentation
COMMENT ON COLUMN photos.checklist_id IS 'Optional reference to a checklist item this photo is associated with';

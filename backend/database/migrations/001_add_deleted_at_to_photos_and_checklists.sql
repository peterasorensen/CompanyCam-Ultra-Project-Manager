-- Migration: Add deleted_at column to photos and checklists tables
-- This enables soft deletion for photos and checklists when projects are deleted

-- Add deleted_at column to photos table if it doesn't exist
ALTER TABLE photos ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMP;

-- Add deleted_at column to checklists table if it doesn't exist
ALTER TABLE checklists ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMP;

-- Create indexes for deleted_at columns to improve query performance
CREATE INDEX IF NOT EXISTS idx_photos_deleted ON photos(deleted_at);
CREATE INDEX IF NOT EXISTS idx_checklists_deleted ON checklists(deleted_at);

-- Update existing queries to filter out soft-deleted records
-- Note: Application code should be updated to include "WHERE deleted_at IS NULL"
-- in queries to exclude soft-deleted records

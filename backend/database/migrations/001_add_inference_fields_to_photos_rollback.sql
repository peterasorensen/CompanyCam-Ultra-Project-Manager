-- Rollback Migration: Remove inference fields from photos table
-- Created: 2025-11-16
-- Description: Rolls back the addition of inference fields

-- Drop indexes first
DROP INDEX IF EXISTS idx_photos_inference_data;
DROP INDEX IF EXISTS idx_photos_model_version;

-- Remove columns from photos table
ALTER TABLE photos
DROP COLUMN IF EXISTS model_version,
DROP COLUMN IF EXISTS inference_data,
DROP COLUMN IF EXISTS inference_image_url,
DROP COLUMN IF EXISTS original_image_url;

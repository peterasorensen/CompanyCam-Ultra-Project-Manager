-- Migration: Add inference fields to photos table
-- Created: 2025-11-16
-- Description: Adds fields to support storing ML inference results for photos

-- Add new columns to photos table for inference support
ALTER TABLE photos
ADD COLUMN IF NOT EXISTS original_image_url TEXT,
ADD COLUMN IF NOT EXISTS inference_image_url TEXT,
ADD COLUMN IF NOT EXISTS inference_data JSONB DEFAULT '{}',
ADD COLUMN IF NOT EXISTS model_version TEXT;

-- Add comment to explain the purpose of new fields
COMMENT ON COLUMN photos.original_image_url IS 'URL to the original uploaded image before any processing';
COMMENT ON COLUMN photos.inference_image_url IS 'URL to the image with inference annotations/overlays';
COMMENT ON COLUMN photos.inference_data IS 'JSON object containing inference results: predictions, confidence scores, bounding boxes, etc.';
COMMENT ON COLUMN photos.model_version IS 'Version identifier of the ML model used for inference';

-- Create index on model_version for querying photos by model version
CREATE INDEX IF NOT EXISTS idx_photos_model_version ON photos(model_version);

-- Create GIN index on inference_data for efficient JSONB queries
CREATE INDEX IF NOT EXISTS idx_photos_inference_data ON photos USING GIN (inference_data);

-- Example inference_data structure (for documentation):
-- {
--   "predictions": [
--     {
--       "class": "roof_damage",
--       "confidence": 0.95,
--       "bbox": {"x": 100, "y": 150, "width": 200, "height": 180},
--       "label": "Missing shingles"
--     }
--   ],
--   "summary": {
--     "total_detections": 3,
--     "primary_issue": "roof_damage",
--     "avg_confidence": 0.87
--   },
--   "inference_timestamp": "2025-11-16T10:30:00Z",
--   "processing_time_ms": 234
-- }

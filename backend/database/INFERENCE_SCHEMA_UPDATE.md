# Inference Schema Update - Implementation Guide

## Overview

This document describes the database schema updates to support storing ML inference results for photos in the CompanyCam application.

## Changes Summary

### New Fields Added to `photos` Table

| Field Name | Type | Nullable | Description |
|------------|------|----------|-------------|
| `original_image_url` | TEXT | YES | URL to the original uploaded image before processing |
| `inference_image_url` | TEXT | YES | URL to the image with inference annotations/overlays |
| `inference_data` | JSONB | YES | JSON object containing inference results (predictions, confidence scores, bounding boxes, etc.) |
| `model_version` | TEXT | YES | Version identifier of the ML model used for inference |

### New Indexes

- `idx_photos_model_version` - B-tree index on `model_version` for filtering photos by model version
- `idx_photos_inference_data` - GIN index on `inference_data` for efficient JSONB queries

## Migration Files

### Location
```
backend/database/migrations/
├── 001_add_inference_fields_to_photos.sql          # Forward migration
├── 001_add_inference_fields_to_photos_rollback.sql # Rollback migration
└── README.md                                        # Migration documentation
```

### Running the Migration

#### Option 1: Using the migration script
```bash
cd backend/database
./run-migration.sh 001
```

#### Option 2: Using psql directly
```bash
psql -h <host> -U <user> -d companycam -f backend/database/migrations/001_add_inference_fields_to_photos.sql
```

#### Option 3: For AWS RDS
```bash
psql -h <rds-endpoint> -U postgres -d companycam
\i backend/database/migrations/001_add_inference_fields_to_photos.sql
```

### Rolling Back
```bash
cd backend/database
./run-migration.sh 001 rollback
```

## TypeScript Type Updates

### Updated Files
- `/backend/src/types/index.ts` - Core type definitions
- `/backend/src/types/inference-examples.ts` - Example usage and helper functions

### New TypeScript Interfaces

#### InferenceData
```typescript
interface InferenceData {
  predictions: Prediction[];
  summary?: InferenceSummary;
  inference_timestamp?: string;
  processing_time_ms?: number;
  model_name?: string;
  model_confidence_threshold?: number;
  raw_output?: Record<string, any>;
}
```

#### Prediction
```typescript
interface Prediction {
  class: string;              // e.g., "roof_damage", "structural_crack"
  confidence: number;          // 0.0 to 1.0
  bbox?: BoundingBox;         // Bounding box coordinates
  label?: string;             // Human-readable label
  polygon?: Array<{x: number; y: number}>;  // For irregular shapes
  attributes?: Record<string, any>;         // Additional metadata
}
```

#### BoundingBox
```typescript
interface BoundingBox {
  x: number;      // Top-left x coordinate
  y: number;      // Top-left y coordinate
  width: number;  // Box width
  height: number; // Box height
}
```

#### InferenceSummary
```typescript
interface InferenceSummary {
  total_detections: number;
  primary_issue?: string;
  avg_confidence: number;
  severity?: 'low' | 'medium' | 'high' | 'critical';
  categories?: Record<string, number>;
}
```

### Updated Photo Interface
```typescript
interface Photo {
  // ... existing fields ...

  // New inference fields
  original_image_url?: string;
  inference_image_url?: string;
  inference_data?: InferenceData;
  model_version?: string;
}
```

## Example Usage

### 1. Storing Inference Results

```typescript
import { Photo, InferenceData } from './types';

const inferenceResults: InferenceData = {
  predictions: [
    {
      class: 'roof_damage',
      confidence: 0.95,
      bbox: { x: 100, y: 150, width: 200, height: 180 },
      label: 'Missing shingles',
      attributes: {
        severity: 'high',
        estimated_repair_cost: 'medium'
      }
    }
  ],
  summary: {
    total_detections: 1,
    primary_issue: 'roof_damage',
    avg_confidence: 0.95,
    severity: 'high'
  },
  inference_timestamp: new Date().toISOString(),
  processing_time_ms: 234,
  model_name: 'roofing-damage-detector'
};

// Save to database
await db.query(`
  UPDATE photos
  SET
    inference_data = $1,
    model_version = $2,
    inference_image_url = $3
  WHERE id = $4
`, [
  JSON.stringify(inferenceResults),
  'v2.1.3',
  's3://bucket/inference/photo-123-annotated.jpg',
  photoId
]);
```

### 2. Querying Photos with Inference Data

```sql
-- Find all photos with high-confidence roof damage detections
SELECT
  p.id,
  p.url,
  p.inference_image_url,
  p.inference_data->'summary'->>'primary_issue' as issue,
  (p.inference_data->'summary'->>'avg_confidence')::float as confidence
FROM photos p
WHERE
  p.inference_data->'summary'->>'primary_issue' = 'roof_damage'
  AND (p.inference_data->'summary'->>'avg_confidence')::float > 0.8
ORDER BY
  (p.inference_data->'summary'->>'avg_confidence')::float DESC;
```

```sql
-- Find photos processed by a specific model version
SELECT id, url, model_version
FROM photos
WHERE model_version = 'v2.1.3'
  AND inference_data IS NOT NULL;
```

```sql
-- Get count of detections by severity
SELECT
  p.inference_data->'summary'->>'severity' as severity,
  COUNT(*) as photo_count
FROM photos p
WHERE p.inference_data->'summary' IS NOT NULL
GROUP BY p.inference_data->'summary'->>'severity'
ORDER BY photo_count DESC;
```

### 3. TypeScript Helper Functions

See `/backend/src/types/inference-examples.ts` for complete examples including:

- `getHighConfidencePredictions()` - Filter predictions by confidence threshold
- `groupPredictionsByClass()` - Group predictions by detection class
- `calculateBBoxArea()` - Calculate bounding box area
- `isPointInBBox()` - Check if a point is inside a bounding box
- `formatInferenceSummary()` - Format summary for display
- `hasInferenceData()` - Type guard for photos with inference data

## Schema Files Updated

The following schema files have been updated to include the new fields:

1. `/backend/src/db/schema.sql` - Main development schema
2. `/backend/infrastructure/scripts/init-schema.sql` - Infrastructure/deployment schema
3. `/backend/schema.sql` - Legacy schema (if used)

All schemas are kept in sync to prevent deployment issues.

## Data Structure Example

Here's a complete example of the `inference_data` JSONB structure:

```json
{
  "predictions": [
    {
      "class": "roof_damage",
      "confidence": 0.95,
      "bbox": {
        "x": 100,
        "y": 150,
        "width": 200,
        "height": 180
      },
      "label": "Missing shingles",
      "attributes": {
        "severity": "high",
        "estimated_repair_cost": "medium",
        "weather_related": true
      }
    },
    {
      "class": "vegetation_damage",
      "confidence": 0.73,
      "bbox": {
        "x": 300,
        "y": 400,
        "width": 180,
        "height": 160
      },
      "label": "Tree branch on roof"
    }
  ],
  "summary": {
    "total_detections": 2,
    "primary_issue": "roof_damage",
    "avg_confidence": 0.84,
    "severity": "high",
    "categories": {
      "roof_damage": 1,
      "vegetation_damage": 1
    }
  },
  "inference_timestamp": "2025-11-16T10:30:00Z",
  "processing_time_ms": 234,
  "model_name": "roofing-damage-detector",
  "model_confidence_threshold": 0.7,
  "raw_output": {
    "total_processed_frames": 1,
    "gpu_time_ms": 145,
    "preprocessing_time_ms": 44
  }
}
```

## Performance Considerations

1. **JSONB Indexing**: The GIN index on `inference_data` enables efficient queries on nested JSON fields
2. **Model Version Index**: B-tree index on `model_version` for fast filtering
3. **Nullable Fields**: All new fields are nullable to maintain backward compatibility
4. **Default Values**: `inference_data` defaults to `'{}'` for new records

## Testing Recommendations

1. Test migration on a development database first
2. Verify indexes were created: `\d photos` in psql
3. Test JSONB queries for performance
4. Validate TypeScript type safety in your IDE
5. Check that existing photos without inference data still work correctly

## Rollback Procedure

If issues arise, you can rollback the migration:

```bash
cd backend/database
./run-migration.sh 001 rollback
```

This will:
1. Drop the GIN and B-tree indexes
2. Remove the four new columns from the photos table

## Next Steps

1. Update API endpoints to accept and return inference data
2. Implement ML model integration to generate inference results
3. Create UI components to display inference results
4. Add validation for inference_data structure
5. Consider adding a separate `inferences` table if you need to track multiple inference runs per photo

## Support

For questions or issues, refer to:
- Migration README: `/backend/database/migrations/README.md`
- Type examples: `/backend/src/types/inference-examples.ts`
- This guide: `/backend/database/INFERENCE_SCHEMA_UPDATE.md`

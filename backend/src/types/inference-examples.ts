/**
 * Example usage of ML Inference types
 *
 * This file demonstrates how to work with the inference data structures
 * when processing photos with ML models.
 */

import { Photo, InferenceData, Prediction, BoundingBox, InferenceSummary } from './index';

/**
 * Example 1: Creating inference data for a roof damage detection
 */
export const roofDamageInferenceExample: InferenceData = {
  predictions: [
    {
      class: 'roof_damage',
      confidence: 0.95,
      bbox: { x: 100, y: 150, width: 200, height: 180 },
      label: 'Missing shingles',
      attributes: {
        severity: 'high',
        estimated_repair_cost: 'medium',
        weather_related: true
      }
    },
    {
      class: 'roof_damage',
      confidence: 0.87,
      bbox: { x: 450, y: 200, width: 150, height: 120 },
      label: 'Damaged flashing',
      attributes: {
        severity: 'medium',
        urgent: true
      }
    },
    {
      class: 'vegetation_damage',
      confidence: 0.73,
      bbox: { x: 300, y: 400, width: 180, height: 160 },
      label: 'Tree branch on roof'
    }
  ],
  summary: {
    total_detections: 3,
    primary_issue: 'roof_damage',
    avg_confidence: 0.85,
    severity: 'high',
    categories: {
      roof_damage: 2,
      vegetation_damage: 1
    }
  },
  inference_timestamp: '2025-11-16T10:30:00Z',
  processing_time_ms: 234,
  model_name: 'roofing-damage-detector',
  model_confidence_threshold: 0.7
};

/**
 * Example 2: Creating a photo object with inference results
 */
export const photoWithInferenceExample: Partial<Photo> = {
  id: '123e4567-e89b-12d3-a456-426614174000',
  project_id: '987fcdeb-51a2-43f1-9c4d-5e6f7a8b9c0d',
  user_id: '456789ab-cdef-1234-5678-90abcdef1234',
  url: 's3://companycam-photos/processed/photo-123-annotated.jpg',
  original_image_url: 's3://companycam-photos/original/photo-123.jpg',
  inference_image_url: 's3://companycam-photos/inference/photo-123-annotated.jpg',
  thumbnail_url: 's3://companycam-photos/thumbnails/photo-123-thumb.jpg',
  caption: 'Roof inspection - north side',
  inference_data: roofDamageInferenceExample,
  model_version: 'v2.1.3'
};

/**
 * Example 3: Polygon-based detection (for irregular shapes)
 */
export const wallCrackInferenceExample: InferenceData = {
  predictions: [
    {
      class: 'structural_crack',
      confidence: 0.91,
      label: 'Vertical wall crack',
      polygon: [
        { x: 100, y: 200 },
        { x: 105, y: 250 },
        { x: 102, y: 300 },
        { x: 98, y: 350 },
        { x: 100, y: 400 }
      ],
      attributes: {
        crack_width_mm: 2.5,
        length_cm: 45,
        structural_concern: true
      }
    }
  ],
  summary: {
    total_detections: 1,
    primary_issue: 'structural_crack',
    avg_confidence: 0.91,
    severity: 'critical'
  },
  inference_timestamp: '2025-11-16T11:15:00Z',
  processing_time_ms: 512
};

/**
 * Example 4: Helper function to filter high-confidence predictions
 */
export function getHighConfidencePredictions(
  inferenceData: InferenceData,
  threshold: number = 0.8
): Prediction[] {
  return inferenceData.predictions.filter(p => p.confidence >= threshold);
}

/**
 * Example 5: Helper function to group predictions by class
 */
export function groupPredictionsByClass(
  inferenceData: InferenceData
): Record<string, Prediction[]> {
  return inferenceData.predictions.reduce((acc, prediction) => {
    if (!acc[prediction.class]) {
      acc[prediction.class] = [];
    }
    acc[prediction.class].push(prediction);
    return acc;
  }, {} as Record<string, Prediction[]>);
}

/**
 * Example 6: Helper function to calculate bounding box area
 */
export function calculateBBoxArea(bbox: BoundingBox): number {
  return bbox.width * bbox.height;
}

/**
 * Example 7: Helper function to check if a point is inside a bounding box
 */
export function isPointInBBox(
  point: { x: number; y: number },
  bbox: BoundingBox
): boolean {
  return (
    point.x >= bbox.x &&
    point.x <= bbox.x + bbox.width &&
    point.y >= bbox.y &&
    point.y <= bbox.y + bbox.height
  );
}

/**
 * Example 8: Helper function to format inference summary for display
 */
export function formatInferenceSummary(summary: InferenceSummary): string {
  const severityEmoji = {
    low: '✓',
    medium: '⚠',
    high: '⚠⚠',
    critical: '🚨'
  };

  return `
    Total Detections: ${summary.total_detections}
    Primary Issue: ${summary.primary_issue || 'None'}
    Average Confidence: ${(summary.avg_confidence * 100).toFixed(1)}%
    Severity: ${summary.severity ? severityEmoji[summary.severity] : 'N/A'} ${summary.severity || 'Unknown'}
  `.trim();
}

/**
 * Example 9: Type guard to check if photo has inference data
 */
export function hasInferenceData(photo: Photo): photo is Photo & {
  inference_data: InferenceData;
  model_version: string;
} {
  return (
    photo.inference_data !== undefined &&
    photo.inference_data.predictions.length > 0 &&
    photo.model_version !== undefined
  );
}

/**
 * Example 10: Multi-class detection example (HVAC inspection)
 */
export const hvacInspectionExample: InferenceData = {
  predictions: [
    {
      class: 'hvac_unit',
      confidence: 0.98,
      bbox: { x: 200, y: 100, width: 400, height: 350 },
      label: 'Air conditioning unit',
      attributes: {
        brand: 'detected',
        age_estimate: 'modern'
      }
    },
    {
      class: 'rust',
      confidence: 0.82,
      bbox: { x: 250, y: 120, width: 80, height: 60 },
      label: 'Surface rust on casing'
    },
    {
      class: 'debris',
      confidence: 0.75,
      bbox: { x: 180, y: 430, width: 120, height: 90 },
      label: 'Leaves and debris accumulation'
    },
    {
      class: 'vegetation',
      confidence: 0.88,
      bbox: { x: 150, y: 400, width: 200, height: 150 },
      label: 'Overgrown vegetation near unit'
    }
  ],
  summary: {
    total_detections: 4,
    primary_issue: 'maintenance_required',
    avg_confidence: 0.86,
    severity: 'medium',
    categories: {
      hvac_unit: 1,
      rust: 1,
      debris: 1,
      vegetation: 1
    }
  },
  inference_timestamp: '2025-11-16T14:20:00Z',
  processing_time_ms: 189,
  model_name: 'hvac-inspection-v1',
  model_confidence_threshold: 0.65,
  raw_output: {
    total_processed_frames: 1,
    gpu_time_ms: 145,
    preprocessing_time_ms: 44
  }
};

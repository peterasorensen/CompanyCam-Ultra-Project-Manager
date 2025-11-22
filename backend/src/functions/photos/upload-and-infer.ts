import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { S3Client, PutObjectCommand } from '@aws-sdk/client-s3';
import { z } from 'zod';
import { v4 as uuidv4 } from 'uuid';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, validationErrorResponse, unauthorizedResponse, notFoundResponse, forbiddenResponse } from '../../utils/response';
import { validateInput } from '../../middleware/validator';
import { authenticateRequest } from '../../middleware/auth';
import { config } from '../../utils/config';
import axios from 'axios';
import { Project } from '../../types';

const s3Client = new S3Client({ region: config.aws.region });

const uploadAndInferSchema = z.object({
  projectId: z.string().uuid('Invalid project ID'),
  checklistId: z.string().uuid('Invalid checklist ID').optional().nullable(),
  fileName: z.string().min(1, 'File name is required'),
  fileType: z.string().min(1, 'File type is required'),
  imageData: z.string().min(1, 'Image data is required'), // base64 encoded image
  caption: z.string().optional().nullable(),
});

// Type is inferred from schema validation

interface RoboflowDetection {
  class: string;
  confidence: number;
  x: number;
  y: number;
  width: number;
  height: number;
}

interface RoboflowResponse {
  predictions: RoboflowDetection[];
  image: {
    width: number;
    height: number;
  };
  visualization?: string; // Base64 encoded visualization image
}

/**
 * Parse multipart/form-data from API Gateway event
 */
function parseMultipartFormData(event: APIGatewayProxyEvent): Record<string, any> {
  const contentType = event.headers['Content-Type'] || event.headers['content-type'] || '';

  if (!contentType.includes('multipart/form-data')) {
    throw new Error('Not multipart/form-data');
  }

  const boundary = contentType.split('boundary=')[1];
  if (!boundary) {
    throw new Error('No boundary found in Content-Type');
  }

  const body = event.isBase64Encoded
    ? Buffer.from(event.body || '', 'base64').toString('binary')
    : event.body || '';

  const parts = body.split(`--${boundary}`);
  const fields: Record<string, any> = {};

  for (const part of parts) {
    if (part.includes('Content-Disposition')) {
      const nameMatch = part.match(/name="([^"]+)"/);
      const filenameMatch = part.match(/filename="([^"]+)"/);

      if (nameMatch) {
        const fieldName = nameMatch[1];
        const contentStart = part.indexOf('\r\n\r\n') + 4;
        const contentEnd = part.lastIndexOf('\r\n');
        let content = part.substring(contentStart, contentEnd);

        if (filenameMatch) {
          // This is a file field - convert to base64
          const binaryData = content;
          fields[fieldName] = Buffer.from(binaryData, 'binary').toString('base64');
          fields[`${fieldName}_filename`] = filenameMatch[1];
        } else {
          // Regular text field
          fields[fieldName] = content;
        }
      }
    }
  }

  return fields;
}

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Photo upload and inference request received');

    // Authenticate request
    let user;
    try {
      user = authenticateRequest(event);
    } catch (error) {
      return unauthorizedResponse();
    }

    logger.setContext({ userId: user.userId });

    // Parse input - support both JSON and multipart/form-data
    let inputData: any;
    const contentType = event.headers['Content-Type'] || event.headers['content-type'] || '';

    if (contentType.includes('multipart/form-data')) {
      try {
        const formData = parseMultipartFormData(event);
        inputData = {
          projectId: formData.projectId,
          checklistId: formData.checklistId,
          fileName: formData.image_filename || formData.fileName || 'image.jpg',
          fileType: formData.fileType || 'image/jpeg',
          imageData: formData.image || formData.imageData,
          caption: formData.caption,
        };
      } catch (error) {
        logger.error('Failed to parse multipart form data', error);
        return errorResponse('Invalid multipart/form-data', 400, 'INVALID_FORM_DATA');
      }
    } else {
      // JSON body
      inputData = JSON.parse(event.body || '{}');
    }

    // Validate input
    const validation = validateInput(uploadAndInferSchema, inputData);

    if (!validation.success) {
      return validationErrorResponse(validation.errors);
    }

    const { projectId, checklistId, fileName, fileType, imageData, caption } = validation.data;

    // Verify project exists and user has access
    // Use LOWER() for case-insensitive UUID comparison
    const projectResult = await db.query<Project>(
      'SELECT * FROM projects WHERE LOWER(id::text) = LOWER($1) AND deleted_at IS NULL',
      [projectId]
    );

    if (projectResult.rows.length === 0) {
      logger.error('Project not found', { projectId, normalizedId: projectId.toLowerCase() });
      return notFoundResponse('Project');
    }

    const project = projectResult.rows[0];

    // Check access permissions
    if (user.role !== 'admin') {
      if (
        user.role === 'contractor' && project.contractor_id !== user.userId ||
        user.role === 'client' && project.client_id !== user.userId
      ) {
        return forbiddenResponse('You do not have access to this project');
      }
    }

    // Verify checklist if provided
    if (checklistId) {
      const checklistResult = await db.query(
        'SELECT * FROM checklists WHERE id = $1 AND project_id = $2 AND deleted_at IS NULL',
        [checklistId, projectId]
      );

      if (checklistResult.rows.length === 0) {
        return notFoundResponse('Checklist');
      }
    }

    // Check if Roboflow API key is configured
    const roboflowApiKey = process.env.ROBOFLOW_API_KEY;
    const roboflowModelId = process.env.ROBOFLOW_MODEL_ID || 'ultra-roof-damage-detector-ipf3o/6';

    if (!roboflowApiKey) {
      logger.error('Roboflow API key not configured');
      return errorResponse('AI detection service not configured', 500, 'SERVICE_NOT_CONFIGURED');
    }

    // Decode base64 image data
    let imageBuffer: Buffer;
    try {
      // Remove data URL prefix if present (e.g., "data:image/jpeg;base64,")
      const base64Data = imageData.replace(/^data:image\/\w+;base64,/, '');
      imageBuffer = Buffer.from(base64Data, 'base64');
    } catch (error) {
      logger.error('Failed to decode base64 image', error);
      return errorResponse('Invalid image data', 400, 'INVALID_IMAGE_DATA');
    }

    logger.info('Image decoded', { size: imageBuffer.length });

    // Generate unique identifiers and S3 keys
    const photoId = uuidv4();
    const timestamp = Date.now();
    const sanitizedFileName = fileName.replace(/[^a-zA-Z0-9.-]/g, '_');

    const originalKey = `photos/${projectId}/original/${timestamp}-${sanitizedFileName}`;
    const inferenceKey = `photos/${projectId}/inference/${timestamp}-${sanitizedFileName}`;

    // Upload original image to S3
    logger.info('Uploading original image to S3', { key: originalKey });

    const uploadOriginalCommand = new PutObjectCommand({
      Bucket: config.aws.s3Bucket,
      Key: originalKey,
      Body: imageBuffer,
      ContentType: fileType,
      Metadata: {
        projectId,
        checklistId: checklistId || '',
        userId: user.userId,
        caption: caption || '',
        photoId,
      },
    });

    await s3Client.send(uploadOriginalCommand);

    const originalUrl = `https://${config.aws.s3Bucket}.s3.${config.aws.region}.amazonaws.com/${originalKey}`;
    logger.info('Original image uploaded', { url: originalUrl });

    // Call Roboflow API for inference
    logger.info('Sending image to Roboflow for inference', { modelId: roboflowModelId });

    // Remove format=image to get JSON predictions instead of annotated image
    const roboflowUrl = `https://detect.roboflow.com/${roboflowModelId}?api_key=${roboflowApiKey}&confidence=40&overlap=30`;

    let roboflowResponse: RoboflowResponse;
    try {
      // Roboflow expects base64 string as the raw body
      const base64Image = imageBuffer.toString('base64');

      const response = await axios.post<RoboflowResponse>(
        roboflowUrl,
        base64Image,
        {
          headers: {
            'Content-Type': 'application/x-www-form-urlencoded',
          },
        }
      );
      roboflowResponse = response.data;

      // LOG FULL ROBOFLOW RESPONSE
      logger.info('FULL ROBOFLOW RESPONSE:', JSON.stringify(roboflowResponse, null, 2));
    } catch (error) {
      logger.error('Roboflow API error', error);

      if (axios.isAxiosError(error)) {
        logger.error('Roboflow API error details', {
          status: error.response?.status,
          data: error.response?.data,
        });
      }

      return errorResponse('AI detection service error', 500, 'AI_SERVICE_ERROR');
    }

    const predictions = roboflowResponse.predictions || [];
    logger.info('Roboflow inference complete', {
      predictionCount: predictions.length,
      predictions: predictions.map(p => ({
        class: p.class,
        confidence: p.confidence,
        x: p.x,
        y: p.y,
        width: p.width,
        height: p.height
      }))
    });

    // No visualization image - frontend will draw bounding boxes using predictions data
    const inferenceUrl = '';

    // Store original image dimensions and raw pixel coordinates
    // Frontend will normalize based on display size
    const imageWidth = roboflowResponse.image.width;
    const imageHeight = roboflowResponse.image.height;

    // Extract prediction data with raw pixel coordinates
    const predictionsData = predictions.map((detection) => ({
      class: detection.class,
      confidence: detection.confidence,
      bbox: {
        // Raw pixel coordinates from Roboflow (center-based)
        x: detection.x,
        y: detection.y,
        width: detection.width,
        height: detection.height
      },
    }));

    // Extract unique labels for ai_tags
    const tagLabels = Array.from(new Set(predictions.map(d => d.class)));

    // Create photo record in database
    await db.query(
      `INSERT INTO photos (
        id, project_id, checklist_id, uploaded_by, s3_key, s3_bucket, url,
        tags, caption, ai_analysis, model_version,
        original_image_url, inference_image_url, inference_data,
        created_at, updated_at
      ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)`,
      [
        photoId,
        projectId,
        checklistId || null,
        user.userId,
        originalKey,
        config.aws.s3Bucket,
        originalUrl, // Main URL field
        tagLabels,
        caption || null,
        JSON.stringify({
          predictions: predictionsData,
          analyzed_at: new Date().toISOString(),
          model: roboflowModelId,
          image_dimensions: roboflowResponse.image,
        }),
        roboflowModelId, // Model version
        originalUrl, // Original image URL
        inferenceUrl || null, // Inference image URL (if available)
        JSON.stringify({
          predictions: predictionsData,
          image_dimensions: roboflowResponse.image,
        }), // Inference data
      ]
    );

    logger.info('Photo record created with AI analysis', { photoId });

    // Return response with all data
    return successResponse({
      photoId,
      originalUrl,
      s3Key: originalKey,
      inferenceUrl: inferenceUrl || null,
      predictions: predictionsData,
      tags: tagLabels,
      imageSize: roboflowResponse.image,
      predictionCount: predictions.length,
    });
  } catch (error) {
    logger.error('Upload and inference error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

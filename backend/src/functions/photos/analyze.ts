import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { S3Client, GetObjectCommand } from '@aws-sdk/client-s3';
import { z } from 'zod';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, validationErrorResponse, unauthorizedResponse, notFoundResponse } from '../../utils/response';
import { validateInput } from '../../middleware/validator';
import { authenticateRequest } from '../../middleware/auth';
import { config } from '../../utils/config';
import axios from 'axios';

const s3Client = new S3Client({ region: config.aws.region });

const analyzeSchema = z.object({
  photoId: z.string().uuid('Invalid photo ID'),
});

type AnalyzeInput = z.infer<typeof analyzeSchema>;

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
}

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Photo AI analysis request received');

    // Authenticate request
    let user;
    try {
      user = authenticateRequest(event);
    } catch (error) {
      return unauthorizedResponse();
    }

    logger.setContext({ userId: user.userId });

    // Parse and validate input
    const body = JSON.parse(event.body || '{}');
    const validation = validateInput(analyzeSchema, body);

    if (!validation.success) {
      return validationErrorResponse(validation.errors);
    }

    const { photoId } = validation.data;

    // Get photo from database
    const photoResult = await db.query(
      'SELECT * FROM photos WHERE LOWER(id::text) = LOWER($1) AND deleted_at IS NULL',
      [photoId]
    );

    if (photoResult.rows.length === 0) {
      return notFoundResponse('Photo');
    }

    const photo = photoResult.rows[0];

    // Check if Roboflow API key is configured
    const roboflowApiKey = process.env.ROBOFLOW_API_KEY;
    const roboflowModelId = process.env.ROBOFLOW_MODEL_ID || 'ultra-roof-damage-detector-ipf3o/6';

    if (!roboflowApiKey) {
      logger.error('Roboflow API key not configured');
      return errorResponse('AI detection service not configured', 500, 'SERVICE_NOT_CONFIGURED');
    }

    // Download image from S3
    const s3Key = photo.url.split('.amazonaws.com/')[1];
    const getObjectCommand = new GetObjectCommand({
      Bucket: config.aws.s3Bucket,
      Key: s3Key,
    });

    logger.info('Downloading image from S3', { bucket: config.aws.s3Bucket, key: s3Key });

    const s3Response = await s3Client.send(getObjectCommand);
    const imageBuffer = await s3Response.Body?.transformToByteArray();

    if (!imageBuffer) {
      return errorResponse('Failed to download image', 500, 'DOWNLOAD_ERROR');
    }

    // Convert buffer to base64 for Roboflow API
    const base64Image = Buffer.from(imageBuffer).toString('base64');

    logger.info('Sending image to Roboflow for analysis', { modelId: roboflowModelId });

    // Call Roboflow API
    const roboflowUrl = `https://detect.roboflow.com/${roboflowModelId}?api_key=${roboflowApiKey}`;

    const roboflowResponse = await axios.post<RoboflowResponse>(
      roboflowUrl,
      base64Image,
      {
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        params: {
          confidence: 40, // Minimum confidence threshold (40%)
          overlap: 30, // Overlap threshold for NMS
        },
      }
    );

    const detections = roboflowResponse.data.predictions;
    logger.info('Roboflow analysis complete', { detectionCount: detections.length });

    // Extract unique tags with confidence scores
    const aiTags = detections.map((detection) => ({
      label: detection.class,
      confidence: detection.confidence,
      bbox: {
        x: detection.x,
        y: detection.y,
        width: detection.width,
        height: detection.height,
      },
    }));

    // Extract just labels for the ai_tags column
    const tagLabels = Array.from(new Set(detections.map(d => d.class)));

    // Update photo with AI tags
    await db.query(
      `UPDATE photos
       SET ai_tags = $1,
           metadata = jsonb_set(
             COALESCE(metadata, '{}'::jsonb),
             '{ai_analysis}',
             $2::jsonb
           ),
           updated_at = CURRENT_TIMESTAMP
       WHERE LOWER(id::text) = LOWER($3)`,
      [
        JSON.stringify(tagLabels),
        JSON.stringify({
          detections: aiTags,
          analyzed_at: new Date().toISOString(),
          model: roboflowModelId,
          image_dimensions: roboflowResponse.data.image,
        }),
        photoId,
      ]
    );

    logger.info('Photo AI tags updated', { photoId, tagCount: tagLabels.length });

    return successResponse({
      photoId,
      tags: tagLabels,
      detections: aiTags,
      imageSize: roboflowResponse.data.image,
    });
  } catch (error) {
    logger.error('Photo AI analysis error', error);

    if (axios.isAxiosError(error)) {
      logger.error('Roboflow API error', {
        status: error.response?.status,
        data: error.response?.data
      });
      return errorResponse('AI detection service error', 500, 'AI_SERVICE_ERROR');
    }

    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

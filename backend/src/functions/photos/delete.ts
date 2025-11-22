import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { S3Client, DeleteObjectCommand } from '@aws-sdk/client-s3';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, unauthorizedResponse, notFoundResponse, forbiddenResponse } from '../../utils/response';
import { authenticateRequest } from '../../middleware/auth';
import { config } from '../../utils/config';
import { Photo, Project } from '../../types';

const s3Client = new S3Client({ region: config.aws.region });

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Delete photo request received');

    // Authenticate request
    let user;
    try {
      user = authenticateRequest(event);
    } catch (error) {
      return unauthorizedResponse();
    }

    logger.setContext({ userId: user.userId });

    // Get photo ID from path
    const photoId = event.pathParameters?.id;

    if (!photoId) {
      return errorResponse('Photo ID is required', 400, 'MISSING_PHOTO_ID');
    }

    // Get photo with project info to check permissions
    const photoResult = await db.query<Photo & { project_id: string; contractor_id: string; client_id: string }>(
      `SELECT p.*,
        p.project_id,
        p.s3_key,
        p.s3_bucket,
        pr.contractor_id,
        pr.client_id
       FROM photos p
       LEFT JOIN projects pr ON p.project_id = pr.id
       WHERE LOWER(p.id::text) = LOWER($1) AND p.deleted_at IS NULL`,
      [photoId]
    );

    if (photoResult.rows.length === 0) {
      logger.warn('Photo not found', { photoId });
      return notFoundResponse('Photo');
    }

    const photo = photoResult.rows[0];

    // Check access permissions via project
    if (user.role !== 'admin') {
      const hasAccess = (
        (user.role === 'contractor' && photo.contractor_id === user.userId) ||
        (user.role === 'client' && photo.client_id === user.userId)
      );

      if (!hasAccess) {
        logger.warn('Unauthorized photo deletion attempt', { photoId, userId: user.userId });
        return forbiddenResponse('You do not have permission to delete this photo');
      }
    }

    // Delete from S3
    if (photo.s3_key) {
      try {
        const deleteCommand = new DeleteObjectCommand({
          Bucket: photo.s3_bucket || config.aws.s3Bucket,
          Key: photo.s3_key,
        });

        await s3Client.send(deleteCommand);
        logger.info('Photo deleted from S3', { photoId, s3Key: photo.s3_key });

        // Also delete inference image if it exists
        if ((photo as any).inference_image_url) {
          // Extract S3 key from inference image URL
          try {
            const inferenceUrl = (photo as any).inference_image_url as string;
            const urlParts = new URL(inferenceUrl);
            const inferenceKey = urlParts.pathname.substring(1); // Remove leading slash

            const deleteInferenceCommand = new DeleteObjectCommand({
              Bucket: photo.s3_bucket || config.aws.s3Bucket,
              Key: inferenceKey,
            });

            await s3Client.send(deleteInferenceCommand);
            logger.info('Inference image deleted from S3', { photoId, inferenceKey });
          } catch (inferenceError) {
            logger.warn('Failed to delete inference image', { photoId, error: inferenceError });
            // Continue even if inference image deletion fails
          }
        }
      } catch (s3Error) {
        logger.error('Failed to delete photo from S3', { photoId, error: s3Error });
        // Continue to mark as deleted in database even if S3 deletion fails
      }
    }

    // Soft delete from database (set deleted_at timestamp)
    await db.query(
      `UPDATE photos
       SET deleted_at = CURRENT_TIMESTAMP, updated_at = CURRENT_TIMESTAMP
       WHERE LOWER(id::text) = LOWER($1)`,
      [photoId]
    );

    logger.info('Photo deleted successfully', { photoId });

    return successResponse({
      message: 'Photo deleted successfully',
      photoId,
    });
  } catch (error) {
    logger.error('Delete photo error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

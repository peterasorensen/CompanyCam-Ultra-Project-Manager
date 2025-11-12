import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, unauthorizedResponse, notFoundResponse, forbiddenResponse } from '../../utils/response';
import { authenticateRequest } from '../../middleware/auth';
import { Photo, Project } from '../../types';

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Get photo request received');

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

    // Get photo with related data
    const result = await db.query<Photo>(
      `SELECT p.*,
        u.first_name as user_first_name,
        u.last_name as user_last_name,
        u.email as user_email,
        pr.id as project_id_full,
        pr.name as project_name,
        pr.client_id,
        pr.contractor_id
       FROM photos p
       LEFT JOIN users u ON p.user_id = u.id
       LEFT JOIN projects pr ON p.project_id = pr.id
       WHERE p.id = $1`,
      [photoId]
    );

    if (result.rows.length === 0) {
      logger.warn('Photo not found', { photoId });
      return notFoundResponse('Photo');
    }

    const photo = result.rows[0];

    // Check access permissions via project
    if (user.role !== 'admin') {
      const projectAccess = (
        user.role === 'contractor' && (photo as any).contractor_id === user.userId ||
        user.role === 'client' && (photo as any).client_id === user.userId
      );

      if (!projectAccess) {
        logger.warn('Unauthorized photo access attempt', { photoId, userId: user.userId });
        return forbiddenResponse('You do not have access to this photo');
      }
    }

    logger.info('Photo retrieved successfully', { photoId });

    return successResponse({
      id: photo.id,
      projectId: photo.project_id,
      projectName: (photo as any).project_name,
      user: {
        id: photo.user_id,
        firstName: (photo as any).user_first_name,
        lastName: (photo as any).user_last_name,
        email: (photo as any).user_email,
      },
      url: photo.url,
      thumbnailUrl: photo.thumbnail_url,
      caption: photo.caption,
      aiTags: photo.ai_tags,
      aiDescription: photo.ai_description,
      metadata: photo.metadata,
      capturedAt: photo.captured_at,
      createdAt: photo.created_at,
      updatedAt: photo.updated_at,
    });
  } catch (error) {
    logger.error('Get photo error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

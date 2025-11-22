import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, unauthorizedResponse, notFoundResponse, forbiddenResponse } from '../../utils/response';
import { authenticateRequest } from '../../middleware/auth';
import { config } from '../../utils/config';
import { Photo, Project } from '../../types';

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('List photos request received');

    // Authenticate request
    let user;
    try {
      user = authenticateRequest(event);
    } catch (error) {
      return unauthorizedResponse();
    }

    logger.setContext({ userId: user.userId });

    // Get project ID from query params
    const queryParams = event.queryStringParameters || {};
    const projectId = queryParams.projectId;

    if (!projectId) {
      return errorResponse('Project ID is required', 400, 'MISSING_PROJECT_ID');
    }

    // Verify project exists and user has access
    const projectResult = await db.query<Project>(
      'SELECT * FROM projects WHERE LOWER(id::text) = LOWER($1) AND deleted_at IS NULL',
      [projectId]
    );

    if (projectResult.rows.length === 0) {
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

    // Parse pagination parameters
    const page = parseInt(queryParams.page || '1');
    const limit = Math.min(
      parseInt(queryParams.limit || String(config.pagination.defaultLimit)),
      config.pagination.maxLimit
    );
    const offset = (page - 1) * limit;

    // Optional tag filter
    const tag = queryParams.tag;

    // Build query - match current schema
    let whereClause = 'WHERE LOWER(project_id::text) = LOWER($1) AND deleted_at IS NULL';
    const params: any[] = [projectId];

    if (tag) {
      whereClause += ` AND tags @> $2`;
      params.push(JSON.stringify([tag]));
    }

    // Get total count
    const countResult = await db.query<{ count: string }>(
      `SELECT COUNT(*) as count FROM photos ${whereClause}`,
      params
    );
    const total = parseInt(countResult.rows[0].count);

    // Get paginated results
    const result = await db.query<Photo>(
      `SELECT p.*,
        u.first_name as user_first_name,
        u.last_name as user_last_name
       FROM photos p
       LEFT JOIN users u ON p.uploaded_by = u.id
       ${whereClause}
       ORDER BY p.created_at DESC
       LIMIT $${params.length + 1} OFFSET $${params.length + 2}`,
      [...params, limit, offset]
    );

    logger.info('Photos listed successfully', { count: result.rows.length, projectId });

    return successResponse(
      result.rows.map((photo) => ({
        id: photo.id,
        projectId: photo.project_id,
        checklistId: (photo as any).checklist_id,
        uploadedBy: (photo as any).uploaded_by,
        userName: `${(photo as any).user_first_name || ''} ${(photo as any).user_last_name || ''}`.trim(),
        url: photo.url,
        s3Key: (photo as any).s3_key,
        s3Bucket: (photo as any).s3_bucket,
        thumbnailUrl: (photo as any).thumbnail_url,
        caption: (photo as any).caption,
        tags: (photo as any).tags || [],
        metadata: photo.metadata || {},
        aiAnalysis: (photo as any).ai_analysis || {},
        inferenceData: (photo as any).inference_data || {},
        inferenceImageUrl: (photo as any).inference_image_url,
        originalImageUrl: (photo as any).original_image_url,
        modelVersion: (photo as any).model_version,
        createdAt: (photo as any).created_at,
        updatedAt: (photo as any).updated_at,
      })),
      200,
      {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      }
    );
  } catch (error) {
    logger.error('List photos error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

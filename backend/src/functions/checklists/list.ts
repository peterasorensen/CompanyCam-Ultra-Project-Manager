import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, unauthorizedResponse } from '../../utils/response';
import { authenticateRequest } from '../../middleware/auth';
import { Checklist } from '../../types';

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('List checklists request received');

    // Authenticate request
    let user;
    try {
      user = authenticateRequest(event);
    } catch (error) {
      return unauthorizedResponse();
    }

    logger.setContext({ userId: user.userId });

    // Get project ID from path
    const projectId = event.pathParameters?.projectId;

    if (!projectId) {
      return errorResponse('Project ID is required', 400, 'MISSING_PROJECT_ID');
    }

    // Get checklists for project
    const result = await db.query<Checklist>(
      `SELECT c.*
       FROM checklists c
       LEFT JOIN projects p ON c.project_id = p.id
       WHERE LOWER(c.project_id::text) = LOWER($1)
         AND c.is_archived = FALSE
         AND p.deleted_at IS NULL
       ORDER BY c.is_default DESC, c.updated_at DESC`,
      [projectId]
    );

    const checklists = result.rows;

    logger.info('Checklists retrieved successfully', {
      projectId,
      count: checklists.length
    });

    return successResponse({ checklists });
  } catch (error) {
    logger.error('List checklists error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

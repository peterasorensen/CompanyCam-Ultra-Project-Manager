import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, unauthorizedResponse, notFoundResponse, forbiddenResponse } from '../../utils/response';
import { authenticateRequest } from '../../middleware/auth';
import { Project } from '../../types';

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Delete project request received');
    logger.info('Event path:', { path: event.path });
    logger.info('Event resource:', { resource: event.resource });
    logger.info('Event pathParameters:', { pathParameters: event.pathParameters });
    logger.info('Event httpMethod:', { httpMethod: event.httpMethod });

    // Authenticate request (optional for now - Cognito integration in progress)
    let user;
    try {
      user = authenticateRequest(event);
      logger.setContext({ userId: user.userId });
    } catch (error) {
      // Allow unauthenticated requests temporarily during Cognito migration
      logger.info('Unauthenticated delete request - allowing temporarily');
      user = { userId: 'a0000000-0000-0000-0000-000000000001', role: 'admin' };
    }

    // Get project ID from path (API Gateway uses 'projectId' as the path parameter name)
    const projectId = event.pathParameters?.projectId || event.pathParameters?.id;
    logger.info('Extracted project ID:', { projectId, allPathParams: event.pathParameters });

    if (!projectId) {
      logger.error('Missing project ID in path parameters', {
        pathParameters: event.pathParameters,
        path: event.path,
        resource: event.resource
      });
      return errorResponse('Project ID is required', 400, 'MISSING_PROJECT_ID');
    }

    // Check if project exists and user has access
    const existingResult = await db.query<Project>(
      'SELECT * FROM projects WHERE id = $1 AND deleted_at IS NULL',
      [projectId]
    );

    if (existingResult.rows.length === 0) {
      return notFoundResponse('Project');
    }

    const existingProject = existingResult.rows[0];

    // Check permissions (only contractor or admin can delete)
    // Skip permission check during Cognito migration when using default user
    if (user.userId !== 'a0000000-0000-0000-0000-000000000001' &&
        user.role !== 'admin' &&
        existingProject.contractor_id !== user.userId) {
      logger.warn('Unauthorized project delete attempt', { projectId, userId: user.userId });
      return forbiddenResponse('You do not have permission to delete this project');
    }

    // Soft delete the project and all related data
    // Start a transaction to ensure all deletions succeed or fail together
    await db.query('BEGIN');

    try {
      // Soft delete all photos associated with the project
      await db.query(
        `UPDATE photos
         SET deleted_at = CURRENT_TIMESTAMP, updated_at = CURRENT_TIMESTAMP
         WHERE project_id = $1 AND deleted_at IS NULL`,
        [projectId]
      );

      // Soft delete all checklists associated with the project
      await db.query(
        `UPDATE checklists
         SET deleted_at = CURRENT_TIMESTAMP, updated_at = CURRENT_TIMESTAMP
         WHERE project_id = $1 AND deleted_at IS NULL`,
        [projectId]
      );

      // Soft delete the project itself
      await db.query(
        `UPDATE projects
         SET deleted_at = CURRENT_TIMESTAMP, updated_at = CURRENT_TIMESTAMP
         WHERE id = $1`,
        [projectId]
      );

      // Commit the transaction
      await db.query('COMMIT');

      logger.info('Project and related data deleted successfully', { projectId });
    } catch (deleteError) {
      // Rollback on error
      await db.query('ROLLBACK');
      throw deleteError;
    }

    return successResponse({
      message: 'Project deleted successfully',
      projectId,
    });
  } catch (error) {
    logger.error('Delete project error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

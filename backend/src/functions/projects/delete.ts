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

    // Authenticate request
    let user;
    try {
      user = authenticateRequest(event);
    } catch (error) {
      return unauthorizedResponse();
    }

    logger.setContext({ userId: user.userId });

    // Get project ID from path
    const projectId = event.pathParameters?.id;

    if (!projectId) {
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
    if (user.role !== 'admin' && existingProject.contractor_id !== user.userId) {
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

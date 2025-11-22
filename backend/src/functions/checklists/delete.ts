import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, unauthorizedResponse, notFoundResponse, forbiddenResponse } from '../../utils/response';
import { authenticateRequest } from '../../middleware/auth';
import { Checklist } from '../../types';

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Delete checklist request received');

    // Authenticate request
    let user;
    try {
      user = authenticateRequest(event);
    } catch (error) {
      return unauthorizedResponse();
    }

    logger.setContext({ userId: user.userId });

    // Get checklist ID from path
    const checklistId = event.pathParameters?.id;

    if (!checklistId) {
      return errorResponse('Checklist ID is required', 400, 'MISSING_CHECKLIST_ID');
    }

    // Get checklist and verify it's not default
    const checklistResult = await db.query<Checklist>(
      `SELECT c.*, p.contractor_id
       FROM checklists c
       LEFT JOIN projects p ON c.project_id = p.id
       WHERE LOWER(c.id::text) = LOWER($1)`,
      [checklistId]
    );

    if (checklistResult.rows.length === 0) {
      return notFoundResponse('Checklist');
    }

    const checklist = checklistResult.rows[0];

    // Check if it's a default checklist
    if (checklist.is_default) {
      return forbiddenResponse('Cannot delete the default project checklist');
    }

    // Check permissions
    if (user.role !== 'admin' && (checklist as any).contractor_id !== user.userId) {
      return forbiddenResponse('You do not have permission to delete this checklist');
    }

    // Delete checklist (CASCADE will delete items)
    await db.query(
      'DELETE FROM checklists WHERE LOWER(id::text) = LOWER($1)',
      [checklistId]
    );

    logger.info('Checklist deleted successfully', { checklistId });

    return successResponse({
      message: 'Checklist deleted successfully',
      id: checklistId
    });
  } catch (error) {
    logger.error('Delete checklist error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, unauthorizedResponse, notFoundResponse } from '../../utils/response';
import { authenticateRequest } from '../../middleware/auth';
import { Checklist, ChecklistItem } from '../../types';

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Get checklist request received');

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

    // Get checklist
    const checklistResult = await db.query<Checklist>(
      `SELECT * FROM checklists WHERE LOWER(id::text) = LOWER($1)`,
      [checklistId]
    );

    if (checklistResult.rows.length === 0) {
      return notFoundResponse('Checklist');
    }

    const checklist = checklistResult.rows[0];

    // Get checklist items
    const itemsResult = await db.query<ChecklistItem>(
      `SELECT * FROM checklist_items
       WHERE LOWER(checklist_id::text) = LOWER($1)
       ORDER BY order_index ASC`,
      [checklistId]
    );

    logger.info('Checklist retrieved successfully', {
      checklistId,
      itemCount: itemsResult.rows.length
    });

    return successResponse({
      checklist: {
        ...checklist,
        items: itemsResult.rows,
      },
    });
  } catch (error) {
    logger.error('Get checklist error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

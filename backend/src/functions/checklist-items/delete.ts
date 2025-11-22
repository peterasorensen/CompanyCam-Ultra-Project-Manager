import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, unauthorizedResponse, notFoundResponse } from '../../utils/response';
import { authenticateRequest } from '../../middleware/auth';
import { ChecklistItem } from '../../types';

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Delete checklist item request received');

    // Authenticate request
    let user;
    try {
      user = authenticateRequest(event);
    } catch (error) {
      return unauthorizedResponse();
    }

    logger.setContext({ userId: user.userId });

    // Get item ID from path
    const itemId = event.pathParameters?.id;

    if (!itemId) {
      return errorResponse('Item ID is required', 400, 'MISSING_ITEM_ID');
    }

    // Get existing item
    const itemResult = await db.query<ChecklistItem>(
      'SELECT * FROM checklist_items WHERE LOWER(id::text) = LOWER($1)',
      [itemId]
    );

    if (itemResult.rows.length === 0) {
      return notFoundResponse('Checklist item');
    }

    const item = itemResult.rows[0];

    // Start transaction
    await db.query('BEGIN');

    try {
      // Delete the item
      await db.query('DELETE FROM checklist_items WHERE LOWER(id::text) = LOWER($1)', [itemId]);

      // Reorder remaining items in the checklist
      await db.query(
        `UPDATE checklist_items
         SET order_index = subquery.new_order, updated_at = CURRENT_TIMESTAMP
         FROM (
           SELECT id, ROW_NUMBER() OVER (ORDER BY order_index) - 1 as new_order
           FROM checklist_items
           WHERE LOWER(checklist_id::text) = LOWER($1)
         ) as subquery
         WHERE checklist_items.id = subquery.id`,
        [item.checklist_id]
      );

      await db.query('COMMIT');

      logger.info('Checklist item deleted successfully', { itemId });

      return successResponse({
        message: 'Checklist item deleted successfully',
        id: itemId
      });
    } catch (error) {
      await db.query('ROLLBACK');
      throw error;
    }
  } catch (error) {
    logger.error('Delete checklist item error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

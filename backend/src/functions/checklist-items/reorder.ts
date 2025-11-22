import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { z } from 'zod';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, validationErrorResponse, unauthorizedResponse } from '../../utils/response';
import { validateInput } from '../../middleware/validator';
import { authenticateRequest } from '../../middleware/auth';
import { ChecklistItem } from '../../types';

const reorderItemsSchema = z.object({
  checklistId: z.string().uuid('Invalid checklist ID'),
  itemOrders: z.array(z.object({
    id: z.string().uuid(),
    orderIndex: z.number().int().min(0),
  })),
});

type ReorderItemsInput = z.infer<typeof reorderItemsSchema>;

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Reorder checklist items request received');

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
    const validation = validateInput(reorderItemsSchema, body);

    if (!validation.success) {
      return validationErrorResponse(validation.errors);
    }

    const { checklistId, itemOrders } = validation.data;

    // Start transaction
    await db.query('BEGIN');

    try {
      // Update order for each item
      for (const { id, orderIndex } of itemOrders) {
        await db.query(
          `UPDATE checklist_items
           SET order_index = $1, updated_at = CURRENT_TIMESTAMP
           WHERE LOWER(id::text) = LOWER($2) AND LOWER(checklist_id::text) = LOWER($3)`,
          [orderIndex, id, checklistId]
        );
      }

      // Also update the checklist's updated_at
      await db.query(
        'UPDATE checklists SET updated_at = CURRENT_TIMESTAMP WHERE LOWER(id::text) = LOWER($1)',
        [checklistId]
      );

      await db.query('COMMIT');

      // Fetch updated items
      const result = await db.query<ChecklistItem>(
        `SELECT * FROM checklist_items
         WHERE LOWER(checklist_id::text) = LOWER($1)
         ORDER BY order_index ASC`,
        [checklistId]
      );

      logger.info('Checklist items reordered successfully', {
        checklistId,
        itemCount: itemOrders.length
      });

      return successResponse({ items: result.rows });
    } catch (error) {
      await db.query('ROLLBACK');
      throw error;
    }
  } catch (error) {
    logger.error('Reorder checklist items error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { z } from 'zod';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, validationErrorResponse, unauthorizedResponse, notFoundResponse } from '../../utils/response';
import { validateInput } from '../../middleware/validator';
import { authenticateRequest } from '../../middleware/auth';
import { ChecklistItem } from '../../types';

const completeItemSchema = z.object({
  completed: z.boolean(),
  completionMethod: z.enum(['Manual', 'Voice', 'Photo Detection', 'Video Detection', 'Auto Completed']).optional(),
  aiConfidence: z.number().min(0).max(1).optional(),
  aiMethod: z.string().optional(),
  actualDuration: z.number().optional(),
});

type CompleteItemInput = z.infer<typeof completeItemSchema>;

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Complete checklist item request received');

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

    // Parse and validate input
    const body = JSON.parse(event.body || '{}');
    const validation = validateInput(completeItemSchema, body);

    if (!validation.success) {
      return validationErrorResponse(validation.errors);
    }

    const { completed, completionMethod, aiConfidence, aiMethod, actualDuration } = validation.data;

    // Get existing item
    const itemResult = await db.query<ChecklistItem>(
      'SELECT * FROM checklist_items WHERE LOWER(id::text) = LOWER($1)',
      [itemId]
    );

    if (itemResult.rows.length === 0) {
      return notFoundResponse('Checklist item');
    }

    const item = itemResult.rows[0];

    // Check if item is blocked
    if (completed && item.is_blocked) {
      return errorResponse('Cannot complete a blocked item', 400, 'ITEM_BLOCKED');
    }

    // Update item completion status
    const result = await db.query<ChecklistItem>(
      `UPDATE checklist_items
       SET
         is_completed = $1,
         completed_at = CASE WHEN $1 THEN CURRENT_TIMESTAMP ELSE NULL END,
         completed_by = CASE WHEN $1 THEN $2 ELSE NULL END,
         completion_method = CASE WHEN $1 THEN $3 ELSE NULL END,
         ai_detection_confidence = CASE WHEN $1 THEN $4 ELSE NULL END,
         ai_detection_method = CASE WHEN $1 THEN $5 ELSE NULL END,
         actual_duration = CASE WHEN $6 IS NOT NULL THEN $6 ELSE actual_duration END,
         updated_at = CURRENT_TIMESTAMP
       WHERE LOWER(id::text) = LOWER($7)
       RETURNING *`,
      [completed, user.userId, completionMethod, aiConfidence, aiMethod, actualDuration, itemId]
    );

    const updated = result.rows[0];

    // If completing, check dependent items and unblock them if all dependencies are met
    if (completed) {
      await db.query(
        `UPDATE checklist_items
         SET is_blocked = FALSE, block_reason = NULL, updated_at = CURRENT_TIMESTAMP
         WHERE LOWER(checklist_id::text) = LOWER($1)
           AND is_blocked = TRUE
           AND $2 = ANY(dependency_ids)
           AND NOT EXISTS (
             SELECT 1 FROM unnest(dependency_ids) as dep_id
             WHERE dep_id != $2
               AND NOT EXISTS (
                 SELECT 1 FROM checklist_items
                 WHERE id = dep_id::uuid AND is_completed = TRUE
               )
           )`,
        [item.checklist_id, itemId]
      );
    }

    // If uncompleting, block dependent items
    if (!completed) {
      await db.query(
        `UPDATE checklist_items
         SET
           is_blocked = TRUE,
           block_reason = 'Depends on uncompleted item: ' || $2,
           updated_at = CURRENT_TIMESTAMP
         WHERE LOWER(checklist_id::text) = LOWER($1)
           AND $3 = ANY(dependency_ids)`,
        [item.checklist_id, item.title, itemId]
      );
    }

    logger.info('Checklist item completion status updated', { itemId, completed });

    return successResponse({ item: updated });
  } catch (error) {
    logger.error('Complete checklist item error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

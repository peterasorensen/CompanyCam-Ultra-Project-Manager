import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { z } from 'zod';
import { v4 as uuidv4 } from 'uuid';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, validationErrorResponse, unauthorizedResponse, notFoundResponse } from '../../utils/response';
import { validateInput } from '../../middleware/validator';
import { authenticateRequest } from '../../middleware/auth';
import { ChecklistItem, Checklist } from '../../types';

const createItemSchema = z.object({
  title: z.string().min(1, 'Item title is required'),
  description: z.string().optional(),
  isRequired: z.boolean().default(false),
  priority: z.enum(['low', 'medium', 'high', 'critical']).default('medium'),
  estimatedDuration: z.number().optional(),
  dependencyIds: z.array(z.string().uuid()).default([]),
});

type CreateItemInput = z.infer<typeof createItemSchema>;

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Create checklist item request received');

    // Authenticate request
    let user;
    try {
      user = authenticateRequest(event);
    } catch (error) {
      return unauthorizedResponse();
    }

    logger.setContext({ userId: user.userId });

    // Get checklist ID from path
    const checklistId = event.pathParameters?.checklistId;

    if (!checklistId) {
      return errorResponse('Checklist ID is required', 400, 'MISSING_CHECKLIST_ID');
    }

    // Parse and validate input
    const body = JSON.parse(event.body || '{}');
    const validation = validateInput(createItemSchema, body);

    if (!validation.success) {
      return validationErrorResponse(validation.errors);
    }

    const { title, description, isRequired, priority, estimatedDuration, dependencyIds } = validation.data;

    // Verify checklist exists
    const checklistResult = await db.query<Checklist>(
      'SELECT * FROM checklists WHERE LOWER(id::text) = LOWER($1)',
      [checklistId]
    );

    if (checklistResult.rows.length === 0) {
      return notFoundResponse('Checklist');
    }

    // Get current max order for this checklist
    const orderResult = await db.query(
      'SELECT COALESCE(MAX(order_index), -1) + 1 as next_order FROM checklist_items WHERE LOWER(checklist_id::text) = LOWER($1)',
      [checklistId]
    );
    const orderIndex = orderResult.rows[0].next_order;

    // Create item
    const itemId = uuidv4();
    const result = await db.query<ChecklistItem>(
      `INSERT INTO checklist_items (
        id, checklist_id, title, item_description, order_index, is_required,
        priority, estimated_duration, dependency_ids, is_completed, is_blocked,
        photo_ids, video_ids, voice_note_urls, created_at, updated_at
      ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, FALSE, FALSE, '{}', '{}', '{}', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
      RETURNING *`,
      [
        itemId,
        checklistId,
        title,
        description,
        orderIndex,
        isRequired,
        priority,
        estimatedDuration,
        dependencyIds,
      ]
    );

    const item = result.rows[0];

    logger.info('Checklist item created successfully', { itemId, checklistId });

    return successResponse({ item }, 201);
  } catch (error) {
    logger.error('Create checklist item error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

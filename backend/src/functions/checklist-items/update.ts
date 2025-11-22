import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { z } from 'zod';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, validationErrorResponse, unauthorizedResponse, notFoundResponse } from '../../utils/response';
import { validateInput } from '../../middleware/validator';
import { authenticateRequest } from '../../middleware/auth';
import { ChecklistItem } from '../../types';

const updateItemSchema = z.object({
  title: z.string().min(1).optional(),
  description: z.string().optional(),
  isRequired: z.boolean().optional(),
  priority: z.enum(['low', 'medium', 'high', 'critical']).optional(),
  isBlocked: z.boolean().optional(),
  blockReason: z.string().optional(),
  estimatedDuration: z.number().optional(),
  actualDuration: z.number().optional(),
  dependencyIds: z.array(z.string().uuid()).optional(),
  photoIds: z.array(z.string()).optional(),
  videoIds: z.array(z.string()).optional(),
  voiceNoteUrls: z.array(z.string()).optional(),
});

type UpdateItemInput = z.infer<typeof updateItemSchema>;

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Update checklist item request received');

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
    const validation = validateInput(updateItemSchema, body);

    if (!validation.success) {
      return validationErrorResponse(validation.errors);
    }

    const {
      title,
      description,
      isRequired,
      priority,
      isBlocked,
      blockReason,
      estimatedDuration,
      actualDuration,
      dependencyIds,
      photoIds,
      videoIds,
      voiceNoteUrls,
    } = validation.data;

    // Get existing item
    const itemResult = await db.query<ChecklistItem>(
      'SELECT * FROM checklist_items WHERE LOWER(id::text) = LOWER($1)',
      [itemId]
    );

    if (itemResult.rows.length === 0) {
      return notFoundResponse('Checklist item');
    }

    // Build update query
    const updates: string[] = [];
    const params: any[] = [];
    let paramCount = 0;

    if (title !== undefined) {
      updates.push(`title = $${++paramCount}`);
      params.push(title);
    }

    if (description !== undefined) {
      updates.push(`item_description = $${++paramCount}`);
      params.push(description);
    }

    if (isRequired !== undefined) {
      updates.push(`is_required = $${++paramCount}`);
      params.push(isRequired);
    }

    if (priority !== undefined) {
      updates.push(`priority = $${++paramCount}`);
      params.push(priority);
    }

    if (isBlocked !== undefined) {
      updates.push(`is_blocked = $${++paramCount}`);
      params.push(isBlocked);
    }

    if (blockReason !== undefined) {
      updates.push(`block_reason = $${++paramCount}`);
      params.push(blockReason);
    }

    if (estimatedDuration !== undefined) {
      updates.push(`estimated_duration = $${++paramCount}`);
      params.push(estimatedDuration);
    }

    if (actualDuration !== undefined) {
      updates.push(`actual_duration = $${++paramCount}`);
      params.push(actualDuration);
    }

    if (dependencyIds !== undefined) {
      updates.push(`dependency_ids = $${++paramCount}`);
      params.push(dependencyIds);
    }

    if (photoIds !== undefined) {
      updates.push(`photo_ids = $${++paramCount}`);
      params.push(photoIds);
    }

    if (videoIds !== undefined) {
      updates.push(`video_ids = $${++paramCount}`);
      params.push(videoIds);
    }

    if (voiceNoteUrls !== undefined) {
      updates.push(`voice_note_urls = $${++paramCount}`);
      params.push(voiceNoteUrls);
    }

    if (updates.length === 0) {
      return errorResponse('No valid fields to update', 400, 'NO_UPDATES');
    }

    updates.push(`updated_at = CURRENT_TIMESTAMP`);
    params.push(itemId);

    // Update item
    const result = await db.query<ChecklistItem>(
      `UPDATE checklist_items
       SET ${updates.join(', ')}
       WHERE id = $${++paramCount}
       RETURNING *`,
      params
    );

    const updated = result.rows[0];

    logger.info('Checklist item updated successfully', { itemId });

    return successResponse({ item: updated });
  } catch (error) {
    logger.error('Update checklist item error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { z } from 'zod';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, validationErrorResponse, unauthorizedResponse, notFoundResponse, forbiddenResponse } from '../../utils/response';
import { validateInput } from '../../middleware/validator';
import { authenticateRequest } from '../../middleware/auth';
import { Checklist, ChecklistItem, Project } from '../../types';

const updateItemSchema = z.object({
  itemId: z.string().uuid('Invalid item ID'),
  completed: z.boolean().optional(),
  photoIds: z.array(z.string().uuid()).optional(),
  voiceNoteUrl: z.string().url().optional(),
});

const updateChecklistSchema = z.object({
  name: z.string().min(1).optional(),
  items: z.array(updateItemSchema).optional(),
});

type UpdateChecklistInput = z.infer<typeof updateChecklistSchema>;

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Update checklist request received');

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

    // Parse and validate input
    const body = JSON.parse(event.body || '{}');
    const validation = validateInput(updateChecklistSchema, body);

    if (!validation.success) {
      return validationErrorResponse(validation.errors);
    }

    const { name, items: itemUpdates } = validation.data;

    // Get existing checklist
    const checklistResult = await db.query<Checklist>(
      `SELECT c.*, p.contractor_id, p.client_id
       FROM checklists c
       LEFT JOIN projects p ON c.project_id = p.id
       WHERE LOWER(c.id::text) = LOWER($1)`,
      [checklistId]
    );

    if (checklistResult.rows.length === 0) {
      return notFoundResponse('Checklist');
    }

    const checklist = checklistResult.rows[0];

    // Check access permissions
    if (user.role !== 'admin') {
      const hasAccess = (
        user.role === 'contractor' && (checklist as any).contractor_id === user.userId ||
        user.role === 'client' && (checklist as any).client_id === user.userId
      );

      if (!hasAccess) {
        return forbiddenResponse('You do not have access to this checklist');
      }
    }

    // Update checklist items if provided
    let updatedItems = checklist.items;

    if (itemUpdates && itemUpdates.length > 0) {
      const itemsArray = Array.isArray(checklist.items)
        ? checklist.items
        : JSON.parse(JSON.stringify(checklist.items));

      for (const update of itemUpdates) {
        const itemIndex = itemsArray.findIndex(
          (item: ChecklistItem) => item.id === update.itemId
        );

        if (itemIndex !== -1) {
          const item = itemsArray[itemIndex];

          if (update.completed !== undefined) {
            item.completed = update.completed;
            if (update.completed) {
              item.completed_at = new Date().toISOString();
              item.completed_by = user.userId;
            } else {
              item.completed_at = undefined;
              item.completed_by = undefined;
            }
          }

          if (update.photoIds) {
            item.photo_ids = update.photoIds;
          }

          if (update.voiceNoteUrl) {
            item.voice_note_url = update.voiceNoteUrl;
          }

          itemsArray[itemIndex] = item;
        }
      }

      updatedItems = itemsArray;
    }

    // Build update query
    const updates: string[] = [];
    const params: any[] = [];
    let paramCount = 0;

    if (name) {
      updates.push(`name = $${++paramCount}`);
      params.push(name);
    }

    if (itemUpdates && itemUpdates.length > 0) {
      updates.push(`items = $${++paramCount}`);
      params.push(JSON.stringify(updatedItems));
    }

    if (updates.length === 0) {
      return errorResponse('No valid fields to update', 400, 'NO_UPDATES');
    }

    updates.push(`updated_at = CURRENT_TIMESTAMP`);
    params.push(checklistId);

    // Update checklist
    const result = await db.query<Checklist>(
      `UPDATE checklists
       SET ${updates.join(', ')}
       WHERE id = $${++paramCount}
       RETURNING *`,
      params
    );

    const updated = result.rows[0];

    logger.info('Checklist updated successfully', { checklistId });

    return successResponse({
      id: updated.id,
      projectId: updated.project_id,
      name: updated.name,
      templateId: updated.template_id,
      items: updated.items,
      createdBy: updated.created_by,
      createdAt: updated.created_at,
      updatedAt: updated.updated_at,
    });
  } catch (error) {
    logger.error('Update checklist error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

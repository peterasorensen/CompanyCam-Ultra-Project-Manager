import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { z } from 'zod';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, validationErrorResponse, unauthorizedResponse, notFoundResponse, forbiddenResponse } from '../../utils/response';
import { validateInput } from '../../middleware/validator';
import { authenticateRequest } from '../../middleware/auth';
import { Checklist, ChecklistItem } from '../../types';

const updateChecklistSchema = z.object({
  title: z.string().min(1).optional(),
  description: z.string().optional(),
  industry: z.string().optional(),
  isArchived: z.boolean().optional(),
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

    const { title, description, industry, isArchived } = validation.data;

    // Get existing checklist
    const checklistResult = await db.query<Checklist>(
      `SELECT c.*, p.contractor_id, p.client_id
       FROM checklists c
       LEFT JOIN projects p ON c.project_id = p.id
       WHERE c.id = $1`,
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

    // Build update query
    const updates: string[] = [];
    const params: any[] = [];
    let paramCount = 0;

    if (title !== undefined) {
      updates.push(`name = $${++paramCount}`);
      params.push(title);
    }

    if (description !== undefined) {
      updates.push(`description = $${++paramCount}`);
      params.push(description);
    }

    if (industry !== undefined) {
      updates.push(`industry = $${++paramCount}`);
      params.push(industry);
    }

    if (isArchived !== undefined) {
      updates.push(`is_archived = $${++paramCount}`);
      params.push(isArchived);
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

    // Get updated items
    const itemsResult = await db.query<ChecklistItem>(
      `SELECT * FROM checklist_items
       WHERE checklist_id = $1
       ORDER BY order_index ASC`,
      [checklistId]
    );

    logger.info('Checklist updated successfully', { checklistId });

    return successResponse({
      checklist: {
        ...updated,
        items: itemsResult.rows,
      },
    });
  } catch (error) {
    logger.error('Update checklist error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

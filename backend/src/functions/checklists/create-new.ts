import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { z } from 'zod';
import { v4 as uuidv4 } from 'uuid';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, validationErrorResponse, unauthorizedResponse, notFoundResponse, forbiddenResponse } from '../../utils/response';
import { validateInput } from '../../middleware/validator';
import { authenticateRequest } from '../../middleware/auth';
import { Checklist, ChecklistItem, Project } from '../../types';

const checklistItemInputSchema = z.object({
  title: z.string().min(1, 'Item title is required'),
  description: z.string().optional(),
  isRequired: z.boolean().default(false),
  priority: z.enum(['low', 'medium', 'high', 'critical']).default('medium'),
  estimatedDuration: z.number().optional(),
  dependencyIds: z.array(z.string().uuid()).default([]),
});

const createChecklistSchema = z.object({
  projectId: z.string().uuid('Invalid project ID'),
  title: z.string().min(1, 'Checklist title is required'),
  description: z.string().optional(),
  industry: z.string().optional(),
  templateId: z.string().uuid().optional(),
  isDefault: z.boolean().default(false),
  items: z.array(checklistItemInputSchema).default([]),
});

type CreateChecklistInput = z.infer<typeof createChecklistSchema>;

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Create checklist request received');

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
    const validation = validateInput(createChecklistSchema, body);

    if (!validation.success) {
      return validationErrorResponse(validation.errors);
    }

    const { projectId, title, description, industry, templateId, isDefault, items } = validation.data;

    // Verify project exists and user has access
    const projectResult = await db.query<Project>(
      'SELECT * FROM projects WHERE id = $1 AND deleted_at IS NULL',
      [projectId]
    );

    if (projectResult.rows.length === 0) {
      return notFoundResponse('Project');
    }

    const project = projectResult.rows[0];

    // Check access permissions
    if (user.role !== 'admin' && project.contractor_id !== user.userId) {
      return forbiddenResponse('Only the contractor can create checklists');
    }

    // Start transaction
    await db.query('BEGIN');

    try {
      // Create checklist
      const checklistId = uuidv4();
      const checklistResult = await db.query<Checklist>(
        `INSERT INTO checklists (
          id, project_id, name, description, industry, template_id,
          is_archived, is_default, created_by, created_at, updated_at
        ) VALUES ($1, $2, $3, $4, $5, $6, FALSE, $7, $8, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
        RETURNING *`,
        [checklistId, projectId, title, description, industry, templateId, isDefault, user.userId]
      );

      const checklist = checklistResult.rows[0];

      // Create checklist items
      const createdItems: ChecklistItem[] = [];
      for (let i = 0; i < items.length; i++) {
        const item = items[i];
        const itemId = uuidv4();

        const itemResult = await db.query<ChecklistItem>(
          `INSERT INTO checklist_items (
            id, checklist_id, title, item_description, order_index, is_required,
            priority, estimated_duration, dependency_ids, is_completed, is_blocked,
            photo_ids, video_ids, voice_note_urls, created_at, updated_at
          ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, FALSE, FALSE, '{}', '{}', '{}', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
          RETURNING *`,
          [
            itemId,
            checklistId,
            item.title,
            item.description,
            i,
            item.isRequired,
            item.priority,
            item.estimatedDuration,
            item.dependencyIds,
          ]
        );

        createdItems.push(itemResult.rows[0]);
      }

      await db.query('COMMIT');

      logger.info('Checklist created successfully', { checklistId, projectId, itemCount: createdItems.length });

      return successResponse(
        {
          checklist: {
            ...checklist,
            items: createdItems,
          },
        },
        201
      );
    } catch (error) {
      await db.query('ROLLBACK');
      throw error;
    }
  } catch (error) {
    logger.error('Create checklist error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

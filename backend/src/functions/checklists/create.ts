import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { z } from 'zod';
import { v4 as uuidv4 } from 'uuid';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, validationErrorResponse, unauthorizedResponse, notFoundResponse, forbiddenResponse } from '../../utils/response';
import { validateInput } from '../../middleware/validator';
import { authenticateRequest } from '../../middleware/auth';
import { Checklist, ChecklistItem, Project } from '../../types';

const checklistItemSchema = z.object({
  text: z.string().min(1, 'Item text is required'),
  completed: z.boolean().default(false),
});

const createChecklistSchema = z.object({
  projectId: z.string().uuid('Invalid project ID'),
  name: z.string().min(1, 'Checklist name is required'),
  useTemplate: z.boolean().default(false),
  items: z.array(checklistItemSchema).optional(),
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

    const { projectId, name, useTemplate, items } = validation.data;

    // Verify project exists and user has access
    const projectResult = await db.query<Project>(
      'SELECT * FROM projects WHERE LOWER(id::text) = LOWER($1) AND deleted_at IS NULL',
      [projectId]
    );

    if (projectResult.rows.length === 0) {
      return notFoundResponse('Project');
    }

    const project = projectResult.rows[0];

    // Check access permissions (only contractor can create checklists)
    if (user.role !== 'admin' && project.contractor_id !== user.userId) {
      return forbiddenResponse('Only the contractor can create checklists');
    }

    // Determine checklist items
    let checklistItems: ChecklistItem[];

    if (useTemplate && project.metadata?.checklistTemplate) {
      // Use project template
      checklistItems = (project.metadata.checklistTemplate as string[]).map((text) => ({
        id: uuidv4(),
        text,
        completed: false,
      }));
    } else if (items && items.length > 0) {
      // Use provided items
      checklistItems = items.map((item) => ({
        id: uuidv4(),
        text: item.text,
        completed: item.completed,
      }));
    } else {
      return errorResponse(
        'Either useTemplate must be true or items must be provided',
        400,
        'INVALID_INPUT'
      );
    }

    // Create checklist
    const checklistId = uuidv4();
    const result = await db.query<Checklist>(
      `INSERT INTO checklists (
        id, project_id, name, template_id, items, created_by, created_at, updated_at
      ) VALUES ($1, $2, $3, $4, $5, $6, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
      RETURNING *`,
      [
        checklistId,
        projectId,
        name,
        useTemplate ? project.metadata?.template : null,
        JSON.stringify(checklistItems),
        user.userId,
      ]
    );

    const checklist = result.rows[0];

    logger.info('Checklist created successfully', { checklistId, projectId });

    return successResponse(
      {
        id: checklist.id,
        projectId: checklist.project_id,
        name: checklist.name,
        templateId: checklist.template_id,
        items: checklist.items,
        createdBy: checklist.created_by,
        createdAt: checklist.created_at,
        updatedAt: checklist.updated_at,
      },
      201
    );
  } catch (error) {
    logger.error('Create checklist error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { z } from 'zod';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, validationErrorResponse, unauthorizedResponse, notFoundResponse, forbiddenResponse } from '../../utils/response';
import { validateInput } from '../../middleware/validator';
import { authenticateRequest } from '../../middleware/auth';
import { Project } from '../../types';

const updateProjectSchema = z.object({
  name: z.string().min(1).optional(),
  description: z.string().optional(),
  address: z.string().min(1).optional(),
  status: z.enum(['planning', 'in_progress', 'completed', 'on_hold']).optional(),
  endDate: z.string().datetime().optional(),
  budget: z.number().positive().optional(),
  metadata: z.record(z.any()).optional(),
});

type UpdateProjectInput = z.infer<typeof updateProjectSchema>;

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Update project request received');

    // Authenticate request
    let user;
    try {
      user = authenticateRequest(event);
    } catch (error) {
      return unauthorizedResponse();
    }

    logger.setContext({ userId: user.userId });

    // Get project ID from path
    const projectId = event.pathParameters?.id;

    if (!projectId) {
      return errorResponse('Project ID is required', 400, 'MISSING_PROJECT_ID');
    }

    // Parse and validate input
    const body = JSON.parse(event.body || '{}');
    const validation = validateInput(updateProjectSchema, body);

    if (!validation.success) {
      return validationErrorResponse(validation.errors);
    }

    // Check if project exists and user has access
    const existingResult = await db.query<Project>(
      'SELECT * FROM projects WHERE LOWER(id::text) = LOWER($1) AND deleted_at IS NULL',
      [projectId]
    );

    if (existingResult.rows.length === 0) {
      return notFoundResponse('Project');
    }

    const existingProject = existingResult.rows[0];

    // Check permissions (only contractor or admin can update)
    if (user.role !== 'admin' && existingProject.contractor_id !== user.userId) {
      logger.warn('Unauthorized project update attempt', { projectId, userId: user.userId });
      return forbiddenResponse('You do not have permission to update this project');
    }

    // Build update query
    const updates: string[] = [];
    const params: any[] = [];
    let paramCount = 0;

    Object.entries(validation.data).forEach(([key, value]) => {
      if (value !== undefined) {
        const dbKey = key.replace(/([A-Z])/g, '_$1').toLowerCase();
        updates.push(`${dbKey} = $${++paramCount}`);
        params.push(typeof value === 'object' ? JSON.stringify(value) : value);
      }
    });

    if (updates.length === 0) {
      return errorResponse('No valid fields to update', 400, 'NO_UPDATES');
    }

    // Add updated_at
    updates.push(`updated_at = CURRENT_TIMESTAMP`);
    params.push(projectId);

    const result = await db.query<Project>(
      `UPDATE projects
       SET ${updates.join(', ')}
       WHERE id = $${++paramCount}
       RETURNING *`,
      params
    );

    const project = result.rows[0];

    logger.info('Project updated successfully', { projectId });

    return successResponse({
      id: project.id,
      name: project.name,
      description: project.description,
      industry: project.industry,
      address: project.address,
      clientId: project.client_id,
      contractorId: project.contractor_id,
      status: project.status,
      startDate: project.start_date,
      endDate: project.end_date,
      budget: project.budget,
      metadata: project.metadata,
      createdAt: project.created_at,
      updatedAt: project.updated_at,
    });
  } catch (error) {
    logger.error('Update project error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

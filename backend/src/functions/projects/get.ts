import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, unauthorizedResponse, notFoundResponse, forbiddenResponse } from '../../utils/response';
import { authenticateRequest } from '../../middleware/auth';
import { Project } from '../../types';

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Get project request received');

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

    // Get project with related data
    const result = await db.query<Project>(
      `SELECT p.*,
        u1.id as client_id_full,
        u1.email as client_email,
        u1.first_name as client_first_name,
        u1.last_name as client_last_name,
        u2.id as contractor_id_full,
        u2.email as contractor_email,
        u2.first_name as contractor_first_name,
        u2.last_name as contractor_last_name,
        (SELECT COUNT(*) FROM photos WHERE project_id = p.id) as photo_count,
        (SELECT COUNT(*) FROM checklists WHERE project_id = p.id) as checklist_count
       FROM projects p
       LEFT JOIN users u1 ON p.client_id = u1.id
       LEFT JOIN users u2 ON p.contractor_id = u2.id
       WHERE LOWER(p.id::text) = LOWER($1) AND p.deleted_at IS NULL`,
      [projectId]
    );

    if (result.rows.length === 0) {
      logger.warn('Project not found', { projectId });
      return notFoundResponse('Project');
    }

    const project = result.rows[0];

    // Check access permissions
    if (user.role !== 'admin') {
      if (
        user.role === 'contractor' && project.contractor_id !== user.userId ||
        user.role === 'client' && project.client_id !== user.userId
      ) {
        logger.warn('Unauthorized project access attempt', { projectId, userId: user.userId });
        return forbiddenResponse('You do not have access to this project');
      }
    }

    logger.info('Project retrieved successfully', { projectId });

    return successResponse({
      id: project.id,
      name: project.name,
      description: project.description,
      industry: project.industry,
      address: project.address,
      client: {
        id: project.client_id,
        email: (project as any).client_email,
        firstName: (project as any).client_first_name,
        lastName: (project as any).client_last_name,
      },
      contractor: {
        id: project.contractor_id,
        email: (project as any).contractor_email,
        firstName: (project as any).contractor_first_name,
        lastName: (project as any).contractor_last_name,
      },
      status: project.status,
      startDate: project.start_date,
      endDate: project.end_date,
      budget: project.budget,
      metadata: project.metadata,
      photoCount: (project as any).photo_count,
      checklistCount: (project as any).checklist_count,
      createdAt: project.created_at,
      updatedAt: project.updated_at,
    });
  } catch (error) {
    logger.error('Get project error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

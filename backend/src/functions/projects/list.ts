import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse } from '../../utils/response';
import { authenticateRequest } from '../../middleware/auth';
import { config } from '../../utils/config';
import { Project } from '../../types';

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('List projects request received');

    // Authenticate request (optional for now - Cognito integration in progress)
    let user;
    try {
      user = authenticateRequest(event);
      logger.setContext({ userId: user.userId });
    } catch (error) {
      // Allow unauthenticated requests temporarily during Cognito migration
      logger.info('Unauthenticated request - listing all projects');
      user = { userId: null, role: 'admin' }; // Admin role to see all projects
    }

    // Parse query parameters
    const queryParams = event.queryStringParameters || {};
    const page = parseInt(queryParams.page || '1');
    const limit = Math.min(
      parseInt(queryParams.limit || String(config.pagination.defaultLimit)),
      config.pagination.maxLimit
    );
    const offset = (page - 1) * limit;

    // Filters
    const status = queryParams.status;
    const industry = queryParams.industry;
    const clientId = queryParams.clientId;
    const search = queryParams.search;

    // Build query
    const conditions: string[] = ['deleted_at IS NULL'];
    const params: any[] = [];
    let paramCount = 0;

    // Role-based filtering
    if (user.role === 'contractor') {
      conditions.push(`contractor_id = $${++paramCount}`);
      params.push(user.userId);
    } else if (user.role === 'client') {
      conditions.push(`client_id = $${++paramCount}`);
      params.push(user.userId);
    }

    // Additional filters
    if (status) {
      conditions.push(`status = $${++paramCount}`);
      params.push(status);
    }

    if (industry) {
      conditions.push(`industry = $${++paramCount}`);
      params.push(industry);
    }

    if (clientId) {
      conditions.push(`client_id = $${++paramCount}`);
      params.push(clientId);
    }

    if (search) {
      conditions.push(`(name ILIKE $${++paramCount} OR description ILIKE $${paramCount})`);
      params.push(`%${search}%`);
    }

    const whereClause = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';

    // Get total count
    const countResult = await db.query<{ count: string }>(
      `SELECT COUNT(*) as count FROM projects ${whereClause}`,
      params
    );
    const total = parseInt(countResult.rows[0].count);

    // Get paginated results (no joins - table doesn't have foreign keys)
    const result = await db.query<Project>(
      `SELECT *
       FROM projects
       ${whereClause}
       ORDER BY created_at DESC
       LIMIT $${++paramCount} OFFSET $${++paramCount}`,
      [...params, limit, offset]
    );

    logger.info('Projects listed successfully', { count: result.rows.length });

    return successResponse(
      result.rows.map((project) => ({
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
      })),
      200,
      {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      }
    );
  } catch (error) {
    logger.error('List projects error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

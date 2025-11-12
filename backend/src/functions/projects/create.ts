import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { z } from 'zod';
import { v4 as uuidv4 } from 'uuid';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, validationErrorResponse, unauthorizedResponse } from '../../utils/response';
import { validateInput } from '../../middleware/validator';
import { authenticateRequest } from '../../middleware/auth';
import { Project } from '../../types';

const createProjectSchema = z.object({
  name: z.string().min(1, 'Project name is required'),
  description: z.string().optional(),
  industry: z.string().min(1, 'Industry is required'),
  address: z.string().min(1, 'Address is required'),
  clientId: z.string().uuid('Invalid client ID'),
  status: z.enum(['planning', 'in_progress', 'completed', 'on_hold']).default('planning'),
  startDate: z.string().datetime(),
  endDate: z.string().datetime().optional(),
  budget: z.number().positive().optional(),
  metadata: z.record(z.any()).optional(),
});

type CreateProjectInput = z.infer<typeof createProjectSchema>;

// Industry templates for checklists
const INDUSTRY_TEMPLATES: Record<string, string[]> = {
  roofing: [
    'Initial roof inspection',
    'Material delivery verification',
    'Old shingle removal',
    'Deck inspection and repair',
    'Underlayment installation',
    'Shingle installation',
    'Flashing installation',
    'Final inspection',
  ],
  landscaping: [
    'Site assessment',
    'Soil preparation',
    'Irrigation setup',
    'Planting',
    'Mulching',
    'Final walkthrough',
  ],
  hvac: [
    'Equipment removal',
    'Ductwork inspection',
    'New equipment installation',
    'System testing',
    'Thermostat programming',
  ],
};

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Create project request received');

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
    const validation = validateInput(createProjectSchema, body);

    if (!validation.success) {
      return validationErrorResponse(validation.errors);
    }

    const {
      name,
      description,
      industry,
      address,
      clientId,
      status,
      startDate,
      endDate,
      budget,
      metadata,
    } = validation.data;

    // Verify client exists
    const clientCheck = await db.query(
      'SELECT id FROM users WHERE id = $1 AND role = $2',
      [clientId, 'client']
    );

    if (clientCheck.rows.length === 0) {
      return errorResponse('Invalid client ID', 400, 'INVALID_CLIENT');
    }

    // Create project with template metadata
    const projectId = uuidv4();
    const industryTemplate = INDUSTRY_TEMPLATES[industry.toLowerCase()] || [];
    const projectMetadata = {
      ...metadata,
      template: industry,
      checklistTemplate: industryTemplate,
    };

    const result = await db.query<Project>(
      `INSERT INTO projects (
        id, name, description, industry, address, client_id, contractor_id,
        status, start_date, end_date, budget, metadata, created_at, updated_at
      ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
      RETURNING *`,
      [
        projectId,
        name,
        description || null,
        industry,
        address,
        clientId,
        user.userId,
        status,
        startDate,
        endDate || null,
        budget || null,
        JSON.stringify(projectMetadata),
      ]
    );

    const project = result.rows[0];

    logger.info('Project created successfully', { projectId });

    return successResponse(
      {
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
      },
      201
    );
  } catch (error) {
    logger.error('Create project error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

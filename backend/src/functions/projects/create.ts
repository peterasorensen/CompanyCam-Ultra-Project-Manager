import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { z } from 'zod';
import { v4 as uuidv4 } from 'uuid';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, validationErrorResponse } from '../../utils/response';
import { validateInput } from '../../middleware/validator';
import { authenticateRequest } from '../../middleware/auth';
import { Project } from '../../types';

const createProjectSchema = z.object({
  name: z.string().min(1, 'Project name is required'),
  description: z.string().optional(),
  industry: z.string().min(1, 'Industry is required'),
  address: z.string().optional().default(''),
  clientId: z.string().uuid('Invalid client ID').optional(),
  clientName: z.string().optional(),
  clientEmail: z.string().email().optional(),
  clientPhone: z.string().optional(),
  status: z.enum(['active', 'planning', 'in_progress', 'completed', 'on_hold', 'archived']).default('active'),
  startDate: z.string().datetime().optional(),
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

    // Authenticate request (optional for now - Cognito integration in progress)
    let user;
    try {
      user = authenticateRequest(event);
      logger.setContext({ userId: user.userId });
    } catch (error) {
      // Allow unauthenticated requests temporarily during Cognito migration
      logger.info('Unauthenticated request - using default user');
      user = { userId: 'a0000000-0000-0000-0000-000000000001', role: 'contractor' };
    }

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
      clientName,
      clientEmail,
      clientPhone,
      status,
      startDate,
      endDate,
      budget,
      metadata,
    } = validation.data;

    // Create project with template metadata
    const projectId = uuidv4();
    const industryTemplate = INDUSTRY_TEMPLATES[industry.toLowerCase()] || [];
    const customFields = {
      ...metadata,
      template: industry,
      checklistTemplate: industryTemplate,
    };

    const result = await db.query<Project>(
      `INSERT INTO projects (
        id, name, description, industry, address, client_name, client_email, client_phone,
        status, user_id, custom_fields, created_at, updated_at
      ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
      RETURNING *`,
      [
        projectId,
        name,
        description || null,
        industry,
        address || '',
        clientName || null,
        clientEmail || null,
        clientPhone || null,
        status,
        user.userId,
        JSON.stringify(customFields),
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
        clientName: project.client_name,
        clientEmail: project.client_email,
        clientPhone: project.client_phone,
        status: project.status,
        customFields: project.custom_fields,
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

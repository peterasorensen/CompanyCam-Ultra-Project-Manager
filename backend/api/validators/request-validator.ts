import { APIGatewayProxyEvent } from 'aws-lambda';
import Ajv, { JSONSchemaType, ValidateFunction } from 'ajv';
import addFormats from 'ajv-formats';

const ajv = new Ajv({ allErrors: true, removeAdditional: 'all' });
addFormats(ajv);

/**
 * Validation error type
 */
export interface ValidationError {
  field: string;
  message: string;
  value?: any;
}

/**
 * Validation result type
 */
export interface ValidationResult {
  valid: boolean;
  errors?: ValidationError[];
  data?: any;
}

/**
 * Common schemas
 */

// UUID schema
const uuidSchema = {
  type: 'string',
  format: 'uuid',
};

// Email schema
const emailSchema = {
  type: 'string',
  format: 'email',
  maxLength: 255,
};

// Pagination schema
const paginationSchema = {
  type: 'object',
  properties: {
    page: { type: 'integer', minimum: 1, default: 1 },
    limit: { type: 'integer', minimum: 1, maximum: 100, default: 20 },
  },
};

/**
 * Request body schemas
 */

// User registration schema
export const registerSchema: JSONSchemaType<any> = {
  type: 'object',
  properties: {
    email: { type: 'string', format: 'email' },
    password: { type: 'string', minLength: 8, maxLength: 128 },
    name: { type: 'string', minLength: 1, maxLength: 255 },
    organizationId: { type: 'string', format: 'uuid', nullable: true },
  },
  required: ['email', 'password', 'name'],
  additionalProperties: false,
};

// User login schema
export const loginSchema: JSONSchemaType<any> = {
  type: 'object',
  properties: {
    email: { type: 'string', format: 'email' },
    password: { type: 'string' },
  },
  required: ['email', 'password'],
  additionalProperties: false,
};

// Create project schema
export const createProjectSchema: JSONSchemaType<any> = {
  type: 'object',
  properties: {
    name: { type: 'string', minLength: 1, maxLength: 255 },
    description: { type: 'string', maxLength: 2000, nullable: true },
    address: {
      type: 'object',
      properties: {
        street: { type: 'string', nullable: true },
        city: { type: 'string', nullable: true },
        state: { type: 'string', nullable: true },
        zipCode: { type: 'string', nullable: true },
      },
      nullable: true,
      required: [],
    },
  },
  required: ['name'],
  additionalProperties: false,
};

// Update project schema
export const updateProjectSchema: JSONSchemaType<any> = {
  type: 'object',
  properties: {
    name: { type: 'string', minLength: 1, maxLength: 255, nullable: true },
    description: { type: 'string', maxLength: 2000, nullable: true },
    status: {
      type: 'string',
      enum: ['planning', 'in_progress', 'completed', 'cancelled'],
      nullable: true,
    },
  },
  additionalProperties: false,
};

// Create checklist schema
export const createChecklistSchema: JSONSchemaType<any> = {
  type: 'object',
  properties: {
    name: { type: 'string', minLength: 1, maxLength: 255 },
    description: { type: 'string', maxLength: 2000, nullable: true },
    items: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          title: { type: 'string', minLength: 1, maxLength: 255 },
          description: { type: 'string', maxLength: 1000, nullable: true },
          order: { type: 'integer', minimum: 0, nullable: true },
        },
        required: ['title'],
      },
      nullable: true,
    },
  },
  required: ['name'],
  additionalProperties: false,
};

// Update checklist item schema
export const updateChecklistItemSchema: JSONSchemaType<any> = {
  type: 'object',
  properties: {
    title: { type: 'string', minLength: 1, maxLength: 255, nullable: true },
    description: { type: 'string', maxLength: 1000, nullable: true },
    completed: { type: 'boolean', nullable: true },
  },
  additionalProperties: false,
};

// Photo metadata update schema
export const updatePhotoSchema: JSONSchemaType<any> = {
  type: 'object',
  properties: {
    caption: { type: 'string', maxLength: 500, nullable: true },
    tags: {
      type: 'array',
      items: { type: 'string', maxLength: 50 },
      maxItems: 20,
      nullable: true,
    },
  },
  additionalProperties: false,
};

// AI analysis request schema
export const aiAnalysisSchema: JSONSchemaType<any> = {
  type: 'object',
  properties: {
    analysisTypes: {
      type: 'array',
      items: {
        type: 'string',
        enum: ['damage_detection', 'material_detection', 'object_detection'],
      },
      nullable: true,
    },
  },
  additionalProperties: false,
};

// Create material schema
export const createMaterialSchema: JSONSchemaType<any> = {
  type: 'object',
  properties: {
    type: { type: 'string', minLength: 1, maxLength: 100 },
    brand: { type: 'string', maxLength: 100, nullable: true },
    quantity: { type: 'integer', minimum: 0 },
    unit: { type: 'string', maxLength: 50, nullable: true },
    photoId: { type: 'string', format: 'uuid', nullable: true },
  },
  required: ['type', 'quantity'],
  additionalProperties: false,
};

// Verify material schema
export const verifyMaterialSchema: JSONSchemaType<any> = {
  type: 'object',
  properties: {
    verified: { type: 'boolean', nullable: true },
    actualQuantity: { type: 'integer', minimum: 0, nullable: true },
  },
  additionalProperties: false,
};

// Generate report schema
export const generateReportSchema: JSONSchemaType<any> = {
  type: 'object',
  properties: {
    type: {
      type: 'string',
      enum: ['insurance', 'progress', 'material', 'inspection'],
    },
    title: { type: 'string', maxLength: 255, nullable: true },
    includePhotos: { type: 'boolean', nullable: true },
    includeDamageAnalysis: { type: 'boolean', nullable: true },
  },
  required: ['type'],
  additionalProperties: false,
};

// AI checklist update schema
export const aiChecklistUpdateSchema: JSONSchemaType<any> = {
  type: 'object',
  properties: {
    checklistId: { type: 'string', format: 'uuid' },
    input: { type: 'string', minLength: 1, maxLength: 1000 },
    inputType: {
      type: 'string',
      enum: ['text', 'voice'],
      nullable: true,
    },
  },
  required: ['checklistId', 'input'],
  additionalProperties: false,
};

// AI checklist query schema
export const aiChecklistQuerySchema: JSONSchemaType<any> = {
  type: 'object',
  properties: {
    checklistId: { type: 'string', format: 'uuid' },
    query: { type: 'string', minLength: 1, maxLength: 1000 },
  },
  required: ['checklistId', 'query'],
  additionalProperties: false,
};

/**
 * Compiled validators cache
 */
const validators: Map<string, ValidateFunction> = new Map();

/**
 * Get or compile validator for schema
 */
function getValidator(schema: JSONSchemaType<any>, key: string): ValidateFunction {
  if (!validators.has(key)) {
    validators.set(key, ajv.compile(schema));
  }
  return validators.get(key)!;
}

/**
 * Validate request body against schema
 */
export function validateBody<T = any>(
  body: any,
  schema: JSONSchemaType<any>,
  schemaKey: string
): ValidationResult {
  const validator = getValidator(schema, schemaKey);

  const valid = validator(body);

  if (!valid && validator.errors) {
    const errors: ValidationError[] = validator.errors.map((err) => ({
      field: err.instancePath.substring(1) || err.params.missingProperty || 'body',
      message: err.message || 'Validation failed',
      value: err.data,
    }));

    return { valid: false, errors };
  }

  return { valid: true, data: body };
}

/**
 * Validate path parameters
 */
export function validatePathParams(
  params: Record<string, string>,
  requiredParams: string[]
): ValidationResult {
  const errors: ValidationError[] = [];

  for (const param of requiredParams) {
    if (!params[param]) {
      errors.push({
        field: param,
        message: `Missing required path parameter: ${param}`,
      });
    }
  }

  if (errors.length > 0) {
    return { valid: false, errors };
  }

  return { valid: true, data: params };
}

/**
 * Validate query parameters
 */
export function validateQueryParams(
  params: Record<string, string>,
  allowedParams: string[]
): ValidationResult {
  const errors: ValidationError[] = [];
  const validatedParams: Record<string, any> = {};

  for (const [key, value] of Object.entries(params)) {
    if (!allowedParams.includes(key)) {
      errors.push({
        field: key,
        message: `Unknown query parameter: ${key}`,
      });
    } else {
      validatedParams[key] = value;
    }
  }

  if (errors.length > 0) {
    return { valid: false, errors };
  }

  return { valid: true, data: validatedParams };
}

/**
 * Validate UUID format
 */
export function validateUUID(value: string, fieldName: string = 'id'): ValidationResult {
  const uuidRegex = /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

  if (!uuidRegex.test(value)) {
    return {
      valid: false,
      errors: [
        {
          field: fieldName,
          message: `Invalid UUID format for ${fieldName}`,
          value,
        },
      ],
    };
  }

  return { valid: true, data: value };
}

/**
 * Validate pagination parameters
 */
export function validatePagination(
  page?: string,
  limit?: string
): ValidationResult & { data?: { page: number; limit: number } } {
  const pageNum = page ? parseInt(page, 10) : 1;
  const limitNum = limit ? parseInt(limit, 10) : 20;

  const errors: ValidationError[] = [];

  if (isNaN(pageNum) || pageNum < 1) {
    errors.push({
      field: 'page',
      message: 'Page must be a positive integer',
      value: page,
    });
  }

  if (isNaN(limitNum) || limitNum < 1 || limitNum > 100) {
    errors.push({
      field: 'limit',
      message: 'Limit must be between 1 and 100',
      value: limit,
    });
  }

  if (errors.length > 0) {
    return { valid: false, errors };
  }

  return {
    valid: true,
    data: { page: pageNum, limit: limitNum },
  };
}

/**
 * Extract and parse request body
 */
export function parseBody(event: APIGatewayProxyEvent): any {
  if (!event.body) {
    return null;
  }

  try {
    return JSON.parse(event.body);
  } catch (error) {
    throw new Error('Invalid JSON in request body');
  }
}

/**
 * Create validation error response
 */
export function createValidationErrorResponse(errors: ValidationError[]) {
  return {
    statusCode: 422,
    headers: {
      'Content-Type': 'application/json',
      'Access-Control-Allow-Origin': '*',
    },
    body: JSON.stringify({
      error: 'ValidationError',
      message: 'Request validation failed',
      statusCode: 422,
      validationErrors: errors,
    }),
  };
}

/**
 * Middleware for request validation
 */
export function validateRequest(
  event: APIGatewayProxyEvent,
  options: {
    bodySchema?: { schema: JSONSchemaType<any>; key: string };
    pathParams?: string[];
    queryParams?: string[];
  }
) {
  // Validate body if schema provided
  if (options.bodySchema) {
    const body = parseBody(event);
    const result = validateBody(body, options.bodySchema.schema, options.bodySchema.key);

    if (!result.valid) {
      return createValidationErrorResponse(result.errors!);
    }
  }

  // Validate path parameters
  if (options.pathParams) {
    const result = validatePathParams(event.pathParameters || {}, options.pathParams);

    if (!result.valid) {
      return createValidationErrorResponse(result.errors!);
    }
  }

  // Validate query parameters
  if (options.queryParams) {
    const result = validateQueryParams(event.queryStringParameters || {}, options.queryParams);

    if (!result.valid) {
      return createValidationErrorResponse(result.errors!);
    }
  }

  return null; // No validation errors
}

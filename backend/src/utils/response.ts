import { APIGatewayProxyResult } from 'aws-lambda';
import { APIResponse } from '../types';

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'Content-Type,Authorization',
  'Access-Control-Allow-Methods': 'GET,POST,PUT,DELETE,OPTIONS',
  'Content-Type': 'application/json',
};

export function successResponse<T>(
  data: T,
  statusCode: number = 200,
  metadata?: any
): APIGatewayProxyResult {
  const response: APIResponse<T> = {
    success: true,
    data,
    ...(metadata && { metadata }),
  };

  return {
    statusCode,
    headers: CORS_HEADERS,
    body: JSON.stringify(response),
  };
}

export function errorResponse(
  message: string,
  statusCode: number = 500,
  code: string = 'INTERNAL_ERROR',
  details?: any
): APIGatewayProxyResult {
  const response: APIResponse = {
    success: false,
    error: {
      message,
      code,
      ...(details && { details }),
    },
  };

  return {
    statusCode,
    headers: CORS_HEADERS,
    body: JSON.stringify(response),
  };
}

export function validationErrorResponse(
  errors: any[]
): APIGatewayProxyResult {
  return errorResponse(
    'Validation failed',
    400,
    'VALIDATION_ERROR',
    errors
  );
}

export function unauthorizedResponse(
  message: string = 'Unauthorized'
): APIGatewayProxyResult {
  return errorResponse(message, 401, 'UNAUTHORIZED');
}

export function forbiddenResponse(
  message: string = 'Forbidden'
): APIGatewayProxyResult {
  return errorResponse(message, 403, 'FORBIDDEN');
}

export function notFoundResponse(
  resource: string = 'Resource'
): APIGatewayProxyResult {
  return errorResponse(`${resource} not found`, 404, 'NOT_FOUND');
}

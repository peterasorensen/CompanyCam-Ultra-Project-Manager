import { APIGatewayProxyEvent } from 'aws-lambda';
import jwt from 'jsonwebtoken';
import { config } from '../utils/config';
import { JWTPayload } from '../types';
import { logger } from '../utils/logger';

export interface AuthenticatedEvent extends APIGatewayProxyEvent {
  user?: JWTPayload;
}

export function extractToken(event: APIGatewayProxyEvent): string | null {
  const authHeader = event.headers?.Authorization || event.headers?.authorization;

  if (!authHeader) {
    return null;
  }

  const parts = authHeader.split(' ');
  if (parts.length !== 2 || parts[0] !== 'Bearer') {
    return null;
  }

  return parts[1];
}

export function verifyToken(token: string): JWTPayload {
  try {
    const decoded = jwt.verify(token, config.jwt.secret) as JWTPayload;
    return decoded;
  } catch (error) {
    logger.error('Token verification failed', error);
    throw new Error('Invalid token');
  }
}

export function authenticateRequest(
  event: APIGatewayProxyEvent
): JWTPayload {
  // When using Cognito authorizer, user info is in requestContext.authorizer.claims
  if (event.requestContext?.authorizer?.claims) {
    const claims = event.requestContext.authorizer.claims;
    return {
      userId: claims.sub, // Cognito user ID
      email: claims.email,
      role: claims['custom:role'] || 'admin', // Default to admin if no role set
    };
  }

  // Fallback to JWT verification for non-Cognito requests
  const token = extractToken(event);

  if (!token) {
    throw new Error('No token provided');
  }

  return verifyToken(token);
}

export function generateAccessToken(payload: JWTPayload): string {
  return jwt.sign(payload, config.jwt.secret, {
    expiresIn: config.jwt.accessTokenExpiry,
  });
}

export function generateRefreshToken(payload: JWTPayload): string {
  return jwt.sign(payload, config.jwt.secret, {
    expiresIn: config.jwt.refreshTokenExpiry,
  });
}

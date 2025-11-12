import {
  APIGatewayAuthorizerResult,
  APIGatewayTokenAuthorizerEvent,
  PolicyDocument,
} from 'aws-lambda';
import * as jwt from 'jsonwebtoken';
import { SecretsManagerClient, GetSecretValueCommand } from '@aws-sdk/client-secrets-manager';

interface JWTPayload {
  userId: string;
  email: string;
  role: string;
  organizationId?: string;
  permissions?: string[];
  iat: number;
  exp: number;
}

interface AuthorizerContext {
  userId: string;
  email: string;
  role: string;
  organizationId?: string;
  permissions: string;
}

// Cache for JWT secret (5 minute TTL)
let cachedSecret: string | null = null;
let secretExpiry: number = 0;
const SECRET_CACHE_TTL = 5 * 60 * 1000; // 5 minutes

// Cache for authorization policies (5 minute TTL)
const policyCache = new Map<string, { policy: APIGatewayAuthorizerResult; expiry: number }>();
const POLICY_CACHE_TTL = 5 * 60 * 1000; // 5 minutes

const secretsClient = new SecretsManagerClient({ region: process.env.AWS_REGION || 'us-east-1' });

/**
 * Retrieve JWT secret from AWS Secrets Manager with caching
 */
async function getJWTSecret(): Promise<string> {
  const now = Date.now();

  // Return cached secret if still valid
  if (cachedSecret && now < secretExpiry) {
    console.log('Using cached JWT secret');
    return cachedSecret;
  }

  console.log('Fetching JWT secret from Secrets Manager');

  try {
    const command = new GetSecretValueCommand({
      SecretId: process.env.JWT_SECRET_NAME || 'companycam/jwt-secret',
    });

    const response = await secretsClient.send(command);

    if (!response.SecretString) {
      throw new Error('JWT secret not found in Secrets Manager');
    }

    const secret = JSON.parse(response.SecretString);
    cachedSecret = secret.jwtSecret || secret.value;
    secretExpiry = now + SECRET_CACHE_TTL;

    return cachedSecret;
  } catch (error) {
    console.error('Failed to retrieve JWT secret:', error);
    throw new Error('Failed to retrieve JWT secret');
  }
}

/**
 * Verify and decode JWT token
 */
async function verifyToken(token: string, secret: string): Promise<JWTPayload> {
  return new Promise((resolve, reject) => {
    jwt.verify(token, secret, { algorithms: ['HS256'] }, (err, decoded) => {
      if (err) {
        console.error('JWT verification failed:', err.message);
        reject(new Error(`Token verification failed: ${err.message}`));
      } else {
        resolve(decoded as JWTPayload);
      }
    });
  });
}

/**
 * Generate IAM policy for API Gateway
 */
function generatePolicy(
  principalId: string,
  effect: 'Allow' | 'Deny',
  resource: string,
  context?: AuthorizerContext
): APIGatewayAuthorizerResult {
  const policyDocument: PolicyDocument = {
    Version: '2012-10-17',
    Statement: [
      {
        Action: 'execute-api:Invoke',
        Effect: effect,
        Resource: resource,
      },
    ],
  };

  const authResponse: APIGatewayAuthorizerResult = {
    principalId,
    policyDocument,
    context: context as any,
  };

  return authResponse;
}

/**
 * Check if user has required permissions for the resource
 */
function hasPermission(payload: JWTPayload, methodArn: string): boolean {
  // Extract HTTP method and resource from methodArn
  // Format: arn:aws:execute-api:region:account-id:api-id/stage/method/resource
  const arnParts = methodArn.split(':');
  const apiGatewayArn = arnParts[5];
  const [apiId, stage, method, ...resourceParts] = apiGatewayArn.split('/');
  const resource = resourceParts.join('/');

  console.log(`Checking permissions for ${method} /${resource}`);

  // Admin role has access to everything
  if (payload.role === 'admin') {
    return true;
  }

  // Define permission rules based on role and resource
  const permissionRules: Record<string, string[]> = {
    manager: [
      'GET /projects',
      'POST /projects',
      'PUT /projects/*',
      'GET /projects/*/checklists',
      'POST /projects/*/checklists',
      'GET /projects/*/photos',
      'POST /projects/*/photos',
      'GET /projects/*/materials',
      'POST /projects/*/materials',
      'GET /reports/*',
      'POST /projects/*/reports',
    ],
    contractor: [
      'GET /projects',
      'GET /projects/*',
      'GET /projects/*/checklists',
      'PUT /checklists/*',
      'POST /checklists/*/items/*/complete',
      'GET /projects/*/photos',
      'POST /projects/*/photos',
      'GET /photos/*',
      'POST /photos/*/analyze',
      'POST /ai/checklist/*',
    ],
    adjuster: [
      'GET /projects',
      'GET /projects/*',
      'GET /projects/*/photos',
      'GET /photos/*',
      'GET /photos/*/analysis',
      'GET /projects/*/reports',
      'GET /reports/*',
    ],
  };

  const allowedPatterns = permissionRules[payload.role] || [];

  // Check if the method and resource match any allowed pattern
  for (const pattern of allowedPatterns) {
    const [allowedMethod, allowedResource] = pattern.split(' ');

    if (allowedMethod === method || allowedMethod === '*') {
      // Convert pattern to regex (replace * with .*)
      const resourceRegex = new RegExp(
        '^' + allowedResource.replace(/\*/g, '[^/]+').replace(/\//g, '\\/') + '$'
      );

      if (resourceRegex.test('/' + resource)) {
        console.log(`Permission granted: matched pattern ${pattern}`);
        return true;
      }
    }
  }

  // Check custom permissions array if present
  if (payload.permissions && payload.permissions.length > 0) {
    const requestedPermission = `${method}:/${resource}`;
    if (payload.permissions.includes(requestedPermission)) {
      console.log(`Permission granted: custom permission ${requestedPermission}`);
      return true;
    }
  }

  console.log('Permission denied: no matching rule found');
  return false;
}

/**
 * Main Lambda authorizer handler
 */
export async function handler(
  event: APIGatewayTokenAuthorizerEvent
): Promise<APIGatewayAuthorizerResult> {
  console.log('Authorizer invoked:', {
    methodArn: event.methodArn,
    authorizationToken: event.authorizationToken ? 'present' : 'missing',
  });

  try {
    // Extract token from Authorization header
    const token = event.authorizationToken;

    if (!token) {
      console.error('No authorization token provided');
      throw new Error('Unauthorized');
    }

    // Remove 'Bearer ' prefix if present
    const cleanToken = token.replace(/^Bearer\s+/i, '');

    // Check policy cache
    const cacheKey = `${cleanToken}:${event.methodArn}`;
    const cachedPolicy = policyCache.get(cacheKey);

    if (cachedPolicy && Date.now() < cachedPolicy.expiry) {
      console.log('Returning cached authorization policy');
      return cachedPolicy.policy;
    }

    // Get JWT secret
    const jwtSecret = await getJWTSecret();

    // Verify token
    const payload = await verifyToken(cleanToken, jwtSecret);

    console.log('Token verified for user:', {
      userId: payload.userId,
      email: payload.email,
      role: payload.role,
    });

    // Check if token is expired
    const now = Math.floor(Date.now() / 1000);
    if (payload.exp < now) {
      console.error('Token has expired');
      throw new Error('Token expired');
    }

    // Check permissions
    const hasAccess = hasPermission(payload, event.methodArn);

    if (!hasAccess) {
      console.error('User does not have permission for this resource');
      // Return deny policy
      const denyPolicy = generatePolicy('user', 'Deny', event.methodArn);
      return denyPolicy;
    }

    // Build authorization context
    const context: AuthorizerContext = {
      userId: payload.userId,
      email: payload.email,
      role: payload.role,
      organizationId: payload.organizationId,
      permissions: JSON.stringify(payload.permissions || []),
    };

    // Generate allow policy with wildcard to cache for all resources
    // This allows the cached policy to be used for multiple requests
    const resourceArn = event.methodArn.split('/').slice(0, 2).join('/') + '/*';
    const policy = generatePolicy(payload.userId, 'Allow', resourceArn, context);

    // Cache the policy
    policyCache.set(cacheKey, {
      policy,
      expiry: Date.now() + POLICY_CACHE_TTL,
    });

    // Clean up expired cache entries (simple cleanup)
    if (policyCache.size > 1000) {
      const now = Date.now();
      for (const [key, value] of policyCache.entries()) {
        if (value.expiry < now) {
          policyCache.delete(key);
        }
      }
    }

    console.log('Authorization successful');
    return policy;
  } catch (error) {
    console.error('Authorization failed:', error);

    // For security, always return the same error message
    throw new Error('Unauthorized');
  }
}

/**
 * Health check for the authorizer (useful for monitoring)
 */
export async function healthCheck(): Promise<{ status: string; timestamp: string }> {
  try {
    // Test secret retrieval
    await getJWTSecret();

    return {
      status: 'healthy',
      timestamp: new Date().toISOString(),
    };
  } catch (error) {
    console.error('Health check failed:', error);
    throw error;
  }
}

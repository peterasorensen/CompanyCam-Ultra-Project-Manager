import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import bcrypt from 'bcrypt';
import { z } from 'zod';
import { v4 as uuidv4 } from 'uuid';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, validationErrorResponse } from '../../utils/response';
import { validateInput } from '../../middleware/validator';
import { generateAccessToken, generateRefreshToken } from '../../middleware/auth';
import { config } from '../../utils/config';
import { User, JWTPayload } from '../../types';

const registerSchema = z.object({
  email: z.string().email('Invalid email format'),
  password: z
    .string()
    .min(8, 'Password must be at least 8 characters')
    .regex(/[A-Z]/, 'Password must contain at least one uppercase letter')
    .regex(/[a-z]/, 'Password must contain at least one lowercase letter')
    .regex(/[0-9]/, 'Password must contain at least one number'),
  firstName: z.string().min(1, 'First name is required'),
  lastName: z.string().min(1, 'Last name is required'),
  role: z.enum(['admin', 'contractor', 'client']).default('contractor'),
});

type RegisterInput = z.infer<typeof registerSchema>;

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Registration request received');

    // Parse and validate input
    const body = JSON.parse(event.body || '{}');
    const validation = validateInput(registerSchema, body);

    if (!validation.success) {
      return validationErrorResponse(validation.errors);
    }

    const { email, password, firstName, lastName, role } = validation.data;

    // Check if user already exists
    const existingUserResult = await db.query<User>(
      'SELECT id FROM users WHERE email = $1',
      [email.toLowerCase()]
    );

    if (existingUserResult.rows.length > 0) {
      logger.warn('Registration attempt with existing email', { email });
      return errorResponse(
        'Email already registered',
        409,
        'EMAIL_EXISTS'
      );
    }

    // Hash password
    const passwordHash = await bcrypt.hash(password, config.bcrypt.saltRounds);

    // Insert new user
    const userId = uuidv4();
    const insertResult = await db.query<User>(
      `INSERT INTO users (id, email, password_hash, first_name, last_name, role, created_at, updated_at)
       VALUES ($1, $2, $3, $4, $5, $6, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
       RETURNING id, email, first_name, last_name, role, created_at`,
      [userId, email.toLowerCase(), passwordHash, firstName, lastName, role]
    );

    const user = insertResult.rows[0];

    // Generate tokens
    const tokenPayload: JWTPayload = {
      userId: user.id,
      email: user.email,
      role: user.role,
    };

    const accessToken = generateAccessToken(tokenPayload);
    const refreshToken = generateRefreshToken(tokenPayload);

    logger.info('User registered successfully', { userId: user.id });

    return successResponse(
      {
        user: {
          id: user.id,
          email: user.email,
          firstName: user.first_name,
          lastName: user.last_name,
          role: user.role,
        },
        accessToken,
        refreshToken,
      },
      201
    );
  } catch (error) {
    logger.error('Registration error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

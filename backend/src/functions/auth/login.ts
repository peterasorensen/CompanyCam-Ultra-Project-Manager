import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import bcrypt from 'bcrypt';
import { z } from 'zod';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, validationErrorResponse } from '../../utils/response';
import { validateInput } from '../../middleware/validator';
import { generateAccessToken, generateRefreshToken } from '../../middleware/auth';
import { User, JWTPayload } from '../../types';

const loginSchema = z.object({
  email: z.string().email('Invalid email format'),
  password: z.string().min(1, 'Password is required'),
});

type LoginInput = z.infer<typeof loginSchema>;

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Login request received');

    // Parse and validate input
    const body = JSON.parse(event.body || '{}');
    const validation = validateInput(loginSchema, body);

    if (!validation.success) {
      return validationErrorResponse(validation.errors);
    }

    const { email, password } = validation.data;

    // Query user from database
    const userResult = await db.query<User>(
      'SELECT * FROM users WHERE email = $1 AND deleted_at IS NULL',
      [email.toLowerCase()]
    );

    if (userResult.rows.length === 0) {
      logger.warn('Login attempt with invalid email', { email });
      return errorResponse('Invalid credentials', 401, 'INVALID_CREDENTIALS');
    }

    const user = userResult.rows[0];

    // Verify password
    const isPasswordValid = await bcrypt.compare(password, user.password_hash);

    if (!isPasswordValid) {
      logger.warn('Login attempt with invalid password', { userId: user.id });
      return errorResponse('Invalid credentials', 401, 'INVALID_CREDENTIALS');
    }

    // Generate tokens
    const tokenPayload: JWTPayload = {
      userId: user.id,
      email: user.email,
      role: user.role,
    };

    const accessToken = generateAccessToken(tokenPayload);
    const refreshToken = generateRefreshToken(tokenPayload);

    // Update last login timestamp
    await db.query(
      'UPDATE users SET updated_at = CURRENT_TIMESTAMP WHERE id = $1',
      [user.id]
    );

    logger.info('User logged in successfully', { userId: user.id });

    return successResponse({
      user: {
        id: user.id,
        email: user.email,
        firstName: user.first_name,
        lastName: user.last_name,
        role: user.role,
      },
      accessToken,
      refreshToken,
    });
  } catch (error) {
    logger.error('Login error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

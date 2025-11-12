import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { z } from 'zod';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, validationErrorResponse } from '../../utils/response';
import { validateInput } from '../../middleware/validator';
import { verifyToken, generateAccessToken, generateRefreshToken } from '../../middleware/auth';
import { User } from '../../types';

const refreshSchema = z.object({
  refreshToken: z.string().min(1, 'Refresh token is required'),
});

type RefreshInput = z.infer<typeof refreshSchema>;

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Token refresh request received');

    // Parse and validate input
    const body = JSON.parse(event.body || '{}');
    const validation = validateInput(refreshSchema, body);

    if (!validation.success) {
      return validationErrorResponse(validation.errors);
    }

    const { refreshToken } = validation.data;

    // Verify refresh token
    let payload;
    try {
      payload = verifyToken(refreshToken);
    } catch (error) {
      return errorResponse('Invalid refresh token', 401, 'INVALID_TOKEN');
    }

    // Verify user still exists and is active
    const userResult = await db.query<User>(
      'SELECT id, email, role FROM users WHERE id = $1 AND deleted_at IS NULL',
      [payload.userId]
    );

    if (userResult.rows.length === 0) {
      logger.warn('Token refresh for non-existent user', { userId: payload.userId });
      return errorResponse('User not found', 404, 'USER_NOT_FOUND');
    }

    const user = userResult.rows[0];

    // Generate new tokens
    const newTokenPayload = {
      userId: user.id,
      email: user.email,
      role: user.role,
    };

    const accessToken = generateAccessToken(newTokenPayload);
    const newRefreshToken = generateRefreshToken(newTokenPayload);

    logger.info('Tokens refreshed successfully', { userId: user.id });

    return successResponse({
      accessToken,
      refreshToken: newRefreshToken,
    });
  } catch (error) {
    logger.error('Token refresh error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

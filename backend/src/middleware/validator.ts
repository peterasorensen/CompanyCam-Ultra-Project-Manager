import { z } from 'zod';
import { logger } from '../utils/logger';

export function validateInput<T>(
  schema: z.ZodSchema<T>,
  data: unknown
): { success: true; data: T } | { success: false; errors: any[] } {
  try {
    const validated = schema.parse(data);
    return { success: true, data: validated };
  } catch (error) {
    if (error instanceof z.ZodError) {
      logger.warn('Validation failed', { errors: error.errors });
      return {
        success: false,
        errors: error.errors.map((err) => ({
          path: err.path.join('.'),
          message: err.message,
        })),
      };
    }
    logger.error('Unexpected validation error', error);
    return {
      success: false,
      errors: [{ message: 'Validation failed' }],
    };
  }
}

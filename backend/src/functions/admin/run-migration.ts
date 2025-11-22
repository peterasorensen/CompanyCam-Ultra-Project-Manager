import { APIGatewayProxyHandler } from 'aws-lambda';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse } from '../../utils/response';

/**
 * Run database migrations
 * This is a simple migration runner for adding the checklist_id column to photos
 */
export const handler: APIGatewayProxyHandler = async (event) => {
  try {
    logger.info('Running database migrations');

    // Migration 001: Add checklist_id column to photos table
    await db.query(`
      ALTER TABLE photos
      ADD COLUMN IF NOT EXISTS checklist_id UUID REFERENCES checklists(id) ON DELETE SET NULL;
    `);

    logger.info('Added checklist_id column to photos table');

    // Create index for performance
    await db.query(`
      CREATE INDEX IF NOT EXISTS idx_photos_checklist ON photos(checklist_id);
    `);

    logger.info('Created index on checklist_id');

    // Migration 002: Make uploaded_by nullable (users might not exist in users table yet)
    await db.query(`
      ALTER TABLE photos
      ALTER COLUMN uploaded_by DROP NOT NULL;
    `);

    logger.info('Made uploaded_by column nullable');

    // Migration 003: Drop foreign key constraint on uploaded_by (using Cognito, not users table)
    await db.query(`
      ALTER TABLE photos
      DROP CONSTRAINT IF EXISTS photos_uploaded_by_fkey;
    `);

    logger.info('Dropped foreign key constraint on uploaded_by');

    return successResponse({
      message: 'Migration completed successfully',
      migrations: [
        '001_add_checklist_id_to_photos',
        '002_make_uploaded_by_nullable',
        '003_drop_uploaded_by_fkey',
      ],
    });
  } catch (error) {
    logger.error('Migration error', error);
    return errorResponse('Migration failed', 500, 'MIGRATION_ERROR');
  }
};

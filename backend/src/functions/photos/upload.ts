import { APIGatewayProxyHandler, APIGatewayProxyEvent } from 'aws-lambda';
import { S3Client, PutObjectCommand } from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { LambdaClient, InvokeCommand } from '@aws-sdk/client-lambda';
import { z } from 'zod';
import { v4 as uuidv4 } from 'uuid';
import { db } from '../../db';
import { logger } from '../../utils/logger';
import { successResponse, errorResponse, validationErrorResponse, unauthorizedResponse, notFoundResponse, forbiddenResponse } from '../../utils/response';
import { validateInput } from '../../middleware/validator';
import { authenticateRequest } from '../../middleware/auth';
import { config } from '../../utils/config';
import { Project } from '../../types';

const s3Client = new S3Client({ region: config.aws.region });
const lambdaClient = new LambdaClient({ region: config.aws.region });

const uploadSchema = z.object({
  projectId: z.string().uuid('Invalid project ID'),
  checklistId: z.string().uuid('Invalid checklist ID').optional().nullable(),
  fileName: z.string().min(1, 'File name is required'),
  fileType: z.string().min(1, 'File type is required'),
  imageData: z.string().min(1, 'Image data is required'), // base64 encoded image
  caption: z.string().optional().nullable(),
});

type UploadInput = z.infer<typeof uploadSchema>;

export const handler: APIGatewayProxyHandler = async (
  event: APIGatewayProxyEvent
) => {
  try {
    logger.setContext({ requestId: event.requestContext.requestId });
    logger.info('Photo upload request received');

    // Authenticate request
    let user;
    try {
      user = authenticateRequest(event);
    } catch (error) {
      return unauthorizedResponse();
    }

    logger.setContext({ userId: user.userId });

    // Parse and validate input
    const body = JSON.parse(event.body || '{}');
    const validation = validateInput(uploadSchema, body);

    if (!validation.success) {
      return validationErrorResponse(validation.errors);
    }

    const { projectId, checklistId, fileName, fileType, imageData, caption } = validation.data;

    // Verify project exists and user has access
    const projectResult = await db.query<Project>(
      'SELECT * FROM projects WHERE LOWER(id::text) = LOWER($1) AND deleted_at IS NULL',
      [projectId]
    );

    if (projectResult.rows.length === 0) {
      return notFoundResponse('Project');
    }

    const project = projectResult.rows[0];

    // Check access permissions
    if (user.role !== 'admin') {
      if (
        user.role === 'contractor' && project.contractor_id !== user.userId ||
        user.role === 'client' && project.client_id !== user.userId
      ) {
        return forbiddenResponse('You do not have access to this project');
      }
    }

    // Verify checklist if provided
    if (checklistId) {
      const checklistResult = await db.query(
        'SELECT * FROM checklists WHERE LOWER(id::text) = LOWER($1) AND LOWER(project_id::text) = LOWER($2) AND deleted_at IS NULL',
        [checklistId, projectId]
      );

      if (checklistResult.rows.length === 0) {
        return notFoundResponse('Checklist');
      }
    }

    // Decode base64 image data
    let imageBuffer: Buffer;
    try {
      const base64Data = imageData.replace(/^data:image\/\w+;base64,/, '');
      imageBuffer = Buffer.from(base64Data, 'base64');
    } catch (error) {
      logger.error('Failed to decode base64 image', error);
      return errorResponse('Invalid image data', 400, 'INVALID_IMAGE_DATA');
    }

    // Generate unique identifiers and S3 key
    const photoId = uuidv4();
    const timestamp = Date.now();
    const sanitizedFileName = fileName.replace(/[^a-zA-Z0-9.-]/g, '_');
    const s3Key = `photos/${projectId}/original/${timestamp}-${sanitizedFileName}`;

    // Upload to S3
    const uploadCommand = new PutObjectCommand({
      Bucket: config.aws.s3Bucket,
      Key: s3Key,
      Body: imageBuffer,
      ContentType: fileType,
      Metadata: {
        projectId,
        checklistId: checklistId || '',
        userId: user.userId,
        caption: caption || '',
        photoId,
      },
    });

    await s3Client.send(uploadCommand);

    const originalUrl = `https://${config.aws.s3Bucket}.s3.${config.aws.region}.amazonaws.com/${s3Key}`;
    logger.info('Image uploaded to S3', { photoId, url: originalUrl });

    // Create photo record in database
    await db.query(
      `INSERT INTO photos (
        id, project_id, checklist_id, uploaded_by, s3_key, s3_bucket, url,
        caption, tags, created_at, updated_at
      ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)`,
      [
        photoId,
        projectId,
        checklistId || null,
        user.userId,
        s3Key,
        config.aws.s3Bucket,
        originalUrl,
        caption || null,
        [],
      ]
    );

    logger.info('Photo record created', { photoId });

    return successResponse({
      photoId,
      originalUrl,
      s3Key,
    });
  } catch (error) {
    logger.error('Photo upload error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

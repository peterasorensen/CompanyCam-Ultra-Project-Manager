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
  fileName: z.string().min(1, 'File name is required'),
  fileType: z.string().min(1, 'File type is required'),
  caption: z.string().optional(),
  autoAnalyze: z.boolean().optional().default(true), // Auto-trigger AI analysis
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

    const { projectId, fileName, fileType, caption, autoAnalyze } = validation.data;

    // Verify project exists and user has access
    const projectResult = await db.query<Project>(
      'SELECT * FROM projects WHERE id = $1 AND deleted_at IS NULL',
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

    // Generate unique file key
    const photoId = uuidv4();
    const fileExtension = fileName.split('.').pop();
    const s3Key = `projects/${projectId}/photos/${photoId}.${fileExtension}`;

    // Generate presigned URL for upload
    const command = new PutObjectCommand({
      Bucket: config.aws.s3Bucket,
      Key: s3Key,
      ContentType: fileType,
      Metadata: {
        projectId,
        userId: user.userId,
        caption: caption || '',
      },
    });

    const presignedUrl = await getSignedUrl(s3Client, command, {
      expiresIn: config.aws.s3PresignedUrlExpiry,
    });

    // Create photo record in database
    const photoUrl = `https://${config.aws.s3Bucket}.s3.${config.aws.region}.amazonaws.com/${s3Key}`;

    const insertResult = await db.query(
      `INSERT INTO photos (
        id, project_id, user_id, url, caption, ai_tags, metadata,
        captured_at, created_at, updated_at
      ) VALUES ($1, $2, $3, $4, $5, $6, $7, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
      RETURNING *`,
      [
        photoId,
        projectId,
        user.userId,
        photoUrl,
        caption || null,
        JSON.stringify([]),
        JSON.stringify({ originalFileName: fileName }),
      ]
    );

    logger.info('Photo upload URL generated', { photoId, projectId });

    // Optionally trigger AI analysis asynchronously
    if (autoAnalyze && process.env.ROBOFLOW_API_KEY) {
      try {
        const analyzeFunctionName = `${process.env.ENVIRONMENT}-photos-analyze`;

        logger.info('Triggering async AI analysis', { photoId, functionName: analyzeFunctionName });

        // Invoke analyze function asynchronously (fire and forget)
        const invokeCommand = new InvokeCommand({
          FunctionName: analyzeFunctionName,
          InvocationType: 'Event', // Async invocation
          Payload: JSON.stringify({
            body: JSON.stringify({ photoId }),
            requestContext: event.requestContext,
            headers: event.headers,
          }),
        });

        await lambdaClient.send(invokeCommand);
        logger.info('AI analysis triggered successfully', { photoId });
      } catch (error) {
        // Don't fail the upload if AI analysis trigger fails
        logger.error('Failed to trigger AI analysis', { error, photoId });
      }
    }

    return successResponse({
      photoId,
      uploadUrl: presignedUrl,
      photoUrl,
      expiresIn: config.aws.s3PresignedUrlExpiry,
      aiAnalysisQueued: autoAnalyze && !!process.env.ROBOFLOW_API_KEY,
    });
  } catch (error) {
    logger.error('Photo upload error', error);
    return errorResponse('Internal server error', 500, 'INTERNAL_ERROR');
  } finally {
    logger.clearContext();
  }
};

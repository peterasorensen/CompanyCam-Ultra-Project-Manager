import { S3Client, GetObjectCommand, DeleteObjectCommand } from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { config } from './config';
import { logger } from './logger';

const s3Client = new S3Client({ region: config.aws.region });

export async function generateDownloadUrl(
  key: string,
  expiresIn: number = 3600
): Promise<string> {
  try {
    const command = new GetObjectCommand({
      Bucket: config.aws.s3Bucket,
      Key: key,
    });

    const url = await getSignedUrl(s3Client, command, { expiresIn });
    logger.debug('Generated download URL', { key });
    return url;
  } catch (error) {
    logger.error('Failed to generate download URL', { key, error });
    throw error;
  }
}

export async function deleteFromS3(key: string): Promise<void> {
  try {
    const command = new DeleteObjectCommand({
      Bucket: config.aws.s3Bucket,
      Key: key,
    });

    await s3Client.send(command);
    logger.info('Deleted object from S3', { key });
  } catch (error) {
    logger.error('Failed to delete from S3', { key, error });
    throw error;
  }
}

export function extractS3Key(url: string): string | null {
  try {
    const urlObj = new URL(url);
    const pathParts = urlObj.pathname.split('/');
    return pathParts.slice(1).join('/'); // Remove leading slash
  } catch (error) {
    logger.error('Failed to extract S3 key from URL', { url, error });
    return null;
  }
}

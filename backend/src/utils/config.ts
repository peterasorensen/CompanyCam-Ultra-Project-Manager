export const config = {
  database: {
    host: process.env.DB_HOST || 'localhost',
    port: parseInt(process.env.DB_PORT || '5432'),
    database: process.env.DB_NAME || 'companycam',
    user: process.env.DB_USER || 'dbadmin',
    password: process.env.DB_PASSWORD || '',
    ssl: {
      rejectUnauthorized: false, // RDS uses self-signed certs
    },
    max: parseInt(process.env.DB_POOL_MAX || '10'),
    idleTimeoutMillis: parseInt(process.env.DB_IDLE_TIMEOUT || '30000'),
  },
  databaseSecretArn: process.env.DATABASE_SECRET_ARN,
  jwt: {
    secret: process.env.JWT_SECRET || 'your-secret-key-change-in-production',
    accessTokenExpiry: process.env.JWT_ACCESS_EXPIRY || '15m',
    refreshTokenExpiry: process.env.JWT_REFRESH_EXPIRY || '7d',
  },
  aws: {
    region: process.env.AWS_REGION || 'us-east-1',
    s3Bucket: process.env.PHOTOS_BUCKET || process.env.S3_BUCKET || 'companycam-photos',
    s3PresignedUrlExpiry: parseInt(process.env.S3_PRESIGNED_EXPIRY || '3600'),
  },
  bcrypt: {
    saltRounds: parseInt(process.env.BCRYPT_SALT_ROUNDS || '10'),
  },
  pagination: {
    defaultLimit: 20,
    maxLimit: 100,
  },
};

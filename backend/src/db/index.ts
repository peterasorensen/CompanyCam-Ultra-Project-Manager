import { Pool, PoolClient, QueryResult } from 'pg';
import { SecretsManagerClient, GetSecretValueCommand } from '@aws-sdk/client-secrets-manager';
import { config } from '../utils/config';
import { logger } from '../utils/logger';

class Database {
  private pool: Pool;
  private static instance: Database;
  private initialized: Promise<void>;

  private constructor() {
    // Initialize database config asynchronously
    this.initialized = this.initializePool();
  }

  private async initializePool() {
    const dbConfig = { ...config.database };

    // Fetch credentials from Secrets Manager if ARN is provided
    if (config.databaseSecretArn && !dbConfig.password) {
      try {
        const client = new SecretsManagerClient({ region: process.env.AWS_REGION || 'us-east-1' });
        const response = await client.send(
          new GetSecretValueCommand({ SecretId: config.databaseSecretArn })
        );

        if (response.SecretString) {
          const secret = JSON.parse(response.SecretString);
          dbConfig.user = secret.username || dbConfig.user;
          dbConfig.password = secret.password || dbConfig.password;
          logger.info('Database credentials loaded from Secrets Manager');
        }
      } catch (error) {
        logger.error('Failed to load database credentials from Secrets Manager', error);
        throw error;
      }
    }

    this.pool = new Pool(dbConfig);

    this.pool.on('error', (err) => {
      logger.error('Unexpected database pool error', err);
    });

    this.pool.on('connect', () => {
      logger.info('New database connection established');
    });
  }

  public static getInstance(): Database {
    if (!Database.instance) {
      Database.instance = new Database();
    }
    return Database.instance;
  }

  public async query<T = any>(
    text: string,
    params?: any[]
  ): Promise<QueryResult<T>> {
    await this.initialized; // Wait for pool initialization
    const start = Date.now();
    try {
      const result = await this.pool.query<T>(text, params);
      const duration = Date.now() - start;
      logger.debug('Executed query', {
        text,
        duration,
        rows: result.rowCount,
      });
      return result;
    } catch (error) {
      logger.error('Database query error', { text, error });
      throw error;
    }
  }

  public async getClient(): Promise<PoolClient> {
    await this.initialized; // Wait for pool initialization
    try {
      return await this.pool.connect();
    } catch (error) {
      logger.error('Failed to get database client', error);
      throw error;
    }
  }

  public async transaction<T>(
    callback: (client: PoolClient) => Promise<T>
  ): Promise<T> {
    const client = await this.getClient();
    try {
      await client.query('BEGIN');
      const result = await callback(client);
      await client.query('COMMIT');
      return result;
    } catch (error) {
      await client.query('ROLLBACK');
      logger.error('Transaction rolled back', error);
      throw error;
    } finally {
      client.release();
    }
  }

  public async close(): Promise<void> {
    await this.pool.end();
    logger.info('Database pool closed');
  }
}

export const db = Database.getInstance();

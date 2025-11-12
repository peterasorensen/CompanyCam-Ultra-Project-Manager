/**
 * Database Connection Pool Management
 * Handles PostgreSQL connection pooling with retry logic and health monitoring
 */

import { Pool, PoolClient, PoolConfig, QueryResult } from 'pg';

interface DatabaseConfig extends PoolConfig {
  host: string;
  port: number;
  database: string;
  user: string;
  password: string;
  max?: number;
  idleTimeoutMillis?: number;
  connectionTimeoutMillis?: number;
  ssl?: boolean | { rejectUnauthorized: boolean };
}

interface HealthCheckResult {
  healthy: boolean;
  latencyMs?: number;
  error?: string;
  timestamp: Date;
}

class DatabaseConnection {
  private pool: Pool | null = null;
  private config: DatabaseConfig;
  private isShuttingDown: boolean = false;

  constructor(config?: DatabaseConfig) {
    this.config = config || this.getConfigFromEnv();
  }

  /**
   * Load database configuration from environment variables
   */
  private getConfigFromEnv(): DatabaseConfig {
    return {
      host: process.env.DB_HOST || 'localhost',
      port: parseInt(process.env.DB_PORT || '5432', 10),
      database: process.env.DB_NAME || 'companycam_db',
      user: process.env.DB_USER || 'postgres',
      password: process.env.DB_PASSWORD || '',
      max: parseInt(process.env.DB_POOL_MAX || '20', 10),
      idleTimeoutMillis: parseInt(process.env.DB_IDLE_TIMEOUT || '30000', 10),
      connectionTimeoutMillis: parseInt(process.env.DB_CONNECTION_TIMEOUT || '10000', 10),
      ssl: process.env.DB_SSL === 'true' ? { rejectUnauthorized: false } : false,
    };
  }

  /**
   * Initialize the connection pool
   */
  async connect(): Promise<Pool> {
    if (this.pool) {
      return this.pool;
    }

    this.pool = new Pool(this.config);

    // Handle pool errors
    this.pool.on('error', (err) => {
      console.error('Unexpected database pool error:', err);
      if (!this.isShuttingDown) {
        // Attempt to reconnect
        this.reconnect();
      }
    });

    // Handle client connection errors
    this.pool.on('connect', () => {
      console.log('New database client connected to pool');
    });

    this.pool.on('remove', () => {
      console.log('Database client removed from pool');
    });

    // Test the connection
    try {
      const client = await this.pool.connect();
      console.log('Database connection pool initialized successfully');
      client.release();
    } catch (error) {
      console.error('Failed to initialize database connection:', error);
      throw error;
    }

    return this.pool;
  }

  /**
   * Get the connection pool instance
   */
  getPool(): Pool {
    if (!this.pool) {
      throw new Error('Database pool not initialized. Call connect() first.');
    }
    return this.pool;
  }

  /**
   * Execute a query with automatic connection management
   */
  async query<T = any>(text: string, params?: any[]): Promise<QueryResult<T>> {
    const pool = this.getPool();

    try {
      const result = await pool.query<T>(text, params);
      return result;
    } catch (error) {
      console.error('Database query error:', error);
      console.error('Query:', text);
      console.error('Params:', params);
      throw error;
    }
  }

  /**
   * Get a client from the pool for transaction management
   */
  async getClient(): Promise<PoolClient> {
    const pool = this.getPool();
    return await pool.connect();
  }

  /**
   * Execute a transaction with automatic rollback on error
   */
  async transaction<T>(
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
      console.error('Transaction error, rolled back:', error);
      throw error;
    } finally {
      client.release();
    }
  }

  /**
   * Perform a database health check
   */
  async healthCheck(): Promise<HealthCheckResult> {
    const startTime = Date.now();

    try {
      const result = await this.query('SELECT 1 as health_check');
      const latencyMs = Date.now() - startTime;

      return {
        healthy: result.rows.length > 0,
        latencyMs,
        timestamp: new Date(),
      };
    } catch (error) {
      return {
        healthy: false,
        error: error instanceof Error ? error.message : 'Unknown error',
        timestamp: new Date(),
      };
    }
  }

  /**
   * Get connection pool statistics
   */
  getPoolStats() {
    if (!this.pool) {
      return null;
    }

    return {
      totalCount: this.pool.totalCount,
      idleCount: this.pool.idleCount,
      waitingCount: this.pool.waitingCount,
    };
  }

  /**
   * Attempt to reconnect to the database
   */
  private async reconnect(): Promise<void> {
    console.log('Attempting to reconnect to database...');

    try {
      await this.disconnect();
      await this.connect();
      console.log('Database reconnection successful');
    } catch (error) {
      console.error('Database reconnection failed:', error);
      // Implement exponential backoff retry logic here if needed
    }
  }

  /**
   * Gracefully shutdown the connection pool
   */
  async disconnect(): Promise<void> {
    if (!this.pool) {
      return;
    }

    this.isShuttingDown = true;

    try {
      await this.pool.end();
      console.log('Database connection pool closed');
      this.pool = null;
    } catch (error) {
      console.error('Error closing database pool:', error);
      throw error;
    } finally {
      this.isShuttingDown = false;
    }
  }
}

// Singleton instance
let dbInstance: DatabaseConnection | null = null;

/**
 * Get or create the database connection instance
 */
export function getDatabase(config?: DatabaseConfig): DatabaseConnection {
  if (!dbInstance) {
    dbInstance = new DatabaseConnection(config);
  }
  return dbInstance;
}

/**
 * Initialize and connect to the database
 */
export async function initializeDatabase(config?: DatabaseConfig): Promise<Pool> {
  const db = getDatabase(config);
  return await db.connect();
}

/**
 * Close the database connection
 */
export async function closeDatabase(): Promise<void> {
  if (dbInstance) {
    await dbInstance.disconnect();
    dbInstance = null;
  }
}

// Export the class for direct instantiation if needed
export { DatabaseConnection };
export type { DatabaseConfig, HealthCheckResult };

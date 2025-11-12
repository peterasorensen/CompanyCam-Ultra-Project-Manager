/**
 * Database Health Check Utility
 * Provides detailed health monitoring for database connections
 */

import { getDatabase } from './connection';

export interface DetailedHealthCheck {
  status: 'healthy' | 'degraded' | 'unhealthy';
  checks: {
    connection: HealthCheckItem;
    queryLatency: HealthCheckItem;
    poolStats: HealthCheckItem;
    tableCount: HealthCheckItem;
  };
  timestamp: Date;
  uptime?: number;
}

interface HealthCheckItem {
  status: 'pass' | 'warn' | 'fail';
  value?: any;
  message?: string;
}

/**
 * Perform a comprehensive health check
 */
export async function performHealthCheck(): Promise<DetailedHealthCheck> {
  const startTime = Date.now();
  const checks: DetailedHealthCheck['checks'] = {
    connection: { status: 'fail' },
    queryLatency: { status: 'fail' },
    poolStats: { status: 'fail' },
    tableCount: { status: 'fail' },
  };

  try {
    const db = getDatabase();

    // 1. Connection check
    try {
      const pool = db.getPool();
      checks.connection = {
        status: 'pass',
        message: 'Database connection pool initialized',
      };
    } catch (error) {
      checks.connection = {
        status: 'fail',
        message: error instanceof Error ? error.message : 'Connection failed',
      };
    }

    // 2. Query latency check
    try {
      const queryStart = Date.now();
      await db.query('SELECT 1 as health');
      const latency = Date.now() - queryStart;

      checks.queryLatency = {
        status: latency < 100 ? 'pass' : latency < 500 ? 'warn' : 'fail',
        value: `${latency}ms`,
        message: `Query executed in ${latency}ms`,
      };
    } catch (error) {
      checks.queryLatency = {
        status: 'fail',
        message: error instanceof Error ? error.message : 'Query failed',
      };
    }

    // 3. Pool statistics check
    try {
      const poolStats = db.getPoolStats();
      if (poolStats) {
        const utilizationPercent = (poolStats.totalCount / 20) * 100; // Assuming max 20

        checks.poolStats = {
          status: utilizationPercent < 80 ? 'pass' : utilizationPercent < 95 ? 'warn' : 'fail',
          value: poolStats,
          message: `Pool: ${poolStats.totalCount} total, ${poolStats.idleCount} idle, ${poolStats.waitingCount} waiting`,
        };
      }
    } catch (error) {
      checks.poolStats = {
        status: 'fail',
        message: error instanceof Error ? error.message : 'Pool stats unavailable',
      };
    }

    // 4. Table count check (verify migrations ran)
    try {
      const result = await db.query(`
        SELECT COUNT(*) as count
        FROM information_schema.tables
        WHERE table_schema = 'public'
        AND table_type = 'BASE TABLE'
      `);

      const tableCount = parseInt(result.rows[0].count, 10);

      checks.tableCount = {
        status: tableCount >= 10 ? 'pass' : tableCount > 0 ? 'warn' : 'fail',
        value: tableCount,
        message: `${tableCount} tables found`,
      };
    } catch (error) {
      checks.tableCount = {
        status: 'fail',
        message: error instanceof Error ? error.message : 'Table count failed',
      };
    }
  } catch (error) {
    console.error('Health check error:', error);
  }

  // Determine overall status
  const failCount = Object.values(checks).filter((c) => c.status === 'fail').length;
  const warnCount = Object.values(checks).filter((c) => c.status === 'warn').length;

  let status: 'healthy' | 'degraded' | 'unhealthy';
  if (failCount > 0) {
    status = 'unhealthy';
  } else if (warnCount > 0) {
    status = 'degraded';
  } else {
    status = 'healthy';
  }

  return {
    status,
    checks,
    timestamp: new Date(),
    uptime: Date.now() - startTime,
  };
}

/**
 * Simple health check for quick status
 */
export async function quickHealthCheck(): Promise<boolean> {
  try {
    const db = getDatabase();
    const result = await db.healthCheck();
    return result.healthy;
  } catch (error) {
    return false;
  }
}

/**
 * Get database version information
 */
export async function getDatabaseVersion(): Promise<{
  version: string;
  postgresVersion: string;
}> {
  const db = getDatabase();

  // Get PostgreSQL version
  const pgVersionResult = await db.query('SHOW server_version');
  const postgresVersion = pgVersionResult.rows[0].server_version;

  // Get schema version from migrations table
  let version = 'unknown';
  try {
    const migrationResult = await db.query(`
      SELECT version
      FROM schema_migrations
      ORDER BY applied_at DESC
      LIMIT 1
    `);

    if (migrationResult.rows.length > 0) {
      version = migrationResult.rows[0].version;
    }
  } catch (error) {
    // schema_migrations table doesn't exist yet
    version = 'no migrations applied';
  }

  return {
    version,
    postgresVersion,
  };
}

/**
 * Get database statistics
 */
export async function getDatabaseStats(): Promise<{
  users: number;
  projects: number;
  photos: number;
  checklists: number;
  templates: number;
}> {
  const db = getDatabase();

  const stats = await db.transaction(async (client) => {
    const results = await Promise.all([
      client.query('SELECT COUNT(*) as count FROM users'),
      client.query('SELECT COUNT(*) as count FROM projects WHERE deleted_at IS NULL'),
      client.query('SELECT COUNT(*) as count FROM photos WHERE deleted_at IS NULL'),
      client.query('SELECT COUNT(*) as count FROM checklists WHERE deleted_at IS NULL'),
      client.query('SELECT COUNT(*) as count FROM industry_templates'),
    ]);

    return {
      users: parseInt(results[0].rows[0].count, 10),
      projects: parseInt(results[1].rows[0].count, 10),
      photos: parseInt(results[2].rows[0].count, 10),
      checklists: parseInt(results[3].rows[0].count, 10),
      templates: parseInt(results[4].rows[0].count, 10),
    };
  });

  return stats;
}

/**
 * CLI tool for running health checks
 */
export async function runHealthCheckCLI(): Promise<void> {
  console.log('CompanyCam Database Health Check');
  console.log('=================================\n');

  try {
    // Perform health check
    const health = await performHealthCheck();

    // Display results
    console.log(`Status: ${health.status.toUpperCase()}`);
    console.log(`Timestamp: ${health.timestamp.toISOString()}`);
    console.log(`Check Duration: ${health.uptime}ms\n`);

    console.log('Individual Checks:');
    console.log('------------------');

    for (const [name, check] of Object.entries(health.checks)) {
      const icon = check.status === 'pass' ? '✓' : check.status === 'warn' ? '⚠' : '✗';
      console.log(`${icon} ${name}: ${check.status.toUpperCase()}`);
      if (check.message) {
        console.log(`  ${check.message}`);
      }
      if (check.value && typeof check.value === 'object') {
        console.log(`  ${JSON.stringify(check.value)}`);
      }
    }

    console.log('');

    // Get version info
    try {
      const versionInfo = await getDatabaseVersion();
      console.log('Version Information:');
      console.log('-------------------');
      console.log(`PostgreSQL: ${versionInfo.postgresVersion}`);
      console.log(`Schema Version: ${versionInfo.version}`);
      console.log('');
    } catch (error) {
      console.log('Version information unavailable\n');
    }

    // Get stats
    try {
      const stats = await getDatabaseStats();
      console.log('Database Statistics:');
      console.log('-------------------');
      console.log(`Users: ${stats.users}`);
      console.log(`Projects: ${stats.projects}`);
      console.log(`Photos: ${stats.photos}`);
      console.log(`Checklists: ${stats.checklists}`);
      console.log(`Templates: ${stats.templates}`);
      console.log('');
    } catch (error) {
      console.log('Statistics unavailable\n');
    }

    // Exit with appropriate code
    if (health.status === 'unhealthy') {
      process.exit(1);
    } else if (health.status === 'degraded') {
      process.exit(0);
    } else {
      process.exit(0);
    }
  } catch (error) {
    console.error('Health check failed:', error);
    process.exit(1);
  }
}

// Run CLI if executed directly
if (require.main === module) {
  runHealthCheckCLI();
}

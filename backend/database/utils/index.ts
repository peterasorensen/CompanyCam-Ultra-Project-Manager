/**
 * Database Utilities Index
 * Exports all database utilities for easy importing
 */

// Connection management
export {
  getDatabase,
  initializeDatabase,
  closeDatabase,
  DatabaseConnection,
} from './connection';
export type { DatabaseConfig, HealthCheckResult } from './connection';

// Query helpers
export {
  QueryBuilder,
  qb,
  paginate,
  insert,
  bulkInsert,
  update,
  softDelete,
  hardDelete,
  findOne,
  findMany,
  exists,
  count,
  sql,
  upsert,
  withTransaction,
} from './query-helpers';
export type { PaginationOptions, PaginatedResult } from './query-helpers';

// Health check
export {
  performHealthCheck,
  quickHealthCheck,
  getDatabaseVersion,
  getDatabaseStats,
  runHealthCheckCLI,
} from './health-check';
export type { DetailedHealthCheck } from './health-check';

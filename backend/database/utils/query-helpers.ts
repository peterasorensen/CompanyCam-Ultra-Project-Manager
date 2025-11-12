/**
 * Database Query Helpers and Utilities
 * Provides common query patterns, builders, and utilities for database operations
 */

import { PoolClient, QueryResult } from 'pg';
import { getDatabase } from './connection';

/**
 * Query builder for common SELECT operations
 */
export class QueryBuilder {
  private tableName: string;
  private selectFields: string[] = ['*'];
  private whereConditions: string[] = [];
  private orderByFields: string[] = [];
  private limitValue?: number;
  private offsetValue?: number;
  private params: any[] = [];
  private paramCounter: number = 1;

  constructor(tableName: string) {
    this.tableName = tableName;
  }

  select(...fields: string[]): this {
    this.selectFields = fields;
    return this;
  }

  where(condition: string, value?: any): this {
    if (value !== undefined) {
      this.whereConditions.push(`${condition} $${this.paramCounter}`);
      this.params.push(value);
      this.paramCounter++;
    } else {
      this.whereConditions.push(condition);
    }
    return this;
  }

  whereIn(field: string, values: any[]): this {
    if (values.length > 0) {
      const placeholders = values.map(() => `$${this.paramCounter++}`).join(', ');
      this.whereConditions.push(`${field} IN (${placeholders})`);
      this.params.push(...values);
    }
    return this;
  }

  orderBy(field: string, direction: 'ASC' | 'DESC' = 'ASC'): this {
    this.orderByFields.push(`${field} ${direction}`);
    return this;
  }

  limit(value: number): this {
    this.limitValue = value;
    return this;
  }

  offset(value: number): this {
    this.offsetValue = value;
    return this;
  }

  build(): { text: string; values: any[] } {
    let query = `SELECT ${this.selectFields.join(', ')} FROM ${this.tableName}`;

    if (this.whereConditions.length > 0) {
      query += ` WHERE ${this.whereConditions.join(' AND ')}`;
    }

    if (this.orderByFields.length > 0) {
      query += ` ORDER BY ${this.orderByFields.join(', ')}`;
    }

    if (this.limitValue !== undefined) {
      query += ` LIMIT ${this.limitValue}`;
    }

    if (this.offsetValue !== undefined) {
      query += ` OFFSET ${this.offsetValue}`;
    }

    return { text: query, values: this.params };
  }

  async execute<T = any>(): Promise<QueryResult<T>> {
    const { text, values } = this.build();
    const db = getDatabase();
    return await db.query<T>(text, values);
  }
}

/**
 * Pagination helper
 */
export interface PaginationOptions {
  page: number;
  limit: number;
}

export interface PaginatedResult<T> {
  data: T[];
  pagination: {
    page: number;
    limit: number;
    total: number;
    totalPages: number;
    hasNext: boolean;
    hasPrev: boolean;
  };
}

export async function paginate<T = any>(
  query: string,
  params: any[],
  options: PaginationOptions
): Promise<PaginatedResult<T>> {
  const { page, limit } = options;
  const offset = (page - 1) * limit;

  // Count query
  const countQuery = `SELECT COUNT(*) FROM (${query}) as count_query`;
  const countResult = await getDatabase().query(countQuery, params);
  const total = parseInt(countResult.rows[0].count, 10);

  // Data query with pagination
  const paginatedQuery = `${query} LIMIT $${params.length + 1} OFFSET $${params.length + 2}`;
  const dataResult = await getDatabase().query<T>(paginatedQuery, [...params, limit, offset]);

  const totalPages = Math.ceil(total / limit);

  return {
    data: dataResult.rows,
    pagination: {
      page,
      limit,
      total,
      totalPages,
      hasNext: page < totalPages,
      hasPrev: page > 1,
    },
  };
}

/**
 * Insert helper with returning
 */
export async function insert<T = any>(
  tableName: string,
  data: Record<string, any>,
  returningFields: string[] = ['*']
): Promise<T> {
  const fields = Object.keys(data);
  const values = Object.values(data);
  const placeholders = values.map((_, i) => `$${i + 1}`).join(', ');

  const query = `
    INSERT INTO ${tableName} (${fields.join(', ')})
    VALUES (${placeholders})
    RETURNING ${returningFields.join(', ')}
  `;

  const result = await getDatabase().query<T>(query, values);
  return result.rows[0];
}

/**
 * Bulk insert helper
 */
export async function bulkInsert<T = any>(
  tableName: string,
  records: Record<string, any>[],
  returningFields: string[] = ['*']
): Promise<T[]> {
  if (records.length === 0) {
    return [];
  }

  const fields = Object.keys(records[0]);
  const values: any[] = [];
  const valuePlaceholders: string[] = [];

  let paramCounter = 1;
  records.forEach((record) => {
    const recordPlaceholders = fields.map(() => `$${paramCounter++}`);
    valuePlaceholders.push(`(${recordPlaceholders.join(', ')})`);
    values.push(...Object.values(record));
  });

  const query = `
    INSERT INTO ${tableName} (${fields.join(', ')})
    VALUES ${valuePlaceholders.join(', ')}
    RETURNING ${returningFields.join(', ')}
  `;

  const result = await getDatabase().query<T>(query, values);
  return result.rows;
}

/**
 * Update helper with returning
 */
export async function update<T = any>(
  tableName: string,
  data: Record<string, any>,
  whereClause: string,
  whereParams: any[],
  returningFields: string[] = ['*']
): Promise<T | null> {
  const fields = Object.keys(data);
  const values = Object.values(data);

  const setClause = fields.map((field, i) => `${field} = $${i + 1}`).join(', ');
  const whereParamOffset = values.length;
  const adjustedWhereClause = whereClause.replace(
    /\$(\d+)/g,
    (_, num) => `$${parseInt(num) + whereParamOffset}`
  );

  const query = `
    UPDATE ${tableName}
    SET ${setClause}
    WHERE ${adjustedWhereClause}
    RETURNING ${returningFields.join(', ')}
  `;

  const result = await getDatabase().query<T>(query, [...values, ...whereParams]);
  return result.rows[0] || null;
}

/**
 * Soft delete helper (sets deleted_at timestamp)
 */
export async function softDelete<T = any>(
  tableName: string,
  whereClause: string,
  whereParams: any[],
  returningFields: string[] = ['id']
): Promise<T | null> {
  const query = `
    UPDATE ${tableName}
    SET deleted_at = CURRENT_TIMESTAMP
    WHERE ${whereClause} AND deleted_at IS NULL
    RETURNING ${returningFields.join(', ')}
  `;

  const result = await getDatabase().query<T>(query, whereParams);
  return result.rows[0] || null;
}

/**
 * Hard delete helper
 */
export async function hardDelete<T = any>(
  tableName: string,
  whereClause: string,
  whereParams: any[],
  returningFields: string[] = ['id']
): Promise<T | null> {
  const query = `
    DELETE FROM ${tableName}
    WHERE ${whereClause}
    RETURNING ${returningFields.join(', ')}
  `;

  const result = await getDatabase().query<T>(query, whereParams);
  return result.rows[0] || null;
}

/**
 * Find one record
 */
export async function findOne<T = any>(
  tableName: string,
  whereClause: string,
  whereParams: any[],
  fields: string[] = ['*']
): Promise<T | null> {
  const query = `
    SELECT ${fields.join(', ')}
    FROM ${tableName}
    WHERE ${whereClause}
    LIMIT 1
  `;

  const result = await getDatabase().query<T>(query, whereParams);
  return result.rows[0] || null;
}

/**
 * Find many records
 */
export async function findMany<T = any>(
  tableName: string,
  whereClause?: string,
  whereParams?: any[],
  fields: string[] = ['*'],
  orderBy?: string
): Promise<T[]> {
  let query = `SELECT ${fields.join(', ')} FROM ${tableName}`;

  if (whereClause) {
    query += ` WHERE ${whereClause}`;
  }

  if (orderBy) {
    query += ` ORDER BY ${orderBy}`;
  }

  const result = await getDatabase().query<T>(query, whereParams || []);
  return result.rows;
}

/**
 * Check if record exists
 */
export async function exists(
  tableName: string,
  whereClause: string,
  whereParams: any[]
): Promise<boolean> {
  const query = `SELECT EXISTS(SELECT 1 FROM ${tableName} WHERE ${whereClause}) as exists`;
  const result = await getDatabase().query(query, whereParams);
  return result.rows[0].exists;
}

/**
 * Count records
 */
export async function count(
  tableName: string,
  whereClause?: string,
  whereParams?: any[]
): Promise<number> {
  let query = `SELECT COUNT(*) as count FROM ${tableName}`;

  if (whereClause) {
    query += ` WHERE ${whereClause}`;
  }

  const result = await getDatabase().query(query, whereParams || []);
  return parseInt(result.rows[0].count, 10);
}

/**
 * Execute raw SQL with named parameters
 * Example: sql('SELECT * FROM users WHERE email = :email', { email: 'test@example.com' })
 */
export async function sql<T = any>(
  query: string,
  namedParams?: Record<string, any>
): Promise<QueryResult<T>> {
  if (!namedParams) {
    return await getDatabase().query<T>(query);
  }

  // Convert named parameters to positional parameters
  const params: any[] = [];
  let paramIndex = 1;
  const paramMap = new Map<string, number>();

  const processedQuery = query.replace(/:(\w+)/g, (match, paramName) => {
    if (!paramMap.has(paramName)) {
      paramMap.set(paramName, paramIndex++);
      params.push(namedParams[paramName]);
    }
    return `$${paramMap.get(paramName)}`;
  });

  return await getDatabase().query<T>(processedQuery, params);
}

/**
 * Upsert helper (INSERT ... ON CONFLICT)
 */
export async function upsert<T = any>(
  tableName: string,
  data: Record<string, any>,
  conflictColumns: string[],
  updateFields?: string[],
  returningFields: string[] = ['*']
): Promise<T> {
  const fields = Object.keys(data);
  const values = Object.values(data);
  const placeholders = values.map((_, i) => `$${i + 1}`).join(', ');

  const updateCols = updateFields || fields.filter((f) => !conflictColumns.includes(f));
  const updateClause = updateCols.map((field) => `${field} = EXCLUDED.${field}`).join(', ');

  const query = `
    INSERT INTO ${tableName} (${fields.join(', ')})
    VALUES (${placeholders})
    ON CONFLICT (${conflictColumns.join(', ')})
    DO UPDATE SET ${updateClause}
    RETURNING ${returningFields.join(', ')}
  `;

  const result = await getDatabase().query<T>(query, values);
  return result.rows[0];
}

/**
 * Transaction helper with automatic commit/rollback
 */
export async function withTransaction<T>(
  callback: (client: PoolClient) => Promise<T>
): Promise<T> {
  const db = getDatabase();
  return await db.transaction(callback);
}

// Export QueryBuilder for chaining
export { QueryBuilder as qb };

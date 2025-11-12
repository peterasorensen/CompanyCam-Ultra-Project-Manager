"""
PostgreSQL database connection and query utilities.
"""
import os
from contextlib import contextmanager
from typing import Any, Dict, Generator, List, Optional, Tuple

import psycopg2
from psycopg2 import pool
from psycopg2.extras import RealDictCursor

from .aws_clients import get_secret
from .logger import get_logger

logger = get_logger(__name__)


class DatabaseConnection:
    """Singleton database connection pool manager."""

    _connection_pool: Optional[pool.SimpleConnectionPool] = None

    @classmethod
    def initialize_pool(cls, min_conn: int = 1, max_conn: int = 10) -> None:
        """
        Initialize database connection pool.

        Args:
            min_conn: Minimum connections in pool
            max_conn: Maximum connections in pool
        """
        if cls._connection_pool is not None:
            logger.info("Database pool already initialized")
            return

        try:
            # Get database credentials from environment or Secrets Manager
            db_secret_name = os.getenv("DB_SECRET_NAME")

            if db_secret_name:
                logger.info(f"Loading DB credentials from Secrets Manager: {db_secret_name}")
                secret = get_secret(db_secret_name)
                host = secret.get("host")
                port = secret.get("port", 5432)
                database = secret.get("database")
                user = secret.get("username")
                password = secret.get("password")
            else:
                logger.info("Loading DB credentials from environment variables")
                host = os.getenv("DB_HOST")
                port = int(os.getenv("DB_PORT", "5432"))
                database = os.getenv("DB_NAME")
                user = os.getenv("DB_USER")
                password = os.getenv("DB_PASSWORD")

            if not all([host, database, user, password]):
                raise ValueError("Missing required database credentials")

            cls._connection_pool = pool.SimpleConnectionPool(
                min_conn,
                max_conn,
                host=host,
                port=port,
                database=database,
                user=user,
                password=password,
                connect_timeout=10,
            )

            logger.info(f"Initialized database connection pool to {host}:{port}/{database}")

        except Exception as e:
            logger.error(f"Failed to initialize database pool: {str(e)}")
            raise

    @classmethod
    def get_connection(cls):
        """
        Get connection from pool.

        Returns:
            Database connection

        Raises:
            Exception: If pool not initialized or connection unavailable
        """
        if cls._connection_pool is None:
            cls.initialize_pool()

        return cls._connection_pool.getconn()

    @classmethod
    def return_connection(cls, conn) -> None:
        """
        Return connection to pool.

        Args:
            conn: Database connection
        """
        if cls._connection_pool is not None:
            cls._connection_pool.putconn(conn)

    @classmethod
    def close_all_connections(cls) -> None:
        """Close all connections in pool."""
        if cls._connection_pool is not None:
            cls._connection_pool.closeall()
            cls._connection_pool = None
            logger.info("Closed all database connections")


@contextmanager
def get_db_connection() -> Generator:
    """
    Context manager for database connections.

    Yields:
        Database connection

    Example:
        with get_db_connection() as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT * FROM users")
    """
    conn = None
    try:
        conn = DatabaseConnection.get_connection()
        yield conn
        conn.commit()
    except Exception as e:
        if conn:
            conn.rollback()
        logger.error(f"Database error: {str(e)}")
        raise
    finally:
        if conn:
            DatabaseConnection.return_connection(conn)


def execute_query(
    query: str,
    params: Optional[Tuple] = None,
    fetch_one: bool = False,
    fetch_all: bool = True,
) -> Optional[List[Dict[str, Any]]]:
    """
    Execute a SELECT query and return results.

    Args:
        query: SQL query
        params: Query parameters
        fetch_one: Return single row
        fetch_all: Return all rows

    Returns:
        Query results as list of dictionaries

    Raises:
        Exception: If query execution fails
    """
    try:
        with get_db_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute(query, params)

                if fetch_one:
                    result = cur.fetchone()
                    return dict(result) if result else None
                elif fetch_all:
                    results = cur.fetchall()
                    return [dict(row) for row in results]
                else:
                    return None

    except Exception as e:
        logger.error(f"Query execution failed: {str(e)}", extra={"query": query})
        raise


def execute_update(
    query: str,
    params: Optional[Tuple] = None,
) -> int:
    """
    Execute an INSERT, UPDATE, or DELETE query.

    Args:
        query: SQL query
        params: Query parameters

    Returns:
        Number of affected rows

    Raises:
        Exception: If query execution fails
    """
    try:
        with get_db_connection() as conn:
            with conn.cursor() as cur:
                cur.execute(query, params)
                affected_rows = cur.rowcount

                logger.info(f"Query affected {affected_rows} rows")
                return affected_rows

    except Exception as e:
        logger.error(f"Update query failed: {str(e)}", extra={"query": query})
        raise


def execute_insert_returning(
    query: str,
    params: Optional[Tuple] = None,
) -> Optional[Dict[str, Any]]:
    """
    Execute an INSERT query with RETURNING clause.

    Args:
        query: SQL query with RETURNING clause
        params: Query parameters

    Returns:
        Inserted row as dictionary

    Raises:
        Exception: If query execution fails
    """
    try:
        with get_db_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute(query, params)
                result = cur.fetchone()

                return dict(result) if result else None

    except Exception as e:
        logger.error(f"Insert query failed: {str(e)}", extra={"query": query})
        raise


def execute_batch(
    query: str,
    params_list: List[Tuple],
) -> int:
    """
    Execute batch INSERT/UPDATE operations.

    Args:
        query: SQL query
        params_list: List of parameter tuples

    Returns:
        Total affected rows

    Raises:
        Exception: If batch execution fails
    """
    try:
        with get_db_connection() as conn:
            with conn.cursor() as cur:
                from psycopg2.extras import execute_batch

                execute_batch(cur, query, params_list)
                affected_rows = cur.rowcount

                logger.info(f"Batch query affected {affected_rows} rows")
                return affected_rows

    except Exception as e:
        logger.error(f"Batch query failed: {str(e)}", extra={"query": query})
        raise


def health_check() -> bool:
    """
    Check database connection health.

    Returns:
        True if database is accessible, False otherwise
    """
    try:
        with get_db_connection() as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT 1")
                cur.fetchone()

        logger.info("Database health check passed")
        return True

    except Exception as e:
        logger.error(f"Database health check failed: {str(e)}")
        return False

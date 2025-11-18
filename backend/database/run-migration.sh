#!/bin/bash

# Database Migration Runner Script
# Usage: ./run-migration.sh <migration_number> [rollback]
#
# Examples:
#   ./run-migration.sh 001              # Run migration 001
#   ./run-migration.sh 001 rollback     # Rollback migration 001

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if migration number is provided
if [ -z "$1" ]; then
    echo -e "${RED}Error: Migration number required${NC}"
    echo "Usage: $0 <migration_number> [rollback]"
    echo "Example: $0 001"
    exit 1
fi

MIGRATION_NUM=$1
ROLLBACK=${2:-""}

# Database connection details (override with environment variables)
DB_HOST=${DB_HOST:-"localhost"}
DB_PORT=${DB_PORT:-"5432"}
DB_NAME=${DB_NAME:-"companycam"}
DB_USER=${DB_USER:-"postgres"}

# Determine which migration file to run
if [ "$ROLLBACK" == "rollback" ]; then
    MIGRATION_FILE="migrations/${MIGRATION_NUM}_*_rollback.sql"
    ACTION="Rolling back"
else
    MIGRATION_FILE="migrations/${MIGRATION_NUM}_*.sql"
    # Exclude rollback files
    MIGRATION_FILE=$(ls migrations/${MIGRATION_NUM}_*.sql | grep -v rollback | head -n 1)
    ACTION="Running"
fi

# Find the migration file
if [ -z "$MIGRATION_FILE" ]; then
    echo -e "${RED}Error: Migration file not found for number ${MIGRATION_NUM}${NC}"
    exit 1
fi

# Get the actual file (in case of wildcard)
if [ "$ROLLBACK" != "rollback" ]; then
    ACTUAL_FILE=$MIGRATION_FILE
else
    ACTUAL_FILE=$(ls migrations/${MIGRATION_NUM}_*_rollback.sql | head -n 1)
fi

echo -e "${YELLOW}${ACTION} migration: ${ACTUAL_FILE}${NC}"
echo "Database: ${DB_HOST}:${DB_PORT}/${DB_NAME}"
echo ""

# Prompt for confirmation
read -p "Continue? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Migration cancelled."
    exit 0
fi

# Run the migration
echo -e "${GREEN}Executing migration...${NC}"

if [ -z "$DB_PASSWORD" ]; then
    # Will prompt for password
    psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -f "$ACTUAL_FILE"
else
    # Use password from environment
    PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -f "$ACTUAL_FILE"
fi

if [ $? -eq 0 ]; then
    echo -e "${GREEN}Migration completed successfully!${NC}"
else
    echo -e "${RED}Migration failed!${NC}"
    exit 1
fi

#!/bin/bash

###############################################################################
# Database Migration Script
# Runs all pending migrations in order using node-pg-migrate
###############################################################################

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd)"
DATABASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

echo -e "${GREEN}CompanyCam Database Migration Tool${NC}"
echo "=================================="
echo ""

# Load environment variables
if [ -f "$PROJECT_ROOT/.env" ]; then
    echo -e "${YELLOW}Loading environment variables from .env${NC}"
    export $(cat "$PROJECT_ROOT/.env" | grep -v '^#' | xargs)
else
    echo -e "${YELLOW}Warning: .env file not found, using default values${NC}"
fi

# Set default values if not in environment
export DB_HOST=${DB_HOST:-localhost}
export DB_PORT=${DB_PORT:-5432}
export DB_NAME=${DB_NAME:-companycam_db}
export DB_USER=${DB_USER:-postgres}
export DB_PASSWORD=${DB_PASSWORD:-}

# Construct database URL
if [ -n "$DB_PASSWORD" ]; then
    DATABASE_URL="postgresql://${DB_USER}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}"
else
    DATABASE_URL="postgresql://${DB_USER}@${DB_HOST}:${DB_PORT}/${DB_NAME}"
fi

export DATABASE_URL

echo "Database: ${DB_NAME}"
echo "Host: ${DB_HOST}:${DB_PORT}"
echo "User: ${DB_USER}"
echo ""

# Check if database is accessible
echo -e "${YELLOW}Checking database connection...${NC}"
if command -v psql &> /dev/null; then
    PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -c "SELECT 1;" > /dev/null 2>&1
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ Database connection successful${NC}"
    else
        echo -e "${RED}✗ Cannot connect to database${NC}"
        echo "Please check your database configuration and ensure PostgreSQL is running."
        exit 1
    fi
else
    echo -e "${YELLOW}Warning: psql not found, skipping connection check${NC}"
fi

echo ""

# Parse command line arguments
MIGRATION_DIRECTION="up"
MIGRATION_COUNT=""
DRY_RUN=false

while [[ $# -gt 0 ]]; do
    case $1 in
        --down)
            MIGRATION_DIRECTION="down"
            shift
            ;;
        --count)
            MIGRATION_COUNT="$2"
            shift 2
            ;;
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        --help)
            echo "Usage: ./migrate.sh [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --down          Run migrations down (rollback)"
            echo "  --count N       Run N migrations (default: all pending)"
            echo "  --dry-run       Show what would be executed without running"
            echo "  --help          Show this help message"
            echo ""
            echo "Examples:"
            echo "  ./migrate.sh                    # Run all pending migrations"
            echo "  ./migrate.sh --count 1          # Run one migration"
            echo "  ./migrate.sh --down --count 1   # Rollback one migration"
            echo "  ./migrate.sh --dry-run          # Preview migrations"
            exit 0
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            echo "Use --help for usage information"
            exit 1
            ;;
    esac
done

# Run migrations using node-pg-migrate or direct psql
echo -e "${GREEN}Running migrations ${MIGRATION_DIRECTION}...${NC}"
echo ""

if [ "$DRY_RUN" = true ]; then
    echo -e "${YELLOW}DRY RUN MODE - No changes will be made${NC}"
    echo ""
fi

# Check if migrations table exists
PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -tAc \
    "SELECT EXISTS (SELECT FROM information_schema.tables WHERE table_name = 'schema_migrations');" > /dev/null 2>&1

if [ $? -ne 0 ] || [ "$(PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -tAc "SELECT EXISTS (SELECT FROM information_schema.tables WHERE table_name = 'schema_migrations');")" = "f" ]; then
    echo "Creating schema_migrations table..."
    PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME <<EOF
CREATE TABLE IF NOT EXISTS schema_migrations (
    version VARCHAR(255) PRIMARY KEY,
    applied_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    description TEXT
);
EOF
fi

# Get list of migration files
MIGRATION_FILES=($(ls -1 "$DATABASE_DIR/migrations/"V*.sql 2>/dev/null | sort))

if [ ${#MIGRATION_FILES[@]} -eq 0 ]; then
    echo -e "${YELLOW}No migration files found in $DATABASE_DIR/migrations/${NC}"
    exit 0
fi

# Get applied migrations
APPLIED_MIGRATIONS=$(PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -tAc \
    "SELECT version FROM schema_migrations ORDER BY version;")

# Function to extract version from filename
get_version() {
    basename "$1" .sql
}

# Function to apply a migration
apply_migration() {
    local file=$1
    local version=$(get_version "$file")
    local description=$(basename "$file" .sql | sed 's/V[0-9]*__//' | sed 's/_/ /g')

    if [ "$DRY_RUN" = true ]; then
        echo -e "${YELLOW}[DRY RUN]${NC} Would apply: $version - $description"
        return 0
    fi

    echo -e "${GREEN}Applying:${NC} $version - $description"

    if PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -f "$file" > /dev/null 2>&1; then
        PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -c \
            "INSERT INTO schema_migrations (version, description) VALUES ('$version', '$description');" > /dev/null 2>&1
        echo -e "${GREEN}✓ Success${NC}"
        return 0
    else
        echo -e "${RED}✗ Failed${NC}"
        return 1
    fi
}

# Function to rollback a migration
rollback_migration() {
    local version=$1

    if [ "$DRY_RUN" = true ]; then
        echo -e "${YELLOW}[DRY RUN]${NC} Would rollback: $version"
        return 0
    fi

    echo -e "${YELLOW}Rolling back:${NC} $version"
    echo -e "${RED}Warning: Automatic rollback not implemented. Manual intervention required.${NC}"

    PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -c \
        "DELETE FROM schema_migrations WHERE version = '$version';" > /dev/null 2>&1

    return 0
}

# Main migration logic
if [ "$MIGRATION_DIRECTION" = "up" ]; then
    # Run pending migrations
    PENDING_COUNT=0
    APPLIED_COUNT=0

    for file in "${MIGRATION_FILES[@]}"; do
        version=$(get_version "$file")

        if ! echo "$APPLIED_MIGRATIONS" | grep -q "^$version$"; then
            ((PENDING_COUNT++))

            if [ -z "$MIGRATION_COUNT" ] || [ $APPLIED_COUNT -lt $MIGRATION_COUNT ]; then
                if apply_migration "$file"; then
                    ((APPLIED_COUNT++))
                else
                    echo -e "${RED}Migration failed. Stopping.${NC}"
                    exit 1
                fi
            fi
        fi
    done

    if [ $PENDING_COUNT -eq 0 ]; then
        echo -e "${GREEN}✓ Database is up to date${NC}"
    else
        if [ "$DRY_RUN" = false ]; then
            echo ""
            echo -e "${GREEN}✓ Successfully applied $APPLIED_COUNT migration(s)${NC}"
        fi
    fi

else
    # Rollback migrations
    ROLLBACK_COUNT=${MIGRATION_COUNT:-1}
    ROLLED_BACK=0

    # Get last N applied migrations
    LAST_MIGRATIONS=$(PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -tAc \
        "SELECT version FROM schema_migrations ORDER BY version DESC LIMIT $ROLLBACK_COUNT;")

    if [ -z "$LAST_MIGRATIONS" ]; then
        echo -e "${YELLOW}No migrations to rollback${NC}"
        exit 0
    fi

    for version in $LAST_MIGRATIONS; do
        if rollback_migration "$version"; then
            ((ROLLED_BACK++))
        else
            echo -e "${RED}Rollback failed. Stopping.${NC}"
            exit 1
        fi
    done

    if [ "$DRY_RUN" = false ]; then
        echo ""
        echo -e "${YELLOW}⚠ Rolled back $ROLLED_BACK migration(s)${NC}"
        echo -e "${RED}Note: You may need to manually undo database changes${NC}"
    fi
fi

echo ""
echo -e "${GREEN}Migration complete!${NC}"

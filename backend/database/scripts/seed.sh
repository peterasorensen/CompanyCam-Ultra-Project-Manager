#!/bin/bash

###############################################################################
# Database Seed Script
# Seeds the database with sample data for development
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

echo -e "${GREEN}CompanyCam Database Seed Tool${NC}"
echo "==============================="
echo ""

# Check environment
if [ "$NODE_ENV" = "production" ]; then
    echo -e "${RED}ERROR: Cannot run seed script in production environment!${NC}"
    echo "This script is for development use only."
    exit 1
fi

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

echo "Database: ${DB_NAME}"
echo "Host: ${DB_HOST}:${DB_PORT}"
echo "User: ${DB_USER}"
echo ""

# Parse command line arguments
SEED_TYPE="all"
FORCE=false

while [[ $# -gt 0 ]]; do
    case $1 in
        --industries)
            SEED_TYPE="industries"
            shift
            ;;
        --roles)
            SEED_TYPE="roles"
            shift
            ;;
        --dev-data)
            SEED_TYPE="dev-data"
            shift
            ;;
        --force)
            FORCE=true
            shift
            ;;
        --help)
            echo "Usage: ./seed.sh [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --industries    Seed only industry templates"
            echo "  --roles         Seed only roles and permissions"
            echo "  --dev-data      Seed only development sample data"
            echo "  --force         Force seed even if data exists"
            echo "  --help          Show this help message"
            echo ""
            echo "Examples:"
            echo "  ./seed.sh                  # Seed all data"
            echo "  ./seed.sh --industries     # Seed only industries"
            echo "  ./seed.sh --dev-data       # Seed only dev data"
            echo "  ./seed.sh --force          # Force reseed all"
            exit 0
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            echo "Use --help for usage information"
            exit 1
            ;;
    esac
done

# Function to check if data already exists
check_data_exists() {
    local table=$1
    local count=$(PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -tAc \
        "SELECT COUNT(*) FROM $table;")
    [ "$count" -gt 0 ]
}

# Function to seed a migration file
seed_migration() {
    local file=$1
    local description=$2

    echo -e "${GREEN}Seeding:${NC} $description"

    if PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -f "$file" > /dev/null 2>&1; then
        echo -e "${GREEN}✓ Success${NC}"
        return 0
    else
        echo -e "${RED}✗ Failed${NC}"
        echo "Check the file for errors: $file"
        return 1
    fi
}

# Main seeding logic
echo -e "${YELLOW}Starting seed process...${NC}"
echo ""

# Check if database is accessible
if ! PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -c "SELECT 1;" > /dev/null 2>&1; then
    echo -e "${RED}✗ Cannot connect to database${NC}"
    echo "Please run migrations first: ./migrate.sh"
    exit 1
fi

# Seed industries
if [ "$SEED_TYPE" = "all" ] || [ "$SEED_TYPE" = "industries" ]; then
    if check_data_exists "industry_templates" && [ "$FORCE" = false ]; then
        echo -e "${YELLOW}Industry templates already exist. Use --force to reseed.${NC}"
    else
        if [ "$FORCE" = true ] && check_data_exists "industry_templates"; then
            echo -e "${YELLOW}Clearing existing industry templates...${NC}"
            PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -c \
                "TRUNCATE industry_templates CASCADE;" > /dev/null 2>&1
        fi

        seed_migration "$DATABASE_DIR/migrations/V002__seed_industries.sql" "Industry templates (19 industries)"
    fi
    echo ""
fi

# Seed roles and permissions
if [ "$SEED_TYPE" = "all" ] || [ "$SEED_TYPE" = "roles" ]; then
    # Check if role_descriptions table exists (created in V003)
    if PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -tAc \
        "SELECT EXISTS (SELECT FROM information_schema.tables WHERE table_name = 'role_descriptions');" | grep -q "t"; then

        if check_data_exists "role_descriptions" && [ "$FORCE" = false ]; then
            echo -e "${YELLOW}Role descriptions already exist. Use --force to reseed.${NC}"
        else
            if [ "$FORCE" = true ] && check_data_exists "role_descriptions"; then
                echo -e "${YELLOW}Clearing existing role and permission data...${NC}"
                PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -c \
                    "TRUNCATE role_descriptions, permission_descriptions CASCADE;" > /dev/null 2>&1
            fi

            seed_migration "$DATABASE_DIR/migrations/V003__seed_roles_permissions.sql" "Roles and permissions"
        fi
    else
        echo -e "${YELLOW}Roles migration not applied. Run migrations first.${NC}"
    fi
    echo ""
fi

# Seed development data
if [ "$SEED_TYPE" = "all" ] || [ "$SEED_TYPE" = "dev-data" ]; then
    echo -e "${RED}WARNING: This will seed development sample data${NC}"
    echo "This includes test users, projects, and photos."
    echo ""

    if [ "$FORCE" = false ]; then
        read -p "Continue? (yes/no): " -r
        echo ""
        if [[ ! $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
            echo "Skipping development data seed."
        else
            seed_migration "$DATABASE_DIR/migrations/V004__seed_dev_data.sql" "Development sample data"
        fi
    else
        seed_migration "$DATABASE_DIR/migrations/V004__seed_dev_data.sql" "Development sample data"
    fi
    echo ""
fi

echo -e "${GREEN}Seed complete!${NC}"
echo ""

# Show seeded data summary
if [ "$SEED_TYPE" = "all" ] || [ "$SEED_TYPE" = "dev-data" ]; then
    echo "Test User Credentials:"
    echo "  Admin:     admin@companycam.com / Password123!"
    echo "  PM:        pm@companycam.com / Password123!"
    echo "  Tech:      tech@companycam.com / Password123!"
    echo "  Viewer:    viewer@companycam.com / Password123!"
    echo ""

    # Show counts
    USER_COUNT=$(PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -tAc \
        "SELECT COUNT(*) FROM users;")
    PROJECT_COUNT=$(PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -tAc \
        "SELECT COUNT(*) FROM projects;")
    INDUSTRY_COUNT=$(PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -tAc \
        "SELECT COUNT(*) FROM industry_templates;")

    echo "Database Summary:"
    echo "  Users: $USER_COUNT"
    echo "  Projects: $PROJECT_COUNT"
    echo "  Industry Templates: $INDUSTRY_COUNT"
    echo ""
fi

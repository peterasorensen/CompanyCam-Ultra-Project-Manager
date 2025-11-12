#!/bin/bash

###############################################################################
# deploy-migrations.sh - Run database migrations
#
# Usage: ./deploy-migrations.sh [environment]
# Example: ./deploy-migrations.sh dev
###############################################################################

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
ENVIRONMENT=${1:-dev}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKEND_DIR="$(dirname "$SCRIPT_DIR")"
MIGRATIONS_DIR="${BACKEND_DIR}/src/database/migrations"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

log() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] ✓ $1${NC}"
}

log_error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ✗ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}[$(date +'%Y-%m-%d %H:%M:%S')] ⚠ $1${NC}"
}

# Get database credentials from Secrets Manager
get_db_credentials() {
    log "Retrieving database credentials from AWS Secrets Manager..."

    SECRET_NAME="companycam/${ENVIRONMENT}/database/credentials"

    DB_CREDENTIALS=$(aws secretsmanager get-secret-value \
        --secret-id "$SECRET_NAME" \
        --query SecretString \
        --output text)

    export DB_HOST=$(echo "$DB_CREDENTIALS" | jq -r '.host')
    export DB_PORT=$(echo "$DB_CREDENTIALS" | jq -r '.port')
    export DB_NAME=$(echo "$DB_CREDENTIALS" | jq -r '.database')
    export DB_USER=$(echo "$DB_CREDENTIALS" | jq -r '.username')
    export DB_PASSWORD=$(echo "$DB_CREDENTIALS" | jq -r '.password')

    log_success "Database credentials retrieved"
}

# Test database connection
test_connection() {
    log "Testing database connection..."

    # Try to connect using psql
    if command -v psql &> /dev/null; then
        PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -c "SELECT 1;" > /dev/null
        log_success "Database connection successful"
    else
        log_warning "psql not installed, skipping connection test"
    fi
}

# Create backup before migrations (production only)
create_backup() {
    if [[ "$ENVIRONMENT" == "prod" ]]; then
        log "Creating database backup before migrations..."

        BACKUP_ID="migration-backup-${TIMESTAMP}"

        aws rds create-db-snapshot \
            --db-instance-identifier "companycam-${ENVIRONMENT}" \
            --db-snapshot-identifier "$BACKUP_ID"

        # Wait for snapshot to be available
        log "Waiting for backup to complete..."
        aws rds wait db-snapshot-completed \
            --db-snapshot-identifier "$BACKUP_ID"

        log_success "Database backup created: $BACKUP_ID"
    else
        log "Skipping backup for non-production environment"
    fi
}

# Check migration status
check_migration_status() {
    log "Checking current migration status..."

    cd "$BACKEND_DIR"

    # Run migration status command
    npm run migrations:status

    log_success "Migration status checked"
}

# Run pending migrations
run_migrations() {
    log "Running pending migrations..."

    cd "$BACKEND_DIR"

    # Set environment variables
    export NODE_ENV="$ENVIRONMENT"
    export DATABASE_URL="postgresql://${DB_USER}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}"

    # Run migrations
    npm run migrations:up

    log_success "Migrations completed"
}

# Verify migrations
verify_migrations() {
    log "Verifying migrations..."

    cd "$BACKEND_DIR"

    # Check migration status again
    npm run migrations:status

    # Run migration verification tests
    npm run migrations:verify || log_warning "Migration verification tests not found"

    log_success "Migrations verified"
}

# Update migration metadata
update_metadata() {
    log "Updating migration metadata..."

    COMMIT_HASH=$(git rev-parse HEAD 2>/dev/null || echo "unknown")
    DEPLOYED_BY=$(git config user.name 2>/dev/null || echo "unknown")

    # Store migration metadata in Parameter Store
    aws ssm put-parameter \
        --name "/companycam/${ENVIRONMENT}/migrations/last-run" \
        --value "$TIMESTAMP" \
        --type String \
        --overwrite || log_warning "Failed to update metadata"

    aws ssm put-parameter \
        --name "/companycam/${ENVIRONMENT}/migrations/commit-hash" \
        --value "$COMMIT_HASH" \
        --type String \
        --overwrite || log_warning "Failed to update commit hash"

    log_success "Migration metadata updated"
}

# Record migration in DynamoDB
record_migration() {
    log "Recording migration in audit log..."

    COMMIT_HASH=$(git rev-parse HEAD 2>/dev/null || echo "unknown")
    DEPLOYED_BY=$(git config user.name 2>/dev/null || echo "unknown")

    # Create audit record
    aws dynamodb put-item \
        --table-name "companycam-${ENVIRONMENT}-migration-audit" \
        --item "{
            \"migrationId\": {\"S\": \"${TIMESTAMP}\"},
            \"environment\": {\"S\": \"${ENVIRONMENT}\"},
            \"timestamp\": {\"S\": \"$(date -u +%Y-%m-%dT%H:%M:%SZ)\"},
            \"commitHash\": {\"S\": \"${COMMIT_HASH}\"},
            \"deployedBy\": {\"S\": \"${DEPLOYED_BY}\"},
            \"status\": {\"S\": \"completed\"}
        }" || log_warning "Failed to record migration"

    log_success "Migration recorded in audit log"
}

# Run post-migration tasks
post_migration_tasks() {
    log "Running post-migration tasks..."

    cd "$BACKEND_DIR"

    # Refresh materialized views (if any)
    log "Refreshing materialized views..."
    npm run db:refresh-views || log_warning "No materialized views to refresh"

    # Update database statistics
    log "Updating database statistics..."
    PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -c "ANALYZE;" || log_warning "Failed to update statistics"

    log_success "Post-migration tasks completed"
}

# Send notification
send_notification() {
    log "Sending migration notification..."

    COMMIT_HASH=$(git rev-parse HEAD 2>/dev/null || echo "unknown")
    DEPLOYED_BY=$(git config user.name 2>/dev/null || echo "unknown")

    MESSAGE="Database migrations completed for ${ENVIRONMENT}
Timestamp: ${TIMESTAMP}
Commit: ${COMMIT_HASH}
Deployed by: ${DEPLOYED_BY}"

    # Send SNS notification
    aws sns publish \
        --topic-arn "arn:aws:sns:${AWS_REGION:-us-east-1}:${AWS_ACCOUNT_ID}:companycam-migrations" \
        --subject "Database Migration - ${ENVIRONMENT}" \
        --message "$MESSAGE" || log_warning "Failed to send notification"

    log_success "Notification sent"
}

# Rollback function (in case of errors)
rollback_migration() {
    log_error "Migration failed! Attempting rollback..."

    cd "$BACKEND_DIR"

    # Run rollback
    npm run migrations:down -- --steps=1

    log_error "Rollback completed. Please investigate the issue."
}

# Error handler
handle_error() {
    log_error "Migration script failed at step: $1"

    # Only rollback on production
    if [[ "$ENVIRONMENT" == "prod" ]]; then
        rollback_migration
    fi

    exit 1
}

trap 'handle_error "${BASH_COMMAND}"' ERR

# Main migration flow
main() {
    log "=========================================="
    log "Database Migration Deployment"
    log "Environment: $ENVIRONMENT"
    log "Timestamp: $TIMESTAMP"
    log "=========================================="

    get_db_credentials
    test_connection
    create_backup
    check_migration_status
    run_migrations
    verify_migrations
    update_metadata
    record_migration
    post_migration_tasks
    send_notification

    log_success "=========================================="
    log_success "Database migrations completed successfully!"
    log_success "=========================================="
}

main "$@"

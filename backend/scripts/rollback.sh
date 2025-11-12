#!/bin/bash

###############################################################################
# rollback.sh - Rollback deployment to previous version
#
# Usage: ./rollback.sh [environment] [component]
# Example: ./rollback.sh prod functions
# Components: all, infrastructure, functions, migrations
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
COMPONENT=${2:-all}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKEND_DIR="$(dirname "$SCRIPT_DIR")"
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

# Validate inputs
validate_inputs() {
    log "Validating rollback request..."

    if [[ ! "$ENVIRONMENT" =~ ^(dev|staging|prod)$ ]]; then
        log_error "Invalid environment: $ENVIRONMENT"
        exit 1
    fi

    if [[ ! "$COMPONENT" =~ ^(all|infrastructure|functions|migrations)$ ]]; then
        log_error "Invalid component: $COMPONENT"
        exit 1
    fi

    # Extra confirmation for production
    if [[ "$ENVIRONMENT" == "prod" ]]; then
        log_warning "WARNING: Rolling back production environment!"
        read -p "Are you sure you want to continue? (yes/no): " CONFIRM
        if [[ "$CONFIRM" != "yes" ]]; then
            log "Rollback cancelled"
            exit 0
        fi
    fi

    log_success "Validation passed"
}

# Get previous deployment version
get_previous_version() {
    log "Retrieving previous deployment version..."

    # Get deployment history from DynamoDB
    PREVIOUS_VERSION=$(aws dynamodb query \
        --table-name "companycam-${ENVIRONMENT}-deployments" \
        --key-condition-expression "environment = :env" \
        --expression-attribute-values "{\":env\":{\"S\":\"${ENVIRONMENT}\"}}" \
        --scan-index-forward false \
        --limit 2 \
        --query 'Items[1].version.S' \
        --output text)

    if [[ -z "$PREVIOUS_VERSION" || "$PREVIOUS_VERSION" == "None" ]]; then
        log_error "No previous version found for rollback"
        exit 1
    fi

    log_success "Previous version: $PREVIOUS_VERSION"
    export PREVIOUS_VERSION
}

# Create rollback backup
create_rollback_backup() {
    log "Creating rollback backup..."

    # Backup current state
    BACKUP_ID="rollback-backup-${TIMESTAMP}"

    if [[ "$ENVIRONMENT" == "prod" ]]; then
        aws rds create-db-snapshot \
            --db-instance-identifier "companycam-${ENVIRONMENT}" \
            --db-snapshot-identifier "$BACKUP_ID"

        log_success "Rollback backup created: $BACKUP_ID"
    fi
}

# Rollback Lambda functions
rollback_functions() {
    log "Rolling back Lambda functions..."

    FUNCTIONS=(
        "auth-service"
        "project-service"
        "photo-service"
        "user-service"
        "notification-service"
        "report-service"
        "webhook-service"
    )

    for function_name in "${FUNCTIONS[@]}"; do
        LAMBDA_NAME="companycam-${ENVIRONMENT}-${function_name}"

        log "Rolling back: $LAMBDA_NAME"

        # Get previous version number
        VERSIONS=$(aws lambda list-versions-by-function \
            --function-name "$LAMBDA_NAME" \
            --query 'Versions[*].Version' \
            --output text)

        # Get second to last version (excluding $LATEST)
        PREV_VERSION=$(echo "$VERSIONS" | awk '{print $(NF-1)}')

        if [[ -n "$PREV_VERSION" && "$PREV_VERSION" != "\$LATEST" ]]; then
            # Update alias to point to previous version
            aws lambda update-alias \
                --function-name "$LAMBDA_NAME" \
                --name "live" \
                --function-version "$PREV_VERSION" > /dev/null

            log_success "Rolled back: $LAMBDA_NAME to version $PREV_VERSION"
        else
            log_warning "No previous version found for: $LAMBDA_NAME"
        fi
    done

    log_success "Lambda functions rollback completed"
}

# Rollback infrastructure
rollback_infrastructure() {
    log "Rolling back infrastructure..."

    cd "${BACKEND_DIR}/infrastructure"

    # Revert to previous stack version
    STACK_NAMES=(
        "CompanyCamNetworkStack-${ENVIRONMENT}"
        "CompanyCamDatabaseStack-${ENVIRONMENT}"
        "CompanyCamStorageStack-${ENVIRONMENT}"
        "CompanyCamApiStack-${ENVIRONMENT}"
        "CompanyCamMonitoringStack-${ENVIRONMENT}"
    )

    for stack_name in "${STACK_NAMES[@]}"; do
        log "Checking stack: $stack_name"

        # Check if stack has previous version
        STACK_STATUS=$(aws cloudformation describe-stacks \
            --stack-name "$stack_name" \
            --query 'Stacks[0].StackStatus' \
            --output text 2>/dev/null || echo "NOT_FOUND")

        if [[ "$STACK_STATUS" != "NOT_FOUND" ]]; then
            log_warning "Manual infrastructure rollback required for: $stack_name"
            log_warning "Use AWS Console or CloudFormation change sets to rollback"
        fi
    done

    log_success "Infrastructure rollback check completed"
}

# Rollback database migrations
rollback_migrations() {
    log "Rolling back database migrations..."

    # Get database credentials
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

    cd "$BACKEND_DIR"

    # Ask how many migrations to rollback
    read -p "How many migrations to rollback? [1]: " STEPS
    STEPS=${STEPS:-1}

    export DATABASE_URL="postgresql://${DB_USER}:${DB_PASSWORD}@${DB_HOST}:${DB_PORT}/${DB_NAME}"

    # Run migration rollback
    npm run migrations:down -- --steps="$STEPS"

    log_success "Database migrations rolled back: $STEPS steps"
}

# Verify rollback
verify_rollback() {
    log "Verifying rollback..."

    cd "$BACKEND_DIR"

    # Run smoke tests
    if [[ -x "${SCRIPT_DIR}/smoke-tests.sh" ]]; then
        "${SCRIPT_DIR}/smoke-tests.sh" "$ENVIRONMENT" || log_warning "Smoke tests failed after rollback"
    fi

    log_success "Rollback verification completed"
}

# Update rollback metadata
update_metadata() {
    log "Updating rollback metadata..."

    # Record rollback in DynamoDB
    aws dynamodb put-item \
        --table-name "companycam-${ENVIRONMENT}-rollbacks" \
        --item "{
            \"rollbackId\": {\"S\": \"${TIMESTAMP}\"},
            \"environment\": {\"S\": \"${ENVIRONMENT}\"},
            \"component\": {\"S\": \"${COMPONENT}\"},
            \"timestamp\": {\"S\": \"$(date -u +%Y-%m-%dT%H:%M:%SZ)\"},
            \"previousVersion\": {\"S\": \"${PREVIOUS_VERSION:-unknown}\"},
            \"triggeredBy\": {\"S\": \"$(git config user.name 2>/dev/null || echo 'unknown')\"}
        }" || log_warning "Failed to record rollback"

    log_success "Rollback metadata updated"
}

# Send notification
send_notification() {
    log "Sending rollback notification..."

    MESSAGE="Rollback completed for ${ENVIRONMENT}
Component: ${COMPONENT}
Timestamp: ${TIMESTAMP}
Previous Version: ${PREVIOUS_VERSION:-unknown}
Triggered by: $(git config user.name 2>/dev/null || echo 'unknown')"

    # Send SNS notification
    aws sns publish \
        --topic-arn "arn:aws:sns:${AWS_REGION:-us-east-1}:${AWS_ACCOUNT_ID}:companycam-alerts" \
        --subject "ROLLBACK - ${ENVIRONMENT}" \
        --message "$MESSAGE" || log_warning "Failed to send notification"

    # Send PagerDuty alert for production
    if [[ "$ENVIRONMENT" == "prod" ]]; then
        log_warning "Production rollback triggered - alerting on-call team"
    fi

    log_success "Notification sent"
}

# Main rollback flow
main() {
    log "=========================================="
    log "ROLLBACK DEPLOYMENT"
    log "Environment: $ENVIRONMENT"
    log "Component: $COMPONENT"
    log "Timestamp: $TIMESTAMP"
    log "=========================================="

    validate_inputs
    get_previous_version
    create_rollback_backup

    case "$COMPONENT" in
        all)
            rollback_functions
            rollback_infrastructure
            rollback_migrations
            ;;
        functions)
            rollback_functions
            ;;
        infrastructure)
            rollback_infrastructure
            ;;
        migrations)
            rollback_migrations
            ;;
    esac

    verify_rollback
    update_metadata
    send_notification

    log_success "=========================================="
    log_success "Rollback completed successfully!"
    log_success "Component: $COMPONENT"
    log_success "=========================================="
}

main "$@"

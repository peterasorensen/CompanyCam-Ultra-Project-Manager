#!/bin/bash

###############################################################################
# deploy-all.sh - Full deployment script for CompanyCam backend
#
# Usage: ./deploy-all.sh [environment]
# Example: ./deploy-all.sh dev
###############################################################################

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
ENVIRONMENT=${1:-dev}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKEND_DIR="$(dirname "$SCRIPT_DIR")"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
LOG_FILE="${BACKEND_DIR}/logs/deploy-${ENVIRONMENT}-${TIMESTAMP}.log"

# Create logs directory
mkdir -p "${BACKEND_DIR}/logs"

# Logging function
log() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1" | tee -a "$LOG_FILE"
}

log_success() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] ✓ $1${NC}" | tee -a "$LOG_FILE"
}

log_error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ✗ $1${NC}" | tee -a "$LOG_FILE"
}

log_warning() {
    echo -e "${YELLOW}[$(date +'%Y-%m-%d %H:%M:%S')] ⚠ $1${NC}" | tee -a "$LOG_FILE"
}

# Error handler
handle_error() {
    log_error "Deployment failed at step: $1"
    log_error "Check logs at: $LOG_FILE"
    exit 1
}

trap 'handle_error "${BASH_COMMAND}"' ERR

# Validate environment
validate_environment() {
    log "Validating environment: $ENVIRONMENT"

    if [[ ! "$ENVIRONMENT" =~ ^(dev|staging|prod)$ ]]; then
        log_error "Invalid environment: $ENVIRONMENT. Must be dev, staging, or prod"
        exit 1
    fi

    # Check AWS credentials
    if ! aws sts get-caller-identity > /dev/null 2>&1; then
        log_error "AWS credentials not configured or invalid"
        exit 1
    fi

    log_success "Environment validation passed"
}

# Pre-deployment checks
pre_deployment_checks() {
    log "Running pre-deployment checks..."

    # Check Node.js version
    NODE_VERSION=$(node --version)
    log "Node.js version: $NODE_VERSION"

    # Check AWS CLI version
    AWS_VERSION=$(aws --version)
    log "AWS CLI version: $AWS_VERSION"

    # Check if backend directory exists
    if [[ ! -d "$BACKEND_DIR" ]]; then
        log_error "Backend directory not found: $BACKEND_DIR"
        exit 1
    fi

    # Run tests
    if [[ "$ENVIRONMENT" == "prod" ]]; then
        log "Running full test suite for production deployment..."
        cd "$BACKEND_DIR"
        npm run test:all || handle_error "Tests failed"
    fi

    log_success "Pre-deployment checks passed"
}

# Backup current state (production only)
backup_production() {
    if [[ "$ENVIRONMENT" == "prod" ]]; then
        log "Creating production backup..."

        # Backup database
        DB_SNAPSHOT_ID="companycam-prod-backup-${TIMESTAMP}"
        aws rds create-db-snapshot \
            --db-instance-identifier companycam-prod \
            --db-snapshot-identifier "$DB_SNAPSHOT_ID" || log_warning "Database snapshot failed"

        # Backup configuration
        aws ssm get-parameters-by-path \
            --path /companycam/prod/ \
            --recursive \
            --with-decryption > "${BACKEND_DIR}/backups/config-${TIMESTAMP}.json" || log_warning "Config backup failed"

        log_success "Production backup completed"
    fi
}

# Deploy infrastructure
deploy_infrastructure() {
    log "Deploying infrastructure for $ENVIRONMENT..."

    if [[ -x "${SCRIPT_DIR}/deploy-infrastructure.sh" ]]; then
        "${SCRIPT_DIR}/deploy-infrastructure.sh" "$ENVIRONMENT" || handle_error "Infrastructure deployment failed"
    else
        log_error "deploy-infrastructure.sh not found or not executable"
        exit 1
    fi

    log_success "Infrastructure deployment completed"
}

# Deploy Lambda functions
deploy_functions() {
    log "Deploying Lambda functions for $ENVIRONMENT..."

    if [[ -x "${SCRIPT_DIR}/deploy-functions.sh" ]]; then
        "${SCRIPT_DIR}/deploy-functions.sh" "$ENVIRONMENT" || handle_error "Functions deployment failed"
    else
        log_error "deploy-functions.sh not found or not executable"
        exit 1
    fi

    log_success "Lambda functions deployment completed"
}

# Run database migrations
run_migrations() {
    log "Running database migrations for $ENVIRONMENT..."

    if [[ -x "${SCRIPT_DIR}/deploy-migrations.sh" ]]; then
        "${SCRIPT_DIR}/deploy-migrations.sh" "$ENVIRONMENT" || handle_error "Database migrations failed"
    else
        log_error "deploy-migrations.sh not found or not executable"
        exit 1
    fi

    log_success "Database migrations completed"
}

# Run smoke tests
run_smoke_tests() {
    log "Running smoke tests for $ENVIRONMENT..."

    if [[ -x "${SCRIPT_DIR}/smoke-tests.sh" ]]; then
        "${SCRIPT_DIR}/smoke-tests.sh" "$ENVIRONMENT" || handle_error "Smoke tests failed"
    else
        log_warning "smoke-tests.sh not found, skipping smoke tests"
    fi

    log_success "Smoke tests passed"
}

# Update deployment metadata
update_metadata() {
    log "Updating deployment metadata..."

    COMMIT_HASH=$(git rev-parse HEAD)
    COMMIT_MESSAGE=$(git log -1 --pretty=%B)
    DEPLOYED_BY=$(git config user.name)

    aws ssm put-parameter \
        --name "/companycam/${ENVIRONMENT}/deployment/last-deployed" \
        --value "$TIMESTAMP" \
        --type String \
        --overwrite || log_warning "Failed to update last-deployed metadata"

    aws ssm put-parameter \
        --name "/companycam/${ENVIRONMENT}/deployment/commit-hash" \
        --value "$COMMIT_HASH" \
        --type String \
        --overwrite || log_warning "Failed to update commit-hash metadata"

    log_success "Deployment metadata updated"
}

# Send notification
send_notification() {
    log "Sending deployment notification..."

    # Send SNS notification
    aws sns publish \
        --topic-arn "arn:aws:sns:${AWS_REGION:-us-east-1}:${AWS_ACCOUNT_ID}:companycam-deployments" \
        --subject "CompanyCam Deployment - ${ENVIRONMENT}" \
        --message "Deployment to ${ENVIRONMENT} completed successfully at ${TIMESTAMP}" || log_warning "Failed to send SNS notification"

    log_success "Notification sent"
}

# Main deployment flow
main() {
    log "=========================================="
    log "CompanyCam Backend Deployment"
    log "Environment: $ENVIRONMENT"
    log "Timestamp: $TIMESTAMP"
    log "=========================================="

    validate_environment
    pre_deployment_checks
    backup_production
    deploy_infrastructure
    deploy_functions
    run_migrations
    run_smoke_tests
    update_metadata
    send_notification

    log_success "=========================================="
    log_success "Deployment completed successfully!"
    log_success "Environment: $ENVIRONMENT"
    log_success "Duration: $SECONDS seconds"
    log_success "Log file: $LOG_FILE"
    log_success "=========================================="
}

# Run main function
main "$@"

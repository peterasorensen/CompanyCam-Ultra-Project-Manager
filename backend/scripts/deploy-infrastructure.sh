#!/bin/bash

###############################################################################
# deploy-infrastructure.sh - Deploy CDK infrastructure stacks
#
# Usage: ./deploy-infrastructure.sh [environment]
# Example: ./deploy-infrastructure.sh dev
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
INFRA_DIR="${BACKEND_DIR}/infrastructure"

log() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] ✓ $1${NC}"
}

log_error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ✗ $1${NC}"
}

# Validate CDK installation
validate_cdk() {
    log "Validating CDK installation..."

    if ! command -v cdk &> /dev/null; then
        log_error "AWS CDK not installed. Installing..."
        npm install -g aws-cdk
    fi

    CDK_VERSION=$(cdk --version)
    log "CDK version: $CDK_VERSION"
    log_success "CDK validation passed"
}

# Bootstrap CDK (if needed)
bootstrap_cdk() {
    log "Checking CDK bootstrap status..."

    ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
    REGION=${AWS_REGION:-us-east-1}

    # Check if bootstrap stack exists
    if ! aws cloudformation describe-stacks --stack-name CDKToolkit &> /dev/null; then
        log "Bootstrapping CDK for account $ACCOUNT_ID in region $REGION..."
        cd "$INFRA_DIR"
        cdk bootstrap "aws://${ACCOUNT_ID}/${REGION}"
        log_success "CDK bootstrap completed"
    else
        log "CDK already bootstrapped"
    fi
}

# Install infrastructure dependencies
install_dependencies() {
    log "Installing infrastructure dependencies..."

    if [[ -d "$INFRA_DIR" ]]; then
        cd "$INFRA_DIR"
        npm ci
        log_success "Dependencies installed"
    else
        log_error "Infrastructure directory not found: $INFRA_DIR"
        exit 1
    fi
}

# Synthesize CDK stacks
synthesize_stacks() {
    log "Synthesizing CDK stacks for $ENVIRONMENT..."

    cd "$INFRA_DIR"
    cdk synth --all \
        --context environment="$ENVIRONMENT" \
        --output cdk.out

    log_success "Stack synthesis completed"
}

# Deploy networking stack
deploy_networking() {
    log "Deploying networking stack..."

    cd "$INFRA_DIR"
    cdk deploy CompanyCamNetworkStack-${ENVIRONMENT} \
        --context environment="$ENVIRONMENT" \
        --require-approval never \
        --outputs-file outputs/network-${ENVIRONMENT}.json

    log_success "Networking stack deployed"
}

# Deploy database stack
deploy_database() {
    log "Deploying database stack..."

    cd "$INFRA_DIR"
    cdk deploy CompanyCamDatabaseStack-${ENVIRONMENT} \
        --context environment="$ENVIRONMENT" \
        --require-approval never \
        --outputs-file outputs/database-${ENVIRONMENT}.json

    log_success "Database stack deployed"
}

# Deploy storage stack
deploy_storage() {
    log "Deploying storage stack..."

    cd "$INFRA_DIR"
    cdk deploy CompanyCamStorageStack-${ENVIRONMENT} \
        --context environment="$ENVIRONMENT" \
        --require-approval never \
        --outputs-file outputs/storage-${ENVIRONMENT}.json

    log_success "Storage stack deployed"
}

# Deploy API stack
deploy_api() {
    log "Deploying API stack..."

    cd "$INFRA_DIR"
    cdk deploy CompanyCamApiStack-${ENVIRONMENT} \
        --context environment="$ENVIRONMENT" \
        --require-approval never \
        --outputs-file outputs/api-${ENVIRONMENT}.json

    log_success "API stack deployed"
}

# Deploy monitoring stack
deploy_monitoring() {
    log "Deploying monitoring stack..."

    cd "$INFRA_DIR"
    cdk deploy CompanyCamMonitoringStack-${ENVIRONMENT} \
        --context environment="$ENVIRONMENT" \
        --require-approval never \
        --outputs-file outputs/monitoring-${ENVIRONMENT}.json

    log_success "Monitoring stack deployed"
}

# Save deployment outputs
save_outputs() {
    log "Saving stack outputs..."

    cd "$INFRA_DIR"
    mkdir -p outputs

    # Combine all outputs into a single file
    cat outputs/*-${ENVIRONMENT}.json > outputs/all-${ENVIRONMENT}.json

    # Upload to S3 for reference
    aws s3 cp outputs/all-${ENVIRONMENT}.json \
        s3://companycam-deployments-${ENVIRONMENT}/outputs/$(date +%Y%m%d_%H%M%S).json || true

    log_success "Outputs saved"
}

# Main deployment flow
main() {
    log "=========================================="
    log "Infrastructure Deployment"
    log "Environment: $ENVIRONMENT"
    log "=========================================="

    validate_cdk
    bootstrap_cdk
    install_dependencies
    synthesize_stacks
    deploy_networking
    deploy_database
    deploy_storage
    deploy_api
    deploy_monitoring
    save_outputs

    log_success "=========================================="
    log_success "Infrastructure deployment completed!"
    log_success "=========================================="
}

main "$@"

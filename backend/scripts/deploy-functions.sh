#!/bin/bash

###############################################################################
# deploy-functions.sh - Deploy Lambda functions
#
# Usage: ./deploy-functions.sh [environment]
# Example: ./deploy-functions.sh dev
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
BUILD_DIR="${BACKEND_DIR}/dist"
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

# Clean previous builds
clean_build() {
    log "Cleaning previous builds..."

    rm -rf "$BUILD_DIR"
    mkdir -p "$BUILD_DIR"

    log_success "Build directory cleaned"
}

# Install dependencies
install_dependencies() {
    log "Installing dependencies..."

    cd "$BACKEND_DIR"
    npm ci --production

    log_success "Dependencies installed"
}

# Build Lambda functions
build_functions() {
    log "Building Lambda functions..."

    cd "$BACKEND_DIR"
    npm run build

    log_success "Functions built successfully"
}

# Package Lambda functions
package_functions() {
    log "Packaging Lambda functions..."

    cd "$BACKEND_DIR"

    # Create deployment packages for each function
    for function_dir in src/functions/*/; do
        if [[ -d "$function_dir" ]]; then
            FUNCTION_NAME=$(basename "$function_dir")
            log "Packaging function: $FUNCTION_NAME"

            # Create package directory
            PACKAGE_DIR="${BUILD_DIR}/${FUNCTION_NAME}"
            mkdir -p "$PACKAGE_DIR"

            # Copy compiled code
            cp -r "${BUILD_DIR}/${FUNCTION_NAME}"/* "$PACKAGE_DIR/" || true

            # Copy node_modules (production only)
            if [[ -d "node_modules" ]]; then
                cp -r node_modules "$PACKAGE_DIR/"
            fi

            # Create zip package
            cd "$PACKAGE_DIR"
            zip -r "${BUILD_DIR}/${FUNCTION_NAME}-${TIMESTAMP}.zip" . -q

            log_success "Packaged: ${FUNCTION_NAME}"
        fi
    done

    log_success "All functions packaged"
}

# Upload packages to S3
upload_packages() {
    log "Uploading packages to S3..."

    BUCKET_NAME="companycam-lambda-deployments-${ENVIRONMENT}"
    S3_PREFIX="functions/${TIMESTAMP}"

    # Ensure bucket exists
    if ! aws s3 ls "s3://${BUCKET_NAME}" 2>/dev/null; then
        log "Creating S3 bucket: ${BUCKET_NAME}"
        aws s3 mb "s3://${BUCKET_NAME}"
    fi

    # Upload all packages
    for zip_file in "${BUILD_DIR}"/*.zip; do
        if [[ -f "$zip_file" ]]; then
            FILENAME=$(basename "$zip_file")
            log "Uploading: $FILENAME"

            aws s3 cp "$zip_file" "s3://${BUCKET_NAME}/${S3_PREFIX}/${FILENAME}"
        fi
    done

    log_success "Packages uploaded to S3"
}

# Update Lambda functions
update_lambda_functions() {
    log "Updating Lambda functions in AWS..."

    BUCKET_NAME="companycam-lambda-deployments-${ENVIRONMENT}"
    S3_PREFIX="functions/${TIMESTAMP}"

    # Get list of functions to update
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
        S3_KEY="${S3_PREFIX}/${function_name}-${TIMESTAMP}.zip"

        log "Updating Lambda: $LAMBDA_NAME"

        # Check if function exists
        if aws lambda get-function --function-name "$LAMBDA_NAME" &> /dev/null; then
            # Update existing function
            aws lambda update-function-code \
                --function-name "$LAMBDA_NAME" \
                --s3-bucket "$BUCKET_NAME" \
                --s3-key "$S3_KEY" \
                --publish > /dev/null

            # Wait for update to complete
            aws lambda wait function-updated \
                --function-name "$LAMBDA_NAME"

            log_success "Updated: $LAMBDA_NAME"
        else
            log "Function $LAMBDA_NAME does not exist, skipping..."
        fi
    done

    log_success "All Lambda functions updated"
}

# Update function configuration
update_function_config() {
    log "Updating Lambda function configurations..."

    # Get configuration from Parameter Store
    CONFIG=$(aws ssm get-parameters-by-path \
        --path "/companycam/${ENVIRONMENT}/lambda/" \
        --recursive \
        --with-decryption \
        --query 'Parameters[*].[Name,Value]' \
        --output text)

    # Update environment variables for each function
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

        if aws lambda get-function --function-name "$LAMBDA_NAME" &> /dev/null; then
            log "Updating config for: $LAMBDA_NAME"

            # Update timeout
            aws lambda update-function-configuration \
                --function-name "$LAMBDA_NAME" \
                --timeout 30 \
                --memory-size 512 > /dev/null || true

            log_success "Config updated: $LAMBDA_NAME"
        fi
    done

    log_success "Function configurations updated"
}

# Create function aliases
create_aliases() {
    log "Creating/updating function aliases..."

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

        if aws lambda get-function --function-name "$LAMBDA_NAME" &> /dev/null; then
            # Get latest version
            LATEST_VERSION=$(aws lambda list-versions-by-function \
                --function-name "$LAMBDA_NAME" \
                --query 'Versions[-1].Version' \
                --output text)

            # Create or update alias
            if aws lambda get-alias --function-name "$LAMBDA_NAME" --name "live" &> /dev/null; then
                aws lambda update-alias \
                    --function-name "$LAMBDA_NAME" \
                    --name "live" \
                    --function-version "$LATEST_VERSION" > /dev/null
            else
                aws lambda create-alias \
                    --function-name "$LAMBDA_NAME" \
                    --name "live" \
                    --function-version "$LATEST_VERSION" > /dev/null
            fi

            log_success "Alias updated for: $LAMBDA_NAME (version: $LATEST_VERSION)"
        fi
    done

    log_success "Function aliases updated"
}

# Tag deployments
tag_deployment() {
    log "Tagging deployment..."

    COMMIT_HASH=$(git rev-parse HEAD 2>/dev/null || echo "unknown")
    DEPLOYED_BY=$(git config user.name 2>/dev/null || echo "unknown")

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

        if aws lambda get-function --function-name "$LAMBDA_NAME" &> /dev/null; then
            FUNCTION_ARN=$(aws lambda get-function \
                --function-name "$LAMBDA_NAME" \
                --query 'Configuration.FunctionArn' \
                --output text)

            aws lambda tag-resource \
                --resource "$FUNCTION_ARN" \
                --tags \
                    "Environment=${ENVIRONMENT}" \
                    "DeployedAt=${TIMESTAMP}" \
                    "CommitHash=${COMMIT_HASH}" \
                    "DeployedBy=${DEPLOYED_BY}" > /dev/null || true
        fi
    done

    log_success "Deployment tagged"
}

# Main deployment flow
main() {
    log "=========================================="
    log "Lambda Functions Deployment"
    log "Environment: $ENVIRONMENT"
    log "Timestamp: $TIMESTAMP"
    log "=========================================="

    clean_build
    install_dependencies
    build_functions
    package_functions
    upload_packages
    update_lambda_functions
    update_function_config
    create_aliases
    tag_deployment

    log_success "=========================================="
    log_success "Lambda deployment completed!"
    log_success "=========================================="
}

main "$@"

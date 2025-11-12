#!/bin/bash

# CompanyCam Workers Deployment Script
# Deploys all Lambda workers to AWS

set -e

# Configuration
REGION=${AWS_REGION:-us-east-1}
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
ENVIRONMENT=${ENVIRONMENT:-dev}
STACK_NAME="companycam-workers-${ENVIRONMENT}"

echo "========================================="
echo "CompanyCam Workers Deployment"
echo "========================================="
echo "Region: $REGION"
echo "Account: $ACCOUNT_ID"
echo "Environment: $ENVIRONMENT"
echo "========================================="

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

# Function to print colored output
print_status() {
    echo -e "${GREEN}[✓]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[!]${NC} $1"
}

print_error() {
    echo -e "${RED}[✗]${NC} $1"
}

# Navigate to backend directory
cd "$(dirname "$0")/.."

# Create build directory
print_status "Creating build directory..."
rm -rf build
mkdir -p build

# Install dependencies
print_status "Installing dependencies..."
pip install -r requirements.txt -t build/python --quiet

# Package shared utilities
print_status "Packaging shared utilities..."
cp -r shared build/

# Deploy each worker
deploy_worker() {
    local worker_name=$1
    local worker_dir=$2
    local description=$3
    local memory=${4:-512}
    local timeout=${5:-60}

    print_status "Deploying $worker_name..."

    # Create deployment package
    cd build
    cp -r ../workers/$worker_dir .

    # Create zip file
    zip -r ${worker_name}.zip ${worker_dir} shared python > /dev/null 2>&1

    # Check if function exists
    if aws lambda get-function --function-name $worker_name --region $REGION > /dev/null 2>&1; then
        print_status "Updating existing function: $worker_name"

        aws lambda update-function-code \
            --function-name $worker_name \
            --zip-file fileb://${worker_name}.zip \
            --region $REGION \
            --no-cli-pager > /dev/null

        # Wait for update to complete
        aws lambda wait function-updated \
            --function-name $worker_name \
            --region $REGION

        # Update configuration
        aws lambda update-function-configuration \
            --function-name $worker_name \
            --memory-size $memory \
            --timeout $timeout \
            --region $REGION \
            --no-cli-pager > /dev/null

    else
        print_warning "Function $worker_name does not exist. Please create it first using AWS Console or CDK."
        print_warning "Use the following command as reference:"
        echo ""
        echo "aws lambda create-function \\"
        echo "  --function-name $worker_name \\"
        echo "  --runtime python3.11 \\"
        echo "  --role arn:aws:iam::${ACCOUNT_ID}:role/lambda-execution-role \\"
        echo "  --handler ${worker_dir}/handler.lambda_handler \\"
        echo "  --zip-file fileb://${worker_name}.zip \\"
        echo "  --timeout $timeout \\"
        echo "  --memory-size $memory \\"
        echo "  --description \"$description\" \\"
        echo "  --region $REGION"
        echo ""
    fi

    # Cleanup
    rm -rf $worker_dir
    rm ${worker_name}.zip

    cd ..

    print_status "Deployed $worker_name"
}

# Deploy all workers
echo ""
echo "========================================="
echo "Deploying Workers"
echo "========================================="
echo ""

deploy_worker \
    "companycam-photo-processor-${ENVIRONMENT}" \
    "photo_processor" \
    "Processes S3 photo uploads and dispatches to AI workers" \
    512 \
    60

deploy_worker \
    "companycam-damage-analyzer-${ENVIRONMENT}" \
    "ai_damage_analyzer" \
    "Analyzes photos for damage using OpenAI Vision API" \
    1024 \
    300

deploy_worker \
    "companycam-material-detector-${ENVIRONMENT}" \
    "ai_material_detector" \
    "Detects and counts materials using Replicate API" \
    1024 \
    300

deploy_worker \
    "companycam-volume-estimator-${ENVIRONMENT}" \
    "ai_volume_estimator" \
    "Estimates volumes and measurements from photos" \
    1024 \
    300

deploy_worker \
    "companycam-report-generator-${ENVIRONMENT}" \
    "report_generator" \
    "Generates PDF reports from analysis results" \
    2048 \
    300

deploy_worker \
    "companycam-webhook-dispatcher-${ENVIRONMENT}" \
    "webhook_dispatcher" \
    "Sends webhooks for events" \
    512 \
    30

echo ""
echo "========================================="
echo "Deployment Complete"
echo "========================================="
echo ""

# Cleanup build directory
print_status "Cleaning up..."
rm -rf build

print_status "All workers deployed successfully!"
echo ""
echo "Next steps:"
echo "1. Configure environment variables for each Lambda function"
echo "2. Set up SQS triggers for worker functions"
echo "3. Configure S3 event notification for photo processor"
echo "4. Test each worker function"
echo ""

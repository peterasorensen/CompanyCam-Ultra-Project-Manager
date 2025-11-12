#!/bin/bash

# CompanyCam Infrastructure Destroy Script

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Default environment
ENVIRONMENT=${1:-dev}

echo -e "${RED}================================${NC}"
echo -e "${RED}CompanyCam Infrastructure Destroy${NC}"
echo -e "${RED}================================${NC}"
echo -e "${YELLOW}Environment: ${ENVIRONMENT}${NC}"
echo ""

# Validate environment
if [[ "$ENVIRONMENT" != "dev" && "$ENVIRONMENT" != "prod" ]]; then
    echo -e "${RED}Error: Invalid environment. Use 'dev' or 'prod'${NC}"
    exit 1
fi

# Production protection
if [ "$ENVIRONMENT" == "prod" ]; then
    echo -e "${RED}WARNING: You are about to DESTROY the PRODUCTION environment!${NC}"
    echo -e "${RED}This action is IRREVERSIBLE and will delete all resources!${NC}"
    echo ""
    read -p "Type 'DELETE-PRODUCTION' to confirm: " CONFIRM
    if [ "$CONFIRM" != "DELETE-PRODUCTION" ]; then
        echo -e "${YELLOW}Destroy cancelled${NC}"
        exit 0
    fi

    echo ""
    read -p "Are you absolutely sure? Type 'yes' to proceed: " CONFIRM2
    if [ "$CONFIRM2" != "yes" ]; then
        echo -e "${YELLOW}Destroy cancelled${NC}"
        exit 0
    fi
else
    echo -e "${YELLOW}WARNING: This will destroy all resources in the ${ENVIRONMENT} environment${NC}"
    read -p "Are you sure? (yes/no): " CONFIRM
    if [ "$CONFIRM" != "yes" ]; then
        echo -e "${YELLOW}Destroy cancelled${NC}"
        exit 0
    fi
fi

# Check if AWS credentials are configured
if ! aws sts get-caller-identity &> /dev/null; then
    echo -e "${RED}Error: AWS credentials not configured${NC}"
    exit 1
fi

# Get AWS account and region
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
REGION=$(aws configure get region)

echo ""
echo -e "${GREEN}AWS Account:${NC} $ACCOUNT"
echo -e "${GREEN}AWS Region:${NC} $REGION"
echo ""

# Empty S3 buckets first (to avoid deletion errors)
echo -e "${YELLOW}Emptying S3 buckets...${NC}"
BUCKETS=(
    "${ENVIRONMENT}-companycam-photos-${ACCOUNT}"
    "${ENVIRONMENT}-companycam-videos-${ACCOUNT}"
    "${ENVIRONMENT}-companycam-reports-${ACCOUNT}"
    "${ENVIRONMENT}-companycam-backups-${ACCOUNT}"
)

for BUCKET in "${BUCKETS[@]}"; do
    if aws s3 ls "s3://${BUCKET}" 2>/dev/null; then
        echo -e "${YELLOW}Emptying bucket: ${BUCKET}${NC}"
        aws s3 rm "s3://${BUCKET}" --recursive
        aws s3api delete-bucket --bucket "${BUCKET}" --region "${REGION}" || true
    fi
done

# Destroy CDK stacks in reverse order
echo -e "${YELLOW}Destroying CDK stacks...${NC}"
npx cdk destroy --all \
    --context environment=$ENVIRONMENT \
    --force

echo ""
echo -e "${GREEN}================================${NC}"
echo -e "${GREEN}Destruction Complete!${NC}"
echo -e "${GREEN}================================${NC}"
echo ""
echo -e "${YELLOW}Note: Some resources may be retained based on their RemovalPolicy${NC}"
echo -e "${YELLOW}Check the AWS Console to verify all resources have been deleted${NC}"
echo ""

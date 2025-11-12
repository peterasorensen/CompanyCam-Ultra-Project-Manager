#!/bin/bash

# CompanyCam Infrastructure Deployment Script

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Default environment
ENVIRONMENT=${1:-dev}

echo -e "${GREEN}================================${NC}"
echo -e "${GREEN}CompanyCam Infrastructure Deploy${NC}"
echo -e "${GREEN}================================${NC}"
echo -e "${YELLOW}Environment: ${ENVIRONMENT}${NC}"
echo ""

# Validate environment
if [[ "$ENVIRONMENT" != "dev" && "$ENVIRONMENT" != "prod" ]]; then
    echo -e "${RED}Error: Invalid environment. Use 'dev' or 'prod'${NC}"
    exit 1
fi

# Check if AWS credentials are configured
if ! aws sts get-caller-identity &> /dev/null; then
    echo -e "${RED}Error: AWS credentials not configured${NC}"
    exit 1
fi

# Get AWS account and region
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
REGION=$(aws configure get region)

echo -e "${GREEN}AWS Account:${NC} $ACCOUNT"
echo -e "${GREEN}AWS Region:${NC} $REGION"
echo ""

# Update config files with account ID
CONFIG_FILE="./config/${ENVIRONMENT}.json"
if [ -f "$CONFIG_FILE" ]; then
    # Use temporary file for sed operation
    sed "s/ACCOUNT_ID/$ACCOUNT/g" "$CONFIG_FILE" > "${CONFIG_FILE}.tmp"
    mv "${CONFIG_FILE}.tmp" "$CONFIG_FILE"
    echo -e "${GREEN}Updated configuration with AWS account ID${NC}"
fi

# Install dependencies
echo -e "${YELLOW}Installing dependencies...${NC}"
if [ ! -d "node_modules" ]; then
    npm install
fi

# Build TypeScript
echo -e "${YELLOW}Building TypeScript...${NC}"
npm run build

# Bootstrap CDK (if needed)
echo -e "${YELLOW}Checking CDK bootstrap...${NC}"
if ! aws cloudformation describe-stacks --stack-name CDKToolkit --region $REGION &> /dev/null; then
    echo -e "${YELLOW}Bootstrapping CDK...${NC}"
    npx cdk bootstrap aws://$ACCOUNT/$REGION
fi

# Synthesize CloudFormation templates
echo -e "${YELLOW}Synthesizing CloudFormation templates...${NC}"
npx cdk synth --context environment=$ENVIRONMENT

# Show diff for production
if [ "$ENVIRONMENT" == "prod" ]; then
    echo -e "${YELLOW}Showing changes for production environment...${NC}"
    npx cdk diff --all --context environment=$ENVIRONMENT

    echo ""
    echo -e "${RED}WARNING: You are about to deploy to PRODUCTION!${NC}"
    read -p "Are you sure you want to continue? (yes/no): " CONFIRM
    if [ "$CONFIRM" != "yes" ]; then
        echo -e "${YELLOW}Deployment cancelled${NC}"
        exit 0
    fi
fi

# Deploy all stacks
echo -e "${YELLOW}Deploying all stacks...${NC}"
npx cdk deploy --all \
    --context environment=$ENVIRONMENT \
    --require-approval never \
    --progress events

# Print outputs
echo ""
echo -e "${GREEN}================================${NC}"
echo -e "${GREEN}Deployment Complete!${NC}"
echo -e "${GREEN}================================${NC}"
echo ""
echo -e "${GREEN}Stack Outputs:${NC}"
npx cdk --context environment=$ENVIRONMENT deploy --all --outputs-file ./cdk-outputs.json

if [ -f "./cdk-outputs.json" ]; then
    cat ./cdk-outputs.json
fi

echo ""
echo -e "${GREEN}Next Steps:${NC}"
echo "1. Update your application configuration with the outputs above"
echo "2. Deploy your Lambda function code"
echo "3. Configure your domain and SSL certificates"
echo "4. Set up CI/CD pipeline"
echo "5. Configure monitoring alerts"
echo ""
echo -e "${GREEN}Dashboard:${NC}"
echo "https://console.aws.amazon.com/cloudwatch/home?region=${REGION}#dashboards:name=${ENVIRONMENT}-companycam-dashboard"
echo ""

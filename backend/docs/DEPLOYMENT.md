# CompanyCam Backend Deployment Guide

## Table of Contents

1. [Overview](#overview)
2. [Prerequisites](#prerequisites)
3. [Environment Setup](#environment-setup)
4. [Deployment Methods](#deployment-methods)
5. [CI/CD Pipeline](#cicd-pipeline)
6. [Manual Deployment](#manual-deployment)
7. [Database Migrations](#database-migrations)
8. [Rollback Procedures](#rollback-procedures)
9. [Post-Deployment Verification](#post-deployment-verification)
10. [Troubleshooting](#troubleshooting)

## Overview

The CompanyCam backend uses a combination of AWS services deployed via CDK (Cloud Development Kit) and automated CI/CD pipelines through GitHub Actions. This guide covers all deployment scenarios.

### Architecture Components

- **API Gateway**: RESTful API endpoints
- **Lambda Functions**: Serverless compute for business logic
- **RDS PostgreSQL**: Primary database
- **S3**: Photo and document storage
- **DynamoDB**: Session and cache storage
- **SQS**: Message queues for async processing
- **CloudWatch**: Logging and monitoring

## Prerequisites

### Required Tools

- **Node.js**: v18.x or higher
- **npm**: v9.x or higher
- **AWS CLI**: v2.x configured with appropriate credentials
- **AWS CDK**: v2.x (`npm install -g aws-cdk`)
- **Git**: For version control
- **jq**: For JSON processing in scripts

### AWS Credentials

Configure AWS credentials for each environment:

```bash
# Development
export AWS_ACCESS_KEY_ID=<dev-access-key>
export AWS_SECRET_ACCESS_KEY=<dev-secret-key>
export AWS_REGION=us-east-1

# Production
export AWS_ACCESS_KEY_ID=<prod-access-key>
export AWS_SECRET_ACCESS_KEY=<prod-secret-key>
export AWS_REGION=us-east-1
```

### Required Permissions

Your AWS IAM user/role needs:
- CloudFormation full access
- Lambda full access
- API Gateway full access
- RDS full access
- S3 full access
- DynamoDB full access
- IAM role creation
- CloudWatch Logs access
- Secrets Manager access
- Systems Manager Parameter Store access

## Environment Setup

### 1. Clone Repository

```bash
git clone https://github.com/your-org/companycam-backend.git
cd companycam-backend/backend
```

### 2. Install Dependencies

```bash
npm install
```

### 3. Configure Environment Variables

Copy the example environment file:

```bash
cp .env.example .env
```

Edit `.env` with your environment-specific values:

```bash
# Required variables
NODE_ENV=production
ENVIRONMENT=prod
AWS_REGION=us-east-1
AWS_ACCOUNT_ID=123456789012

# Database (from Secrets Manager)
DB_HOST=your-rds-endpoint.rds.amazonaws.com
DB_NAME=companycam
DB_USER=postgres

# AWS Services
S3_BUCKET_PHOTOS=companycam-photos-prod
S3_BUCKET_DOCUMENTS=companycam-documents-prod
```

### 4. Bootstrap CDK

First-time setup for each AWS account/region:

```bash
cd infrastructure
cdk bootstrap aws://ACCOUNT_ID/REGION
```

## Deployment Methods

### Method 1: Full Automated Deployment (Recommended)

Deploy everything with a single command:

```bash
cd backend
chmod +x scripts/deploy-all.sh
./scripts/deploy-all.sh <environment>
```

Example:
```bash
./scripts/deploy-all.sh dev
./scripts/deploy-all.sh prod
```

This script will:
1. Run tests
2. Deploy infrastructure (CDK stacks)
3. Deploy Lambda functions
4. Run database migrations
5. Execute smoke tests
6. Send notifications

### Method 2: Component-Specific Deployment

Deploy individual components:

#### Infrastructure Only
```bash
./scripts/deploy-infrastructure.sh <environment>
```

#### Lambda Functions Only
```bash
./scripts/deploy-functions.sh <environment>
```

#### Database Migrations Only
```bash
./scripts/deploy-migrations.sh <environment>
```

### Method 3: CI/CD Pipeline (Automated)

Deployments trigger automatically based on git branches:

- **Development**: Push to `develop` branch
- **Production**: Push to `main` branch

```bash
# Development deployment
git checkout develop
git add .
git commit -m "Your changes"
git push origin develop

# Production deployment
git checkout main
git merge develop
git push origin main
```

## CI/CD Pipeline

### GitHub Actions Workflows

#### 1. CI Workflow (`.github/workflows/ci.yml`)

Triggers on: Pull requests and pushes to `main`/`develop`

Steps:
- Lint code
- Type checking
- Run unit tests
- Run integration tests
- Security scanning
- Build Lambda functions
- Validate CDK stacks

#### 2. Deploy to Dev (`.github/workflows/deploy-dev.yml`)

Triggers on: Push to `develop` branch

Steps:
- Run tests
- Deploy infrastructure
- Deploy Lambda functions
- Run migrations
- Execute smoke tests
- Send Slack notification

#### 3. Deploy to Production (`.github/workflows/deploy-prod.yml`)

Triggers on: Push to `main` branch

Steps:
- Manual approval required
- Full test suite
- Backup database
- Deploy infrastructure
- Deploy Lambda functions
- Run migrations
- Execute smoke tests
- Tag release
- Send notifications

#### 4. Database Migrations (`.github/workflows/migrations.yml`)

Triggers on: Manual dispatch

Options:
- Environment: dev, staging, prod
- Action: migrate, rollback, status
- Steps: Number of migrations to rollback

### GitHub Secrets Configuration

Add these secrets in GitHub repository settings:

```
# AWS Credentials
AWS_ACCESS_KEY_ID_DEV
AWS_SECRET_ACCESS_KEY_DEV
AWS_ACCESS_KEY_ID_PROD
AWS_SECRET_ACCESS_KEY_PROD

# Notifications
SLACK_WEBHOOK
PAGERDUTY_INTEGRATION_KEY

# External Services
SNYK_TOKEN
CODECOV_TOKEN
```

## Manual Deployment

### Step 1: Test Locally

```bash
npm run test
npm run lint
npm run type-check
```

### Step 2: Deploy Infrastructure

```bash
cd infrastructure
cdk synth
cdk diff
cdk deploy --all --context environment=prod
```

### Step 3: Build and Deploy Functions

```bash
cd ..
npm run build
npm run package
```

Update each Lambda function:

```bash
aws lambda update-function-code \
  --function-name companycam-prod-auth-service \
  --zip-file fileb://dist/auth-service.zip
```

### Step 4: Run Migrations

```bash
npm run migrations:up
```

### Step 5: Verify Deployment

```bash
./scripts/smoke-tests.sh prod
```

## Database Migrations

### Running Migrations

```bash
# Check migration status
npm run migrations:status

# Run pending migrations
npm run migrations:up

# Rollback last migration
npm run migrations:down

# Rollback specific number of migrations
npm run migrations:down -- --steps=2
```

### Creating New Migrations

```bash
npm run migrations:create -- --name=add_user_preferences
```

### Migration Best Practices

1. **Always test migrations** in dev environment first
2. **Backup production** database before migrations
3. **Write reversible migrations** (up and down)
4. **Test rollback** procedures
5. **Run during low-traffic** periods
6. **Monitor performance** impact

### Via GitHub Actions

Use the migrations workflow:

1. Go to Actions tab in GitHub
2. Select "Database Migrations" workflow
3. Click "Run workflow"
4. Choose environment and action
5. Click "Run workflow" button

## Rollback Procedures

### Automated Rollback

```bash
./scripts/rollback.sh <environment> <component>
```

Components: `all`, `functions`, `infrastructure`, `migrations`

Examples:

```bash
# Rollback Lambda functions
./scripts/rollback.sh prod functions

# Rollback database migrations
./scripts/rollback.sh prod migrations

# Rollback everything
./scripts/rollback.sh prod all
```

### Manual Rollback

#### Lambda Functions

```bash
# List function versions
aws lambda list-versions-by-function \
  --function-name companycam-prod-auth-service

# Update alias to previous version
aws lambda update-alias \
  --function-name companycam-prod-auth-service \
  --name live \
  --function-version 42
```

#### Database

```bash
# Restore from snapshot
aws rds restore-db-instance-from-db-snapshot \
  --db-instance-identifier companycam-prod-restored \
  --db-snapshot-identifier migration-backup-20231111

# Point application to restored instance
```

#### Infrastructure

```bash
cd infrastructure
cdk rollback CompanyCamApiStack-prod
```

## Post-Deployment Verification

### Automated Smoke Tests

```bash
./scripts/smoke-tests.sh <environment>
```

Tests include:
- Health check endpoint
- Database connectivity
- Authentication service
- S3 bucket accessibility
- Lambda function status
- API Gateway endpoints
- CloudWatch logs
- DynamoDB tables
- RDS instance status
- Secrets Manager access

### Manual Verification

#### 1. Check API Health

```bash
curl https://api-prod.companycam.com/health
```

Expected response:
```json
{
  "status": "healthy",
  "timestamp": "2023-11-11T10:30:00Z",
  "version": "1.0.0"
}
```

#### 2. Test Authentication

```bash
curl -X POST https://api-prod.companycam.com/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"test@example.com","password":"test123"}'
```

#### 3. Check CloudWatch Logs

```bash
aws logs tail /aws/lambda/companycam-prod-auth-service --follow
```

#### 4. Verify Database

```bash
psql -h your-rds-endpoint.rds.amazonaws.com -U postgres -d companycam -c "SELECT version();"
```

#### 5. Monitor Metrics

Check CloudWatch dashboard:
- Lambda invocations
- API Gateway requests
- Database connections
- Error rates
- Response times

## Troubleshooting

### Common Issues

#### 1. CDK Deployment Fails

**Error**: "Stack is in UPDATE_ROLLBACK_COMPLETE state"

**Solution**:
```bash
# Delete the stack and redeploy
cdk destroy CompanyCamApiStack-dev
cdk deploy CompanyCamApiStack-dev
```

#### 2. Lambda Function Timeout

**Error**: "Task timed out after 30.00 seconds"

**Solution**:
```bash
# Increase timeout
aws lambda update-function-configuration \
  --function-name companycam-prod-auth-service \
  --timeout 60
```

#### 3. Database Connection Fails

**Error**: "Connection refused"

**Solution**:
- Check security group rules
- Verify VPC configuration
- Confirm database credentials
- Check Parameter Store values

#### 4. Migration Fails

**Error**: "Migration failed: duplicate column"

**Solution**:
```bash
# Rollback failed migration
npm run migrations:down -- --steps=1

# Fix migration file
# Re-run migration
npm run migrations:up
```

#### 5. S3 Access Denied

**Error**: "AccessDenied: Access Denied"

**Solution**:
- Verify IAM role permissions
- Check bucket policy
- Confirm CORS configuration
- Verify bucket name

### Getting Help

1. Check logs:
   ```bash
   aws logs tail /aws/lambda/companycam-prod-auth-service
   ```

2. Review CloudFormation events:
   ```bash
   aws cloudformation describe-stack-events \
     --stack-name CompanyCamApiStack-prod
   ```

3. Check GitHub Actions logs in the Actions tab

4. Contact DevOps team via Slack: `#companycam-devops`

5. Create incident ticket in PagerDuty for production issues

## Deployment Checklist

### Pre-Deployment

- [ ] All tests passing
- [ ] Code reviewed and approved
- [ ] Database migrations tested
- [ ] Environment variables configured
- [ ] Secrets updated in Secrets Manager
- [ ] Backup created (production only)
- [ ] Stakeholders notified
- [ ] Rollback plan prepared

### During Deployment

- [ ] Monitor deployment progress
- [ ] Watch CloudWatch logs
- [ ] Check error rates
- [ ] Verify smoke tests pass
- [ ] Test critical user flows
- [ ] Monitor performance metrics

### Post-Deployment

- [ ] Verify all services healthy
- [ ] Check API responses
- [ ] Monitor error rates for 30 minutes
- [ ] Review CloudWatch alarms
- [ ] Update documentation
- [ ] Notify stakeholders of completion
- [ ] Close deployment ticket

## Deployment Schedule

### Development
- **Frequency**: Multiple times daily
- **Window**: Anytime during business hours
- **Approval**: Not required
- **Notifications**: Slack #dev-deployments

### Staging
- **Frequency**: Daily
- **Window**: 2-4 PM EST
- **Approval**: Team lead
- **Notifications**: Slack #staging-deployments

### Production
- **Frequency**: Weekly (Wednesdays)
- **Window**: 10 PM - 2 AM EST (low traffic)
- **Approval**: Engineering manager + DevOps
- **Notifications**: Slack #prod-deployments, Email to stakeholders

### Emergency Hotfix
- **Window**: Anytime
- **Approval**: On-call engineer + manager
- **Notifications**: PagerDuty, Slack, Email

## Related Documentation

- [Operations Runbook](./OPERATIONS.md)
- [Troubleshooting Guide](./TROUBLESHOOTING.md)
- [Architecture Overview](../README.md)
- [API Documentation](./API.md)

# CompanyCam Backend

Pure AWS CDK serverless backend with 13 API Lambda functions and 6 Python workers.

## Quick Start

```bash
cd infrastructure
npm install
npx cdk bootstrap  # one time
npx cdk deploy --all
```

## Database Setup

```bash
cd database
npm install
npm run migrate
npm run seed
```

## Commands

```bash
# Deploy
npx cdk deploy --all
npx cdk deploy --all --context environment=prod

# View changes
npx cdk diff

# Destroy
npx cdk destroy --all

# Database
cd database
npm run migrate
npm run seed
npm run rollback
```

## API Endpoints

- `POST /auth/login`
- `POST /auth/register`
- `POST /auth/refresh`
- `GET/POST /projects`
- `GET/PUT/DELETE /projects/{id}`
- `GET/POST /photos`
- `GET /photos/{id}`
- `POST /checklists`
- `PUT /checklists/{id}`

## Configuration

Edit `infrastructure/config/dev.json` or `prod.json` for:
- AWS account/region
- VPC settings
- Database config
- Lambda memory/timeout
- API throttling

Secrets: Use `.env` or AWS Secrets Manager

## What's Deployed

- **19 Lambda functions** (13 TypeScript + 6 Python)
- **8 CDK stacks** (Network, Database, Storage, Cache, API, Workers, CDN, Monitoring)
- **VPC** with public/private subnets
- **RDS PostgreSQL** in private subnet
- **3 S3 buckets** (photos, videos, reports)
- **ElastiCache Redis**
- **4 SQS queues** with DLQs
- **CloudFront** CDN
- **CloudWatch** dashboards and alarms

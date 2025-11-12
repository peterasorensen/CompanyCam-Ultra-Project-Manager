# CompanyCam Backend Infrastructure

AWS CDK Infrastructure-as-Code for CompanyCam backend services.

## Architecture Overview

This infrastructure consists of 8 main stacks:

1. **NetworkStack** - VPC, subnets (public/private/isolated), security groups, NAT gateways, VPC flow logs
2. **DatabaseStack** - RDS PostgreSQL 15.4 (Multi-AZ in prod), encrypted with KMS, automated backups, performance insights
3. **StorageStack** - S3 buckets for photos, videos, reports, and backups with lifecycle policies and encryption
4. **CacheStack** - ElastiCache Redis cluster for caching and session management
5. **ApiStack** - API Gateway (REST + WebSocket), Lambda functions, IAM roles
6. **WorkerStack** - Background worker Lambda functions, SQS queues with DLQs for async processing
7. **CdnStack** - CloudFront distribution with WAF, origin access identities, custom cache policies
8. **MonitoringStack** - CloudWatch dashboards, alarms, SNS topics for alerting

## Prerequisites

- Node.js 18+ and npm
- AWS CLI configured with appropriate credentials
- AWS CDK CLI: `npm install -g aws-cdk`
- Appropriate AWS permissions (AdministratorAccess or equivalent)

## Project Structure

```
infrastructure/
├── lib/                    # CDK stack definitions
│   ├── network-stack.ts    # VPC, security groups
│   ├── database-stack.ts   # RDS PostgreSQL
│   ├── storage-stack.ts    # S3 buckets
│   ├── cache-stack.ts      # ElastiCache Redis
│   ├── api-stack.ts        # API Gateway, Lambda
│   ├── worker-stack.ts     # Background workers, SQS
│   ├── cdn-stack.ts        # CloudFront, WAF
│   └── monitoring-stack.ts # CloudWatch, alarms
├── bin/
│   └── app.ts             # CDK app entry point
├── config/
│   ├── dev.json           # Development configuration
│   └── prod.json          # Production configuration
├── scripts/
│   ├── deploy.sh          # Deployment script
│   └── destroy.sh         # Cleanup script
├── package.json
├── tsconfig.json
├── cdk.json
└── README.md
```

## Configuration

Environment-specific configurations are in `config/`:

### Development (`config/dev.json`)
- Single AZ deployment
- Smaller instance sizes
- Shorter backup retention
- Lower costs

### Production (`config/prod.json`)
- Multi-AZ deployment
- Larger instance sizes
- Extended backup retention
- Deletion protection enabled
- Higher performance and availability

## Installation

1. Install dependencies:
```bash
npm install
```

2. Build TypeScript:
```bash
npm run build
```

3. Bootstrap CDK (first time only):
```bash
cdk bootstrap
```

## Deployment

### Quick Deploy (Development)
```bash
./scripts/deploy.sh dev
```

### Quick Deploy (Production)
```bash
./scripts/deploy.sh prod
```

### Manual Deployment

1. Update configuration files with your AWS account ID
2. Synthesize CloudFormation templates:
```bash
npm run synth -- --context environment=dev
```

3. Review changes:
```bash
npm run diff -- --context environment=dev
```

4. Deploy all stacks:
```bash
npm run deploy:dev
# or
npm run deploy:prod
```

### Deploy Specific Stack
```bash
cdk deploy dev-CompanyCam-Network --context environment=dev
```

## Stack Dependencies

Stacks are deployed in the following order:
1. NetworkStack (foundation)
2. DatabaseStack, StorageStack, CacheStack (parallel)
3. ApiStack (requires Network, Storage, Database)
4. WorkerStack (requires Network, Storage, Database, Api)
5. CdnStack (requires Storage, Api)
6. MonitoringStack (requires all other stacks)

## Outputs

After deployment, stack outputs include:
- VPC ID and subnet IDs
- Database endpoint and credentials (Secrets Manager ARN)
- S3 bucket names
- API Gateway URLs
- CloudFront distribution URL
- Cache endpoint
- SQS queue URLs
- CloudWatch dashboard URL

Access outputs:
```bash
aws cloudformation describe-stacks --stack-name dev-CompanyCam-Api --query 'Stacks[0].Outputs'
```

## Security Features

- **VPC Isolation**: Resources in private/isolated subnets
- **Encryption**: KMS encryption for data at rest (S3, RDS, SQS)
- **TLS**: Enforced SSL/TLS for all data in transit
- **IAM**: Least privilege IAM roles and policies
- **Secrets**: Database credentials in AWS Secrets Manager
- **WAF**: CloudFront protected with AWS WAF
- **Security Groups**: Restrictive ingress/egress rules
- **VPC Flow Logs**: Network traffic monitoring

## Monitoring

### CloudWatch Dashboard
Access at: `https://console.aws.amazon.com/cloudwatch/home?region=us-east-1#dashboards:name={env}-companycam-dashboard`

### Alarms
- API 5XX errors
- API latency
- Database CPU utilization
- Database connections
- SQS queue depth
- SQS message age

All alarms send notifications to the configured SNS topic/email.

## Cost Optimization

### Development Environment
- Single NAT Gateway
- Smaller instance types
- Single AZ deployment
- Shorter data retention

### Production Environment
- Multi-AZ for high availability
- Intelligent-Tiering storage class
- Auto-scaling configurations
- Reserved capacity for predictable workloads (consider separately)

## Backup and Disaster Recovery

### RDS Database
- Automated daily backups
- Point-in-time recovery
- Multi-AZ replication (prod)
- 7-day retention (dev), 30-day retention (prod)

### S3 Buckets
- Versioning enabled
- Lifecycle policies for cost optimization
- Cross-region replication (implement separately for prod)

## Cleanup

### Development
```bash
./scripts/destroy.sh dev
```

### Production (Use with caution!)
```bash
./scripts/destroy.sh prod
```

Manual cleanup:
```bash
cdk destroy --all --context environment=dev
```

**Note**: Some resources with `RemovalPolicy.RETAIN` will not be automatically deleted.

## Troubleshooting

### Common Issues

1. **Bootstrap Required**
   ```bash
   cdk bootstrap aws://ACCOUNT-ID/REGION
   ```

2. **S3 Bucket Deletion Fails**
   - Empty buckets manually before destroying
   - Or set `autoDeleteObjects: true` in dev

3. **Stack Dependencies**
   - Deploy stacks in order
   - Use `--all` to deploy all stacks with dependencies

4. **IAM Permissions**
   - Ensure AWS credentials have sufficient permissions
   - Consider using `--profile` for different accounts

### Logs

- CloudWatch Logs: `/aws/lambda/{function-name}`
- VPC Flow Logs: `/aws/vpc/{environment}-companycam`
- API Gateway Logs: `/aws/apigateway/{environment}-companycam-rest-api`

## Development Workflow

1. Make changes to stack definitions in `lib/`
2. Update configuration in `config/` if needed
3. Build: `npm run build`
4. Review changes: `cdk diff --context environment=dev`
5. Deploy: `npm run deploy:dev`
6. Test changes
7. Promote to production: `npm run deploy:prod`

## Environment Variables

Lambda functions automatically receive:
- `ENVIRONMENT`: dev/prod
- `REGION`: AWS region
- `PHOTOS_BUCKET`: Photos S3 bucket name
- `VIDEOS_BUCKET`: Videos S3 bucket name
- `REPORTS_BUCKET`: Reports S3 bucket name
- `DATABASE_SECRET_ARN`: Database credentials secret ARN

Access database credentials:
```typescript
import { SecretsManager } from 'aws-sdk';
const secret = await secretsManager.getSecretValue({
  SecretId: process.env.DATABASE_SECRET_ARN
}).promise();
```

## CI/CD Integration

### GitHub Actions Example
```yaml
- name: Deploy Infrastructure
  run: |
    cd backend/infrastructure
    npm install
    npm run build
    npm run deploy:prod
  env:
    AWS_ACCESS_KEY_ID: ${{ secrets.AWS_ACCESS_KEY_ID }}
    AWS_SECRET_ACCESS_KEY: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
```

## Next Steps

1. **Domain Configuration**: Set up custom domain with Route 53 and ACM
2. **Lambda Code**: Deploy actual Lambda function code (currently using inline placeholders)
3. **Database Schema**: Run migrations to set up database schema
4. **Secrets**: Update database credentials and add API keys
5. **Monitoring**: Subscribe to SNS alarm topics
6. **CI/CD**: Set up automated deployment pipeline
7. **Backups**: Configure cross-region backup replication (prod)
8. **Testing**: Set up integration and load testing

## Support

For issues or questions:
- Check CloudWatch Logs
- Review CloudFormation events
- Contact DevOps team

## License

Proprietary - CompanyCam

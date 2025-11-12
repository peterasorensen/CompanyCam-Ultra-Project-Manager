# Deployment Guide

## Prerequisites

### Required Tools
- Node.js 18.x or later
- npm or yarn
- AWS CLI configured with appropriate credentials
- Serverless Framework CLI: `npm install -g serverless`
- PostgreSQL database (AWS RDS recommended)
- AWS S3 bucket for photo storage

### AWS Services Setup

#### 1. PostgreSQL Database (RDS)
```bash
# Create RDS PostgreSQL instance via AWS Console or CLI
aws rds create-db-instance \
  --db-instance-identifier companycam-db \
  --db-instance-class db.t3.micro \
  --engine postgres \
  --master-username admin \
  --master-user-password YOUR_SECURE_PASSWORD \
  --allocated-storage 20 \
  --vpc-security-group-ids sg-xxxxx \
  --db-subnet-group-name your-subnet-group \
  --backup-retention-period 7 \
  --no-publicly-accessible
```

#### 2. S3 Bucket for Photos
```bash
# Create S3 bucket
aws s3 mb s3://companycam-photos-prod --region us-east-1

# Configure CORS for S3 bucket
aws s3api put-bucket-cors --bucket companycam-photos-prod --cors-configuration file://s3-cors.json
```

Create `s3-cors.json`:
```json
{
  "CORSRules": [
    {
      "AllowedHeaders": ["*"],
      "AllowedMethods": ["GET", "PUT", "POST", "DELETE"],
      "AllowedOrigins": ["*"],
      "ExposeHeaders": ["ETag"]
    }
  ]
}
```

#### 3. VPC Configuration
Ensure your Lambda functions can access RDS:
- Create VPC with private subnets
- Configure security groups to allow Lambda → RDS communication
- NAT Gateway for Lambda internet access

## Environment Setup

### 1. Install Dependencies
```bash
cd backend
npm install
```

### 2. Configure Environment Variables

Create `.env` file for each environment:

**Development (.env.dev)**
```bash
DB_HOST=dev-database.xxxxx.us-east-1.rds.amazonaws.com
DB_PORT=5432
DB_NAME=companycam_dev
DB_USER=admin
DB_PASSWORD=your_dev_password
DB_SSL=true

JWT_SECRET=dev-secret-key-minimum-32-characters
JWT_ACCESS_EXPIRY=15m
JWT_REFRESH_EXPIRY=7d

AWS_REGION=us-east-1
S3_BUCKET=companycam-photos-dev
S3_PRESIGNED_EXPIRY=3600

BCRYPT_SALT_ROUNDS=10
DEBUG=true
```

**Production (.env.prod)**
```bash
DB_HOST=prod-database.xxxxx.us-east-1.rds.amazonaws.com
DB_PORT=5432
DB_NAME=companycam_prod
DB_USER=admin
DB_PASSWORD=your_super_secure_production_password
DB_SSL=true

JWT_SECRET=production-secret-key-use-secure-random-string-minimum-32-chars
JWT_ACCESS_EXPIRY=15m
JWT_REFRESH_EXPIRY=7d

AWS_REGION=us-east-1
S3_BUCKET=companycam-photos-prod
S3_PRESIGNED_EXPIRY=3600

BCRYPT_SALT_ROUNDS=10
DEBUG=false
```

### 3. Database Setup

```bash
# Connect to your PostgreSQL database
psql -h your-rds-endpoint.rds.amazonaws.com -U admin -d companycam

# Run the schema file
\i src/db/schema.sql
```

Or use a database migration tool:
```bash
# Install migration tool
npm install -g db-migrate db-migrate-pg

# Run migrations
db-migrate up
```

## Deployment Process

### Development Environment

```bash
# Build TypeScript
npm run build

# Deploy to dev
serverless deploy --stage dev --env-file .env.dev

# Test endpoints
curl https://xxxxx.execute-api.us-east-1.amazonaws.com/dev/auth/login
```

### Production Environment

```bash
# Run tests
npm test

# Lint code
npm run lint

# Build
npm run build

# Deploy to production
serverless deploy --stage prod --env-file .env.prod
```

### Deploy Individual Functions

```bash
# Deploy single function (faster for updates)
serverless deploy function -f auth-login --stage prod
```

## Post-Deployment

### 1. Verify Deployment

```bash
# List deployed functions
serverless info --stage prod

# View logs
serverless logs -f auth-login --stage prod --tail

# Invoke function directly
serverless invoke -f auth-login --stage prod --data '{"body": "{\"email\":\"test@example.com\",\"password\":\"Test123!\"}"}'
```

### 2. Test API Endpoints

```bash
# Base URL from deployment output
export API_URL="https://xxxxx.execute-api.us-east-1.amazonaws.com/prod"

# Register a user
curl -X POST "$API_URL/auth/register" \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "password": "Test123!",
    "firstName": "Test",
    "lastName": "User",
    "role": "contractor"
  }'

# Login
curl -X POST "$API_URL/auth/login" \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "password": "Test123!"
  }'
```

### 3. Configure CloudWatch Alarms

```bash
# Create alarm for Lambda errors
aws cloudwatch put-metric-alarm \
  --alarm-name companycam-lambda-errors \
  --alarm-description "Alert on Lambda errors" \
  --metric-name Errors \
  --namespace AWS/Lambda \
  --statistic Sum \
  --period 300 \
  --threshold 10 \
  --comparison-operator GreaterThanThreshold \
  --evaluation-periods 1
```

## Monitoring

### CloudWatch Logs

```bash
# View logs for all functions
serverless logs --stage prod --tail

# View logs for specific function
serverless logs -f projects-create --stage prod --tail
```

### CloudWatch Metrics

Monitor these key metrics:
- **Invocations**: Total function invocations
- **Errors**: Failed executions
- **Duration**: Execution time
- **Throttles**: Rate limiting occurrences
- **ConcurrentExecutions**: Parallel executions

### Cost Optimization

1. **Set Reserved Concurrency**: Limit max concurrent executions
2. **Adjust Memory**: Optimize Lambda memory allocation
3. **Enable CloudWatch Logs Retention**: Set log retention period
4. **Use VPC Endpoints**: Reduce NAT Gateway costs

## Rollback

If deployment fails or issues arise:

```bash
# List deployments
serverless deploy list --stage prod

# Rollback to previous version
serverless rollback --timestamp TIMESTAMP --stage prod

# Or rollback single function
serverless rollback function -f auth-login --timestamp TIMESTAMP --stage prod
```

## Security Checklist

- [ ] JWT_SECRET is a strong, random string (minimum 32 characters)
- [ ] Database password is secure and stored in AWS Secrets Manager
- [ ] RDS is not publicly accessible
- [ ] Lambda functions are in VPC with proper security groups
- [ ] S3 bucket has appropriate CORS and access policies
- [ ] CloudWatch logs retention is configured
- [ ] API Gateway has rate limiting configured
- [ ] Environment variables are not committed to git
- [ ] SSL/TLS is enforced for all connections
- [ ] Database connections use SSL

## Troubleshooting

### Common Issues

**1. Lambda can't connect to RDS**
- Verify Lambda is in same VPC as RDS
- Check security group rules
- Verify subnet has route to NAT Gateway

**2. Timeout errors**
- Increase Lambda timeout in serverless.yml
- Optimize database queries
- Add database indexes

**3. Cold start issues**
- Use provisioned concurrency for critical functions
- Optimize bundle size
- Keep dependencies minimal

**4. Permission errors**
- Verify IAM role has required permissions
- Check S3 bucket policies
- Verify RDS security group rules

### Debug Mode

Enable debug logging:
```bash
# Set DEBUG=true in .env
# View detailed logs
serverless logs -f auth-login --stage dev --tail
```

## CI/CD Integration

### GitHub Actions Example

```yaml
name: Deploy to AWS Lambda

on:
  push:
    branches: [main]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - uses: actions/setup-node@v2
        with:
          node-version: '18'
      - run: npm ci
      - run: npm run build
      - run: npm test
      - name: Deploy
        env:
          AWS_ACCESS_KEY_ID: ${{ secrets.AWS_ACCESS_KEY_ID }}
          AWS_SECRET_ACCESS_KEY: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
        run: serverless deploy --stage prod
```

## Maintenance

### Regular Tasks
- Review CloudWatch logs weekly
- Update dependencies monthly
- Backup database daily
- Review AWS costs monthly
- Rotate JWT secrets quarterly
- Update Lambda runtime when new versions available

### Scaling Considerations
- Monitor database connection pool usage
- Add read replicas for heavy read workloads
- Implement caching layer (Redis/ElastiCache)
- Use API Gateway caching
- Consider DynamoDB for high-traffic features

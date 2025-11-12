# CompanyCam Workers - Quick Start Guide

## Prerequisites

1. **AWS Account** with appropriate permissions
2. **Python 3.11** installed
3. **AWS CLI** configured
4. **PostgreSQL Database** (RDS recommended)
5. **API Keys** for OpenAI and Replicate

## 5-Minute Setup

### Step 1: Install Dependencies

```bash
cd backend
pip install -r requirements.txt
```

### Step 2: Configure Environment

```bash
# Copy example environment file
cp .env.example .env

# Edit .env with your values
nano .env
```

Required values:
- `DB_SECRET_NAME` or database credentials
- `DAMAGE_ANALYZER_QUEUE_URL`
- `MATERIAL_DETECTOR_QUEUE_URL`
- `VOLUME_ESTIMATOR_QUEUE_URL`
- `WEBHOOK_QUEUE_URL`
- `REPORTS_S3_BUCKET`

### Step 3: Create AWS Resources

```bash
# Create SQS queues
aws sqs create-queue --queue-name damage-analyzer-queue
aws sqs create-queue --queue-name material-detector-queue
aws sqs create-queue --queue-name volume-estimator-queue
aws sqs create-queue --queue-name webhook-queue

# Create S3 buckets
aws s3 mb s3://companycam-photos
aws s3 mb s3://companycam-reports

# Store API keys in Secrets Manager
aws secretsmanager create-secret \
  --name companycam/openai-api-key \
  --secret-string '{"api_key":"sk-..."}'

aws secretsmanager create-secret \
  --name companycam/replicate-api-key \
  --secret-string '{"api_key":"r8_..."}'
```

### Step 4: Create Database Tables

```sql
-- Run the schema from workers/README.md
-- Connect to your PostgreSQL database and execute:

CREATE TABLE photos (...);
CREATE TABLE ai_damage_analyses (...);
CREATE TABLE ai_material_detections (...);
CREATE TABLE ai_volume_estimations (...);
CREATE TABLE reports (...);
CREATE TABLE webhooks (...);
CREATE TABLE webhook_deliveries (...);
```

See `/backend/workers/README.md` for complete schema.

### Step 5: Deploy Workers

```bash
cd backend/workers
./deploy.sh
```

Or manually create Lambda functions using AWS Console with:
- Runtime: Python 3.11
- Handler: See `lambda-config.json`
- Memory/Timeout: See `lambda-config.json`
- Environment variables: From `.env`

### Step 6: Configure Triggers

**Photo Processor:**
```bash
# Add S3 event notification
aws s3api put-bucket-notification-configuration \
  --bucket companycam-photos \
  --notification-configuration '{
    "LambdaFunctionConfigurations": [{
      "LambdaFunctionArn": "arn:aws:lambda:REGION:ACCOUNT:function:companycam-photo-processor",
      "Events": ["s3:ObjectCreated:*"],
      "Filter": {
        "Key": {
          "FilterRules": [{"Name": "prefix", "Value": "projects/"}]
        }
      }
    }]
  }'
```

**AI Workers & Others:**
- Configure SQS trigger for each worker
- Batch size: 1 (AI workers), 10 (webhook dispatcher)
- Max batching window: 0s (AI workers), 5s (webhook dispatcher)

### Step 7: Test

```bash
# Upload a test photo
aws s3 cp test-photo.jpg s3://companycam-photos/projects/test-project/photos/photo1.jpg

# Check logs
aws logs tail /aws/lambda/companycam-photo-processor --follow

# Verify database
psql -h your-db.rds.amazonaws.com -U postgres -d companycam -c "SELECT * FROM photos;"
```

## Architecture Flow

```
1. Photo uploaded to S3
   ↓
2. Photo Processor triggered
   ↓
3. Creates photo record in DB
   ↓
4. Dispatches to 3 SQS queues:
   ├─→ Damage Analyzer (OpenAI Vision)
   ├─→ Material Detector (Replicate)
   └─→ Volume Estimator (OpenAI Vision)
   ↓
5. Each worker processes and stores results
   ↓
6. Webhook Dispatcher notifies external systems
   ↓
7. Report Generator creates PDF on demand
```

## Worker Functions

| Function | Trigger | Purpose | Duration |
|----------|---------|---------|----------|
| photo_processor | S3 | Orchestrate pipeline | ~5s |
| ai_damage_analyzer | SQS | Detect damage | ~30s |
| ai_material_detector | SQS | Count materials | ~30s |
| ai_volume_estimator | SQS | Measure volumes | ~30s |
| report_generator | SQS | Create PDF | ~10s |
| webhook_dispatcher | SQS | Send webhooks | ~2s |

## Common Issues

### Database Connection Fails
```bash
# Check security group allows Lambda access
# Check Lambda is in same VPC as RDS
# Verify DB credentials in Secrets Manager
```

### OpenAI Rate Limit
```bash
# Workers automatically retry with backoff
# Check DLQ for failed messages
# Consider upgrading OpenAI tier
```

### Photo Processing Timeout
```bash
# Increase Lambda timeout to 300s
# Increase Lambda memory to 1024MB
# Check photo file size
```

### SQS Messages Not Processing
```bash
# Verify Lambda has SQS trigger configured
# Check Lambda execution role has SQS permissions
# Verify queue URLs in environment variables
```

## Monitoring

### CloudWatch Dashboards

Create dashboard with:
- Lambda invocations (all workers)
- Error rates
- Duration metrics
- SQS queue depths
- DLQ message counts

### Alarms

Set up alarms for:
- Error rate > 5%
- Duration > 30s
- Messages in DLQ > 0
- Database connection failures

### Logs

View logs:
```bash
# Photo processor
aws logs tail /aws/lambda/companycam-photo-processor --follow

# Damage analyzer
aws logs tail /aws/lambda/companycam-damage-analyzer --follow

# All workers
aws logs tail /aws/lambda/companycam- --follow
```

## Cost Optimization

1. **Right-size memory**: Start with recommended values, adjust based on metrics
2. **Reserved concurrency**: Set limits to prevent runaway costs
3. **Provisioned concurrency**: Only for latency-critical workers
4. **S3 lifecycle**: Move old photos to Glacier after 90 days
5. **RDS scaling**: Use Aurora Serverless for variable workloads

## Security Checklist

- [ ] API keys in Secrets Manager (not environment variables)
- [ ] Lambda in private subnets
- [ ] Security groups restrict database access
- [ ] S3 buckets have encryption enabled
- [ ] IAM roles follow least privilege
- [ ] CloudWatch logs retention set (7-30 days)
- [ ] VPC endpoints configured
- [ ] Dead letter queues configured

## Production Checklist

- [ ] All environment variables configured
- [ ] Database schema created
- [ ] SQS queues and DLQs created
- [ ] S3 buckets created with encryption
- [ ] API keys stored in Secrets Manager
- [ ] Lambda functions deployed
- [ ] Triggers configured (S3, SQS)
- [ ] IAM roles and policies applied
- [ ] CloudWatch alarms set up
- [ ] Load testing completed
- [ ] Monitoring dashboard created
- [ ] Documentation reviewed
- [ ] Runbook created

## Next Steps

1. **Deploy Infrastructure**: Use provided scripts or AWS Console
2. **Test Pipeline**: Upload test photos and verify processing
3. **Monitor Performance**: Watch CloudWatch metrics and logs
4. **Optimize Costs**: Adjust memory/timeout based on actual usage
5. **Scale Up**: Increase concurrency as needed
6. **Add Features**: Extend workers for new AI capabilities

## Support

- **Documentation**: `/backend/workers/README.md`
- **Configuration**: `/backend/workers/lambda-config.json`
- **Deployment**: `/backend/workers/deploy.sh`
- **Summary**: `/backend/WORKERS_SUMMARY.md`

## Files Overview

```
backend/
├── workers/              # 6 Lambda worker functions
│   ├── photo_processor/      # S3 trigger, orchestration
│   ├── ai_damage_analyzer/   # OpenAI Vision damage detection
│   ├── ai_material_detector/ # Replicate material counting
│   ├── ai_volume_estimator/  # OpenAI Vision measurements
│   ├── report_generator/     # PDF report creation
│   └── webhook_dispatcher/   # Webhook delivery
├── shared/              # Shared utilities (AWS, DB, logging)
├── requirements.txt     # Python dependencies
└── .env.example        # Environment configuration template
```

## Quick Commands

```bash
# Deploy all workers
cd backend/workers && ./deploy.sh

# Update single worker
aws lambda update-function-code \
  --function-name companycam-photo-processor \
  --zip-file fileb://photo_processor.zip

# View logs
aws logs tail /aws/lambda/companycam-photo-processor --follow

# Invoke manually
aws lambda invoke \
  --function-name companycam-photo-processor \
  --payload '{"Records":[...]}' \
  response.json

# Check SQS queue
aws sqs get-queue-attributes \
  --queue-url https://sqs.us-east-1.amazonaws.com/ACCOUNT/damage-analyzer-queue \
  --attribute-names ApproximateNumberOfMessages
```

## Resources

- [AWS Lambda Documentation](https://docs.aws.amazon.com/lambda/)
- [OpenAI Vision API](https://platform.openai.com/docs/guides/vision)
- [Replicate API](https://replicate.com/docs)
- [ReportLab Documentation](https://www.reportlab.com/docs/reportlab-userguide.pdf)

---

**Ready to deploy?** Follow the steps above and your workers will be processing photos in minutes!

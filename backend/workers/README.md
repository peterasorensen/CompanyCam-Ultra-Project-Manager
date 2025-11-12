# CompanyCam Background Workers

Production-ready AWS Lambda background worker functions for photo processing and AI analysis.

## Architecture Overview

The CompanyCam backend uses a distributed event-driven architecture with 6 specialized Lambda workers:

```
S3 Upload → Photo Processor → [Damage Analyzer, Material Detector, Volume Estimator] → Report Generator → Webhook Dispatcher
```

## Workers

### 1. Photo Processor
- **Trigger**: S3 upload event
- **Purpose**: Orchestrates AI processing pipeline
- **Output**: Dispatches jobs to AI workers via SQS

### 2. AI Damage Analyzer
- **Trigger**: SQS message
- **Purpose**: Detects and analyzes damage using OpenAI Vision API
- **Output**: Damage analysis results stored in database

### 3. AI Material Detector
- **Trigger**: SQS message
- **Purpose**: Detects and counts materials using Replicate API
- **Output**: Material counts and classifications

### 4. AI Volume Estimator
- **Trigger**: SQS message
- **Purpose**: Estimates volumes and measurements from photos
- **Output**: Area and volume calculations

### 5. Report Generator
- **Trigger**: SQS message
- **Purpose**: Generates PDF reports from analysis results
- **Output**: PDF report uploaded to S3

### 6. Webhook Dispatcher
- **Trigger**: SQS message
- **Purpose**: Sends webhooks for various events
- **Output**: HTTP POST to registered webhook endpoints

## Directory Structure

```
backend/
├── workers/
│   ├── photo_processor/
│   │   ├── __init__.py
│   │   └── handler.py          # S3 event handler
│   ├── ai_damage_analyzer/
│   │   ├── __init__.py
│   │   └── handler.py          # OpenAI Vision integration
│   ├── ai_material_detector/
│   │   ├── __init__.py
│   │   └── handler.py          # Replicate API integration
│   ├── ai_volume_estimator/
│   │   ├── __init__.py
│   │   └── handler.py          # Volume calculation
│   ├── report_generator/
│   │   ├── __init__.py
│   │   └── handler.py          # PDF generation
│   └── webhook_dispatcher/
│       ├── __init__.py
│       └── handler.py          # Webhook delivery
├── shared/
│   ├── __init__.py
│   ├── aws_clients.py          # AWS SDK clients
│   ├── db.py                   # Database connection
│   └── logger.py               # Structured logging
├── requirements.txt
└── .env.example
```

## Environment Variables

Required environment variables for each worker:

### Database
- `DB_HOST` - PostgreSQL host
- `DB_PORT` - PostgreSQL port (default: 5432)
- `DB_NAME` - Database name
- `DB_USER` - Database user
- `DB_PASSWORD` - Database password
- `DB_SECRET_NAME` - AWS Secrets Manager secret name (alternative to DB_*)

### AWS Services
- `AWS_REGION` - AWS region
- `PHOTOS_S3_BUCKET` - S3 bucket for photos
- `REPORTS_S3_BUCKET` - S3 bucket for reports

### SQS Queues
- `DAMAGE_ANALYZER_QUEUE_URL` - Damage analyzer queue
- `MATERIAL_DETECTOR_QUEUE_URL` - Material detector queue
- `VOLUME_ESTIMATOR_QUEUE_URL` - Volume estimator queue
- `WEBHOOK_QUEUE_URL` - Webhook dispatcher queue

### API Keys (stored in AWS Secrets Manager)
- `OPENAI_API_KEY_SECRET` - OpenAI API key secret name
- `REPLICATE_API_KEY_SECRET` - Replicate API key secret name
- `WEBHOOK_SECRET_NAME` - Webhook signing secret

### Logging
- `LOG_LEVEL` - Log level (DEBUG, INFO, WARNING, ERROR)

## Deployment

### Prerequisites
- Python 3.11
- AWS CLI configured
- IAM permissions for Lambda, S3, SQS, Secrets Manager, RDS

### Install Dependencies

```bash
cd backend
pip install -r requirements.txt -t ./python
```

### Package for Lambda

Each worker needs to be packaged with dependencies:

```bash
# Create deployment package
cd workers/photo_processor
zip -r ../../photo_processor.zip handler.py
cd ../../
zip -r photo_processor.zip shared/ python/
```

### Deploy with AWS CLI

```bash
# Create Lambda function
aws lambda create-function \
  --function-name companycam-photo-processor \
  --runtime python3.11 \
  --role arn:aws:iam::ACCOUNT_ID:role/lambda-execution-role \
  --handler handler.lambda_handler \
  --zip-file fileb://photo_processor.zip \
  --timeout 300 \
  --memory-size 512 \
  --environment Variables="{
    DB_SECRET_NAME=companycam/database,
    DAMAGE_ANALYZER_QUEUE_URL=https://sqs.us-east-1.amazonaws.com/ACCOUNT_ID/damage-analyzer,
    MATERIAL_DETECTOR_QUEUE_URL=https://sqs.us-east-1.amazonaws.com/ACCOUNT_ID/material-detector,
    VOLUME_ESTIMATOR_QUEUE_URL=https://sqs.us-east-1.amazonaws.com/ACCOUNT_ID/volume-estimator
  }"

# Add S3 trigger
aws lambda add-permission \
  --function-name companycam-photo-processor \
  --statement-id s3-trigger \
  --action lambda:InvokeFunction \
  --principal s3.amazonaws.com \
  --source-arn arn:aws:s3:::companycam-photos

# Configure S3 notification
aws s3api put-bucket-notification-configuration \
  --bucket companycam-photos \
  --notification-configuration file://s3-notification.json
```

### Deploy with AWS SAM

See `template.yaml` for SAM deployment configuration.

### Deploy with Terraform

See `terraform/` directory for infrastructure as code.

## Database Schema

Required database tables:

```sql
-- Photos table
CREATE TABLE photos (
    id VARCHAR(255) PRIMARY KEY,
    project_id VARCHAR(255) NOT NULL,
    s3_bucket VARCHAR(255) NOT NULL,
    s3_key VARCHAR(1000) NOT NULL,
    file_size INTEGER,
    etag VARCHAR(255),
    processing_status VARCHAR(50),
    damage_analysis_completed BOOLEAN DEFAULT FALSE,
    material_detection_completed BOOLEAN DEFAULT FALSE,
    volume_estimation_completed BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP NOT NULL,
    updated_at TIMESTAMP NOT NULL
);

-- Damage analyses
CREATE TABLE ai_damage_analyses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    photo_id VARCHAR(255) REFERENCES photos(id),
    project_id VARCHAR(255) NOT NULL,
    damage_detected BOOLEAN,
    damage_types JSONB,
    severity VARCHAR(50),
    affected_areas JSONB,
    urgent_issues JSONB,
    confidence_score DECIMAL(3,2),
    summary TEXT,
    raw_results JSONB,
    created_at TIMESTAMP NOT NULL
);

-- Material detections
CREATE TABLE ai_material_detections (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    photo_id VARCHAR(255) REFERENCES photos(id),
    project_id VARCHAR(255) NOT NULL,
    materials_detected JSONB,
    material_counts JSONB,
    total_objects INTEGER,
    model_used VARCHAR(100),
    confidence_threshold DECIMAL(3,2),
    raw_results JSONB,
    created_at TIMESTAMP NOT NULL
);

-- Volume estimations
CREATE TABLE ai_volume_estimations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    photo_id VARCHAR(255) REFERENCES photos(id),
    project_id VARCHAR(255) NOT NULL,
    measurements JSONB,
    total_area_sqft DECIMAL(10,2),
    total_volume_cuft DECIMAL(10,2),
    total_volume_cuyd DECIMAL(10,2),
    estimation_method VARCHAR(100),
    confidence_score DECIMAL(3,2),
    notes TEXT,
    raw_results JSONB,
    created_at TIMESTAMP NOT NULL
);

-- Reports
CREATE TABLE reports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id VARCHAR(255) NOT NULL,
    report_type VARCHAR(100),
    s3_uri VARCHAR(1000),
    status VARCHAR(50),
    requested_by VARCHAR(255),
    created_at TIMESTAMP NOT NULL
);

-- Webhooks
CREATE TABLE webhooks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id VARCHAR(255),
    url VARCHAR(1000) NOT NULL,
    secret VARCHAR(255),
    events TEXT[],
    active BOOLEAN DEFAULT TRUE,
    retry_config JSONB,
    created_at TIMESTAMP NOT NULL,
    updated_at TIMESTAMP NOT NULL
);

-- Webhook deliveries
CREATE TABLE webhook_deliveries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    webhook_id UUID REFERENCES webhooks(id),
    event_type VARCHAR(100),
    status VARCHAR(50),
    status_code INTEGER,
    attempts INTEGER,
    response_body TEXT,
    error TEXT,
    created_at TIMESTAMP NOT NULL
);
```

## Error Handling

All workers implement:
- Automatic retries (3 attempts with exponential backoff)
- Dead letter queues for failed messages
- Structured error logging
- Database transaction rollbacks
- Graceful degradation

## Monitoring

### CloudWatch Metrics
- Lambda invocations
- Duration
- Error rate
- Throttles
- Dead letter queue depth

### CloudWatch Logs
- Structured JSON logs
- Request/response tracking
- Error stack traces
- Performance metrics

### Alarms
- High error rate (>5%)
- Long duration (>30s)
- DLQ messages
- Database connection failures

## Testing

### Unit Tests
```bash
pytest tests/unit/
```

### Integration Tests
```bash
pytest tests/integration/
```

### Load Tests
```bash
# Simulate high-volume photo uploads
python tests/load_test.py --photos 1000 --concurrent 50
```

## Performance

### Recommended Configuration

| Worker | Memory | Timeout | Concurrency |
|--------|--------|---------|-------------|
| Photo Processor | 512 MB | 60s | 100 |
| Damage Analyzer | 1024 MB | 300s | 10 |
| Material Detector | 1024 MB | 300s | 10 |
| Volume Estimator | 1024 MB | 300s | 10 |
| Report Generator | 2048 MB | 300s | 5 |
| Webhook Dispatcher | 512 MB | 30s | 50 |

### Cost Optimization
- Use reserved concurrency for predictable workloads
- Enable Provisioned Concurrency for latency-sensitive workers
- Configure appropriate memory allocation
- Set DLQ retention to 7 days
- Use S3 Intelligent-Tiering for photos

## Security

### IAM Permissions
Each Lambda requires:
- S3: GetObject, PutObject
- SQS: SendMessage, ReceiveMessage, DeleteMessage
- Secrets Manager: GetSecretValue
- RDS: Connect (via IAM authentication)
- CloudWatch: PutLogEvents

### Secrets Management
- API keys stored in AWS Secrets Manager
- Automatic secret rotation
- VPC endpoints for Secrets Manager access

### Network
- Lambda functions in private subnets
- VPC endpoints for AWS services
- Security groups restrict database access

## Troubleshooting

### Common Issues

**Database connection timeout**
- Check security group rules
- Verify VPC configuration
- Increase connection timeout

**OpenAI API rate limit**
- Implement exponential backoff
- Add jitter to retries
- Consider API key rotation

**Large photos timeout**
- Increase Lambda timeout
- Use presigned URLs with longer expiration
- Implement streaming uploads

**SQS message loss**
- Check DLQ for failed messages
- Verify retention period
- Enable message deduplication

## Support

For issues or questions:
- GitHub: [companycam/backend](https://github.com/companycam/backend)
- Email: support@companycam.com
- Slack: #companycam-backend

## License

Proprietary - CompanyCam Inc.

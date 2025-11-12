# CompanyCam Backend Operations Runbook

## Table of Contents

1. [System Overview](#system-overview)
2. [Daily Operations](#daily-operations)
3. [Monitoring](#monitoring)
4. [Incident Response](#incident-response)
5. [Maintenance Tasks](#maintenance-tasks)
6. [Scaling Operations](#scaling-operations)
7. [Backup & Recovery](#backup--recovery)
8. [Security Operations](#security-operations)
9. [Performance Tuning](#performance-tuning)
10. [Common Procedures](#common-procedures)

## System Overview

### Architecture Components

| Component | Service | Purpose | Health Check |
|-----------|---------|---------|--------------|
| API Gateway | AWS API Gateway | API endpoints | `/health` |
| Authentication | Lambda | User auth | `/health/auth` |
| Projects Service | Lambda | Project management | `/health/projects` |
| Photos Service | Lambda | Photo operations | `/health/photos` |
| Users Service | Lambda | User management | `/health/users` |
| Notifications | Lambda | Alerts & emails | `/health/notifications` |
| Reports Service | Lambda | Report generation | `/health/reports` |
| Database | RDS PostgreSQL | Primary data store | Connection test |
| Cache | Redis/ElastiCache | Session & cache | PING command |
| Photo Storage | S3 | Photo storage | Bucket access |
| Documents | S3 | Document storage | Bucket access |
| Sessions | DynamoDB | User sessions | Table scan |
| Queue | SQS | Async processing | Queue depth |

### Service Dependencies

```
API Gateway
    ├── Authentication Service
    │   ├── RDS (PostgreSQL)
    │   ├── Redis (Sessions)
    │   └── DynamoDB (Tokens)
    ├── Projects Service
    │   ├── RDS (PostgreSQL)
    │   ├── S3 (Photos)
    │   └── SQS (Processing)
    ├── Photos Service
    │   ├── RDS (PostgreSQL)
    │   ├── S3 (Storage)
    │   └── SQS (Processing Queue)
    └── Users Service
        ├── RDS (PostgreSQL)
        └── Redis (Cache)
```

## Daily Operations

### Morning Checklist

**Time**: 9:00 AM EST

```bash
# 1. Check system health
./scripts/smoke-tests.sh prod

# 2. Review overnight logs
aws logs tail /aws/lambda/companycam-prod-auth-service --since 8h

# 3. Check error rates
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Errors \
  --dimensions Name=FunctionName,Value=companycam-prod-auth-service \
  --start-time $(date -u -d '24 hours ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 3600 \
  --statistics Sum

# 4. Review CloudWatch alarms
aws cloudwatch describe-alarms --state-value ALARM

# 5. Check database performance
psql -h $DB_HOST -U $DB_USER -d $DB_NAME -c "
  SELECT pid, query, state, query_start
  FROM pg_stat_activity
  WHERE state != 'idle'
  ORDER BY query_start;
"

# 6. Monitor queue depths
aws sqs get-queue-attributes \
  --queue-url https://sqs.us-east-1.amazonaws.com/ACCOUNT/companycam-prod-photo-processing \
  --attribute-names ApproximateNumberOfMessages
```

### Evening Checklist

**Time**: 5:00 PM EST

```bash
# 1. Review day's metrics
# Check CloudWatch dashboard

# 2. Verify backup completion
aws rds describe-db-snapshots \
  --db-instance-identifier companycam-prod \
  --snapshot-type automated \
  --max-records 1

# 3. Check for pending security updates
aws ssm describe-instance-information \
  --filters "Key=PlatformTypes,Values=Linux"

# 4. Review deployment queue
# Check GitHub Actions for scheduled deployments

# 5. Update on-call log
# Document any incidents or changes
```

## Monitoring

### Key Metrics

#### Lambda Functions

**Invocations**
```bash
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Invocations \
  --dimensions Name=FunctionName,Value=companycam-prod-auth-service \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Sum
```

**Error Rate**
```bash
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Errors \
  --dimensions Name=FunctionName,Value=companycam-prod-auth-service \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Sum
```

**Duration**
```bash
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Duration \
  --dimensions Name=FunctionName,Value=companycam-prod-auth-service \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Average,Maximum
```

#### Database

**Active Connections**
```sql
SELECT count(*) as connections, state
FROM pg_stat_activity
GROUP BY state;
```

**Long Running Queries**
```sql
SELECT pid, now() - query_start as duration, query, state
FROM pg_stat_activity
WHERE state != 'idle'
  AND now() - query_start > interval '5 minutes'
ORDER BY duration DESC;
```

**Database Size**
```sql
SELECT pg_size_pretty(pg_database_size('companycam')) as size;
```

**Table Sizes**
```sql
SELECT schemaname, tablename,
       pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) AS size
FROM pg_tables
WHERE schemaname NOT IN ('pg_catalog', 'information_schema')
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC
LIMIT 10;
```

#### API Gateway

**Request Count**
```bash
aws cloudwatch get-metric-statistics \
  --namespace AWS/ApiGateway \
  --metric-name Count \
  --dimensions Name=ApiName,Value=companycam-prod \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Sum
```

**4XX Errors**
```bash
aws cloudwatch get-metric-statistics \
  --namespace AWS/ApiGateway \
  --metric-name 4XXError \
  --dimensions Name=ApiName,Value=companycam-prod \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Sum
```

**5XX Errors**
```bash
aws cloudwatch get-metric-statistics \
  --namespace AWS/ApiGateway \
  --metric-name 5XXError \
  --dimensions Name=ApiName,Value=companycam-prod \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Sum
```

### CloudWatch Alarms

#### Critical Alarms

1. **High Error Rate**
   - Metric: Lambda Errors > 10 in 5 minutes
   - Action: Page on-call engineer
   - Response: Check logs, investigate root cause

2. **Database CPU High**
   - Metric: RDS CPU > 80% for 10 minutes
   - Action: Send SNS notification
   - Response: Review slow queries, consider scaling

3. **API Gateway 5XX Errors**
   - Metric: 5XX errors > 5 in 5 minutes
   - Action: Page on-call engineer
   - Response: Check Lambda health, review logs

4. **Database Storage Low**
   - Metric: Free storage < 20%
   - Action: Send SNS notification
   - Response: Clean up old data or increase storage

#### Warning Alarms

1. **Lambda Duration High**
   - Metric: Average duration > 5 seconds
   - Action: Send email notification
   - Response: Optimize function code

2. **SQS Queue Depth**
   - Metric: Messages > 1000 for 15 minutes
   - Action: Send SNS notification
   - Response: Scale processing or investigate issues

3. **Database Connections High**
   - Metric: Connections > 80% of max
   - Action: Send email notification
   - Response: Review connection pooling

### Log Analysis

**Search for Errors**
```bash
aws logs filter-log-events \
  --log-group-name /aws/lambda/companycam-prod-auth-service \
  --filter-pattern "ERROR" \
  --start-time $(date -d '1 hour ago' +%s)000
```

**Search for Specific User Activity**
```bash
aws logs filter-log-events \
  --log-group-name /aws/lambda/companycam-prod-auth-service \
  --filter-pattern "userId=12345" \
  --start-time $(date -d '24 hours ago' +%s)000
```

**Export Logs to S3**
```bash
aws logs create-export-task \
  --log-group-name /aws/lambda/companycam-prod-auth-service \
  --from $(date -d '7 days ago' +%s)000 \
  --to $(date +%s)000 \
  --destination companycam-logs-archive \
  --destination-prefix prod/auth-service/
```

## Incident Response

### Severity Levels

| Severity | Impact | Response Time | Examples |
|----------|--------|---------------|----------|
| P1 - Critical | Complete outage | 15 minutes | API down, database unavailable |
| P2 - High | Major degradation | 1 hour | High error rates, slow response |
| P3 - Medium | Partial degradation | 4 hours | Single service issue |
| P4 - Low | Minor issue | 24 hours | Non-critical feature bug |

### P1 Incident Response

**1. Acknowledge Incident**
```bash
# Acknowledge PagerDuty alert
# Post in #incidents Slack channel
```

**2. Assess Impact**
```bash
# Check system health
./scripts/smoke-tests.sh prod

# Review error logs
aws logs tail /aws/lambda/companycam-prod-auth-service --follow

# Check metrics
# Open CloudWatch dashboard
```

**3. Communicate**
```
Slack Message Template:
🚨 P1 INCIDENT DETECTED 🚨
Service: [Service Name]
Impact: [Description]
Status: Investigating
ETA: [Estimate or "Unknown"]
On-call: @engineer-name
```

**4. Mitigate**
```bash
# Option 1: Rollback
./scripts/rollback.sh prod all

# Option 2: Scale up
aws lambda update-function-configuration \
  --function-name companycam-prod-auth-service \
  --reserved-concurrent-executions 1000

# Option 3: Failover database
# (See Backup & Recovery section)
```

**5. Resolve**
```bash
# Verify fix
./scripts/smoke-tests.sh prod

# Monitor for 30 minutes
```

**6. Post-Incident**
- Write incident report
- Schedule post-mortem meeting
- Update runbooks
- Create preventive tasks

### Common Incidents

#### Scenario 1: Lambda Function Timeout

**Symptoms**:
- 502 errors from API Gateway
- "Task timed out" in CloudWatch logs

**Investigation**:
```bash
# Check function duration
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Duration \
  --dimensions Name=FunctionName,Value=companycam-prod-photo-service \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 60 \
  --statistics Maximum
```

**Resolution**:
```bash
# Temporary: Increase timeout
aws lambda update-function-configuration \
  --function-name companycam-prod-photo-service \
  --timeout 60

# Long-term: Optimize code or split into smaller functions
```

#### Scenario 2: Database Connection Pool Exhausted

**Symptoms**:
- "Too many connections" errors
- High connection count in RDS metrics

**Investigation**:
```sql
-- Check active connections
SELECT count(*), state
FROM pg_stat_activity
GROUP BY state;

-- Find connection hogs
SELECT pid, usename, application_name, client_addr, state, query
FROM pg_stat_activity
WHERE state != 'idle'
ORDER BY state;
```

**Resolution**:
```bash
# Temporary: Increase max connections
aws rds modify-db-instance \
  --db-instance-identifier companycam-prod \
  --db-parameter-group-name custom-postgres-params \
  --apply-immediately

# Kill idle connections
psql -c "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE state = 'idle in transaction';"
```

#### Scenario 3: S3 Storage Issues

**Symptoms**:
- Photo upload failures
- 403 Access Denied errors

**Investigation**:
```bash
# Check bucket permissions
aws s3api get-bucket-policy --bucket companycam-photos-prod

# Check IAM role
aws iam get-role --role-name companycam-prod-lambda-role
```

**Resolution**:
```bash
# Update bucket policy
aws s3api put-bucket-policy \
  --bucket companycam-photos-prod \
  --policy file://bucket-policy.json

# Verify CORS configuration
aws s3api get-bucket-cors --bucket companycam-photos-prod
```

## Maintenance Tasks

### Weekly

**Monday - Database Maintenance**
```bash
# Vacuum analyze
psql -c "VACUUM ANALYZE;"

# Check for bloat
psql -c "
SELECT schemaname, tablename,
       pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) as total_size,
       pg_size_pretty(pg_relation_size(schemaname||'.'||tablename)) as table_size
FROM pg_tables
WHERE schemaname NOT IN ('pg_catalog', 'information_schema')
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC
LIMIT 20;
"

# Update statistics
psql -c "ANALYZE;"
```

**Wednesday - Deployment Day**
```bash
# Pre-deployment
- Review pending changes
- Notify stakeholders
- Prepare rollback plan

# Deployment window: 10 PM - 2 AM EST
./scripts/deploy-all.sh prod

# Post-deployment monitoring (30 minutes)
- Watch error rates
- Monitor performance
- Verify critical flows
```

**Friday - Log Cleanup**
```bash
# Export old logs to S3
aws logs create-export-task \
  --log-group-name /aws/lambda/companycam-prod-auth-service \
  --from $(date -d '30 days ago' +%s)000 \
  --to $(date -d '7 days ago' +%s)000 \
  --destination companycam-logs-archive \
  --destination-prefix prod/auth-service/$(date +%Y/%m)/

# Delete old CloudWatch logs (>90 days)
aws logs delete-log-stream \
  --log-group-name /aws/lambda/companycam-prod-auth-service \
  --log-stream-name old-stream-name
```

### Monthly

**First Monday - Security Review**
```bash
# Check for outdated dependencies
npm audit

# Review IAM permissions
aws iam get-account-authorization-details

# Check SSL certificates
aws acm describe-certificate --certificate-arn arn:aws:acm:...

# Review security groups
aws ec2 describe-security-groups --filters Name=group-name,Values=companycam-*
```

**Second Monday - Performance Review**
```bash
# Analyze slow queries
psql -c "
SELECT query, mean_exec_time, calls
FROM pg_stat_statements
ORDER BY mean_exec_time DESC
LIMIT 20;
"

# Review Lambda cold starts
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Duration \
  --dimensions Name=FunctionName,Value=companycam-prod-auth-service \
  --start-time $(date -u -d '30 days ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 86400 \
  --statistics Maximum,Average

# Review cache hit rates
redis-cli INFO stats | grep hit_rate
```

**Third Monday - Cost Optimization**
```bash
# Review AWS costs
aws ce get-cost-and-usage \
  --time-period Start=$(date -d '1 month ago' +%Y-%m-01),End=$(date +%Y-%m-01) \
  --granularity MONTHLY \
  --metrics UnblendedCost \
  --group-by Type=SERVICE

# Check for unused resources
- Unused Lambda functions
- Old snapshots
- Unattached EBS volumes
- Idle RDS instances
```

**Fourth Monday - Backup Verification**
```bash
# Test backup restoration
aws rds restore-db-instance-from-db-snapshot \
  --db-instance-identifier companycam-test-restore \
  --db-snapshot-identifier latest-snapshot

# Verify data integrity
psql -h test-restore-endpoint -c "SELECT COUNT(*) FROM users;"

# Delete test instance
aws rds delete-db-instance \
  --db-instance-identifier companycam-test-restore \
  --skip-final-snapshot
```

## Scaling Operations

### Auto-Scaling Lambda

Lambda auto-scales automatically, but you can set reserved concurrency:

```bash
# Set reserved concurrency
aws lambda put-function-concurrency \
  --function-name companycam-prod-photo-service \
  --reserved-concurrent-executions 100
```

### Scaling RDS

**Vertical Scaling** (Instance size):
```bash
# Modify instance class
aws rds modify-db-instance \
  --db-instance-identifier companycam-prod \
  --db-instance-class db.r6g.2xlarge \
  --apply-immediately
```

**Read Replicas**:
```bash
# Create read replica
aws rds create-db-instance-read-replica \
  --db-instance-identifier companycam-prod-read-1 \
  --source-db-instance-identifier companycam-prod \
  --db-instance-class db.r6g.xlarge
```

### Scaling ElastiCache

```bash
# Add cache nodes
aws elasticache modify-replication-group \
  --replication-group-id companycam-prod \
  --num-cache-clusters 3 \
  --apply-immediately
```

## Backup & Recovery

### Automated Backups

**RDS Automated Backups** (Daily):
```bash
# Check backup retention
aws rds describe-db-instances \
  --db-instance-identifier companycam-prod \
  --query 'DBInstances[0].BackupRetentionPeriod'

# Set retention period
aws rds modify-db-instance \
  --db-instance-identifier companycam-prod \
  --backup-retention-period 30
```

**Manual Snapshots**:
```bash
# Create snapshot
aws rds create-db-snapshot \
  --db-instance-identifier companycam-prod \
  --db-snapshot-identifier companycam-prod-manual-$(date +%Y%m%d)
```

### Restore Procedures

**Point-in-Time Recovery**:
```bash
# Restore to specific time
aws rds restore-db-instance-to-point-in-time \
  --source-db-instance-identifier companycam-prod \
  --target-db-instance-identifier companycam-prod-restored \
  --restore-time 2023-11-11T10:00:00Z
```

**Restore from Snapshot**:
```bash
# Restore from snapshot
aws rds restore-db-instance-from-db-snapshot \
  --db-instance-identifier companycam-prod-restored \
  --db-snapshot-identifier companycam-prod-backup-20231111
```

## Security Operations

### Rotate Secrets

```bash
# Rotate database password
aws secretsmanager rotate-secret \
  --secret-id companycam/prod/database/credentials

# Rotate API keys
aws secretsmanager update-secret \
  --secret-id companycam/prod/api/keys \
  --secret-string '{"api_key":"new-key-value"}'
```

### Review Access Logs

```bash
# CloudTrail logs
aws cloudtrail lookup-events \
  --lookup-attributes AttributeKey=EventName,AttributeValue=ConsoleLogin \
  --start-time $(date -d '7 days ago' +%Y-%m-%d) \
  --max-results 50

# S3 access logs
aws s3 sync s3://companycam-logs/s3-access/ ./s3-logs/
grep "REST.GET" s3-logs/*.log
```

## Common Procedures

### Update Environment Variables

```bash
# Update Lambda environment variables
aws lambda update-function-configuration \
  --function-name companycam-prod-auth-service \
  --environment Variables="{DB_HOST=new-endpoint,NODE_ENV=production}"

# Update Parameter Store
aws ssm put-parameter \
  --name /companycam/prod/api/endpoint \
  --value "https://api.companycam.com" \
  --type String \
  --overwrite
```

### Clear Cache

```bash
# Redis cache
redis-cli FLUSHDB

# CloudFront cache
aws cloudfront create-invalidation \
  --distribution-id E1234567890ABC \
  --paths "/*"
```

### Emergency Contacts

- **On-Call Engineer**: Check PagerDuty
- **DevOps Lead**: John Doe (john@companycam.com)
- **Engineering Manager**: Jane Smith (jane@companycam.com)
- **AWS Support**: 1-800-XXX-XXXX (Premium Support)
- **Slack**: #companycam-incidents

## Related Documentation

- [Deployment Guide](./DEPLOYMENT.md)
- [Troubleshooting Guide](./TROUBLESHOOTING.md)
- [Architecture Overview](../README.md)

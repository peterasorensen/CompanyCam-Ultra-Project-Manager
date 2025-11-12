# CompanyCam Backend Troubleshooting Guide

## Table of Contents

1. [Quick Diagnostics](#quick-diagnostics)
2. [API Gateway Issues](#api-gateway-issues)
3. [Lambda Function Issues](#lambda-function-issues)
4. [Database Issues](#database-issues)
5. [Storage Issues](#storage-issues)
6. [Authentication Issues](#authentication-issues)
7. [Network Issues](#network-issues)
8. [Performance Issues](#performance-issues)
9. [Deployment Issues](#deployment-issues)
10. [Common Error Messages](#common-error-messages)

## Quick Diagnostics

### Health Check Script

Run this first to identify problem areas:

```bash
./scripts/smoke-tests.sh prod
```

### System Status Dashboard

```bash
# Check all critical services
echo "=== Lambda Functions ==="
aws lambda list-functions --query 'Functions[?starts_with(FunctionName, `companycam-prod`)].FunctionName'

echo "=== RDS Status ==="
aws rds describe-db-instances --db-instance-identifier companycam-prod --query 'DBInstances[0].DBInstanceStatus'

echo "=== API Gateway ==="
aws apigateway get-rest-apis --query 'items[?name==`companycam-prod`]'

echo "=== Recent Errors ==="
aws logs filter-log-events \
  --log-group-name /aws/lambda/companycam-prod-auth-service \
  --filter-pattern "ERROR" \
  --start-time $(date -d '1 hour ago' +%s)000 \
  --max-items 10
```

### Quick Log Tail

```bash
# Tail all main services
aws logs tail /aws/lambda/companycam-prod-auth-service --follow &
aws logs tail /aws/lambda/companycam-prod-project-service --follow &
aws logs tail /aws/lambda/companycam-prod-photo-service --follow &
```

## API Gateway Issues

### Problem: 502 Bad Gateway

**Symptoms**:
- Client receives 502 error
- "Internal server error" message

**Possible Causes**:
1. Lambda function timeout
2. Lambda function error
3. Malformed response from Lambda

**Diagnosis**:

```bash
# Check Lambda errors
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Errors \
  --dimensions Name=FunctionName,Value=companycam-prod-auth-service \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Sum

# Check Lambda duration
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Duration \
  --dimensions Name=FunctionName,Value=companycam-prod-auth-service \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Maximum

# Check logs for errors
aws logs filter-log-events \
  --log-group-name /aws/lambda/companycam-prod-auth-service \
  --filter-pattern "ERROR" \
  --start-time $(date -d '15 minutes ago' +%s)000
```

**Solutions**:

```bash
# 1. Increase Lambda timeout
aws lambda update-function-configuration \
  --function-name companycam-prod-auth-service \
  --timeout 30

# 2. Increase Lambda memory (also increases CPU)
aws lambda update-function-configuration \
  --function-name companycam-prod-auth-service \
  --memory-size 1024

# 3. Rollback to previous version
./scripts/rollback.sh prod functions
```

### Problem: 429 Too Many Requests

**Symptoms**:
- Rate limit exceeded errors
- "TooManyRequestsException"

**Diagnosis**:

```bash
# Check API Gateway throttling
aws apigateway get-usage \
  --usage-plan-id <usage-plan-id> \
  --start-date $(date -d '1 day ago' +%Y-%m-%d) \
  --end-date $(date +%Y-%m-%d)

# Check concurrent Lambda executions
aws lambda get-function-concurrency \
  --function-name companycam-prod-auth-service
```

**Solutions**:

```bash
# 1. Increase API Gateway throttling limits
aws apigateway update-usage-plan \
  --usage-plan-id <usage-plan-id> \
  --patch-operations op=replace,path=/throttle/rateLimit,value=2000

# 2. Increase Lambda reserved concurrency
aws lambda put-function-concurrency \
  --function-name companycam-prod-auth-service \
  --reserved-concurrent-executions 200

# 3. Implement request queuing on client side
```

### Problem: CORS Errors

**Symptoms**:
- "No 'Access-Control-Allow-Origin' header"
- OPTIONS requests failing

**Diagnosis**:

```bash
# Test CORS headers
curl -X OPTIONS https://api.companycam.com/auth/login \
  -H "Origin: https://app.companycam.com" \
  -H "Access-Control-Request-Method: POST" \
  -v

# Check API Gateway CORS configuration
aws apigateway get-method \
  --rest-api-id <api-id> \
  --resource-id <resource-id> \
  --http-method OPTIONS
```

**Solutions**:

Update CORS configuration in CDK:

```typescript
// infrastructure/lib/api-stack.ts
api.root.addCorsPreflight({
  allowOrigins: ['https://app.companycam.com'],
  allowMethods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
  allowHeaders: ['Content-Type', 'Authorization'],
  allowCredentials: true,
});
```

Deploy changes:
```bash
cd infrastructure
cdk deploy CompanyCamApiStack-prod
```

## Lambda Function Issues

### Problem: Function Timeout

**Symptoms**:
- "Task timed out after X seconds"
- 502 errors from API Gateway

**Diagnosis**:

```bash
# Find slow invocations
aws logs filter-log-events \
  --log-group-name /aws/lambda/companycam-prod-photo-service \
  --filter-pattern "Task timed out" \
  --start-time $(date -d '1 hour ago' +%s)000

# Check average duration
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Duration \
  --dimensions Name=FunctionName,Value=companycam-prod-photo-service \
  --start-time $(date -u -d '24 hours ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 3600 \
  --statistics Average,Maximum
```

**Solutions**:

```bash
# 1. Increase timeout (temporary)
aws lambda update-function-configuration \
  --function-name companycam-prod-photo-service \
  --timeout 60

# 2. Increase memory (also increases CPU)
aws lambda update-function-configuration \
  --function-name companycam-prod-photo-service \
  --memory-size 2048

# 3. Enable X-Ray for detailed tracing
aws lambda update-function-configuration \
  --function-name companycam-prod-photo-service \
  --tracing-config Mode=Active
```

### Problem: Cold Start Issues

**Symptoms**:
- First request very slow
- High P99 latency

**Diagnosis**:

```bash
# Check init duration
aws logs filter-log-events \
  --log-group-name /aws/lambda/companycam-prod-auth-service \
  --filter-pattern "Init Duration" \
  --start-time $(date -d '1 hour ago' +%s)000

# Monitor cold starts
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Duration \
  --dimensions Name=FunctionName,Value=companycam-prod-auth-service \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 60 \
  --statistics Maximum
```

**Solutions**:

```bash
# 1. Enable provisioned concurrency
aws lambda put-provisioned-concurrency-config \
  --function-name companycam-prod-auth-service \
  --provisioned-concurrent-executions 5 \
  --qualifier live

# 2. Reduce package size
# - Remove unused dependencies
# - Use Lambda layers for common libraries
# - Minimize bundle size

# 3. Keep functions warm with scheduled pings
aws events put-rule \
  --name keep-lambda-warm \
  --schedule-expression "rate(5 minutes)"
```

### Problem: Out of Memory

**Symptoms**:
- "Runtime exited with error: signal: killed"
- "Process exited before completing request"

**Diagnosis**:

```bash
# Check memory usage in logs
aws logs filter-log-events \
  --log-group-name /aws/lambda/companycam-prod-report-service \
  --filter-pattern "Memory Size" \
  --start-time $(date -d '1 hour ago' +%s)000 \
  --max-items 10
```

**Solutions**:

```bash
# Increase memory allocation
aws lambda update-function-configuration \
  --function-name companycam-prod-report-service \
  --memory-size 3008

# Monitor memory usage after change
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name MemoryUtilization \
  --dimensions Name=FunctionName,Value=companycam-prod-report-service \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Maximum
```

## Database Issues

### Problem: Connection Pool Exhausted

**Symptoms**:
- "Too many connections"
- "FATAL: remaining connection slots are reserved"

**Diagnosis**:

```sql
-- Check current connections
SELECT count(*) as total_connections,
       state,
       usename
FROM pg_stat_activity
GROUP BY state, usename
ORDER BY total_connections DESC;

-- Find idle connections
SELECT pid, usename, application_name, client_addr, state, state_change
FROM pg_stat_activity
WHERE state = 'idle'
ORDER BY state_change;

-- Check max connections setting
SHOW max_connections;
```

**Solutions**:

```bash
# 1. Increase max_connections (requires restart)
aws rds modify-db-parameter-group \
  --db-parameter-group-name companycam-prod-params \
  --parameters "ParameterName=max_connections,ParameterValue=200,ApplyMethod=immediate"

# Reboot instance
aws rds reboot-db-instance --db-instance-identifier companycam-prod

# 2. Kill idle connections
psql -h $DB_HOST -U $DB_USER -d $DB_NAME -c "
  SELECT pg_terminate_backend(pid)
  FROM pg_stat_activity
  WHERE state = 'idle'
    AND state_change < now() - interval '5 minutes';
"

# 3. Reduce connection pool size in Lambda
# Update Lambda environment variable: DB_POOL_MAX=5
aws lambda update-function-configuration \
  --function-name companycam-prod-auth-service \
  --environment Variables="{DB_POOL_MAX=5}"
```

### Problem: Slow Queries

**Symptoms**:
- High database CPU
- Slow API responses
- Timeout errors

**Diagnosis**:

```sql
-- Find slow queries
SELECT pid, now() - query_start as duration, query, state
FROM pg_stat_activity
WHERE state != 'idle'
  AND now() - query_start > interval '5 seconds'
ORDER BY duration DESC;

-- Check query statistics
SELECT query,
       calls,
       total_exec_time,
       mean_exec_time,
       max_exec_time
FROM pg_stat_statements
ORDER BY mean_exec_time DESC
LIMIT 20;

-- Check missing indexes
SELECT schemaname, tablename, attname, n_distinct, correlation
FROM pg_stats
WHERE schemaname = 'public'
  AND n_distinct > 100
  AND correlation < 0.1;
```

**Solutions**:

```sql
-- 1. Add missing indexes
CREATE INDEX CONCURRENTLY idx_photos_project_id ON photos(project_id);
CREATE INDEX CONCURRENTLY idx_projects_user_id ON projects(user_id);

-- 2. Analyze tables
ANALYZE photos;
ANALYZE projects;

-- 3. Vacuum tables
VACUUM ANALYZE photos;

-- 4. Update statistics
ANALYZE;
```

### Problem: Disk Space Full

**Symptoms**:
- "No space left on device"
- Cannot write to database

**Diagnosis**:

```bash
# Check RDS storage
aws rds describe-db-instances \
  --db-instance-identifier companycam-prod \
  --query 'DBInstances[0].[AllocatedStorage,MaxAllocatedStorage]'

# Check storage CloudWatch metrics
aws cloudwatch get-metric-statistics \
  --namespace AWS/RDS \
  --metric-name FreeStorageSpace \
  --dimensions Name=DBInstanceIdentifier,Value=companycam-prod \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Minimum
```

```sql
-- Find largest tables
SELECT schemaname, tablename,
       pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) AS size
FROM pg_tables
WHERE schemaname NOT IN ('pg_catalog', 'information_schema')
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC
LIMIT 10;

-- Check for bloat
SELECT schemaname, tablename,
       pg_size_pretty(pg_relation_size(schemaname||'.'||tablename)) as size
FROM pg_tables
WHERE schemaname = 'public'
ORDER BY pg_relation_size(schemaname||'.'||tablename) DESC;
```

**Solutions**:

```bash
# 1. Increase allocated storage
aws rds modify-db-instance \
  --db-instance-identifier companycam-prod \
  --allocated-storage 500 \
  --apply-immediately

# 2. Enable storage autoscaling
aws rds modify-db-instance \
  --db-instance-identifier companycam-prod \
  --max-allocated-storage 1000
```

```sql
-- 3. Clean up old data
DELETE FROM audit_logs WHERE created_at < NOW() - INTERVAL '90 days';
DELETE FROM sessions WHERE expires_at < NOW();

-- 4. Vacuum full (requires downtime)
VACUUM FULL;
```

### Problem: Deadlocks

**Symptoms**:
- "Deadlock detected"
- Transactions timing out

**Diagnosis**:

```sql
-- Check for locks
SELECT
  blocked_locks.pid AS blocked_pid,
  blocked_activity.usename AS blocked_user,
  blocking_locks.pid AS blocking_pid,
  blocking_activity.usename AS blocking_user,
  blocked_activity.query AS blocked_statement,
  blocking_activity.query AS blocking_statement
FROM pg_catalog.pg_locks blocked_locks
JOIN pg_catalog.pg_stat_activity blocked_activity ON blocked_activity.pid = blocked_locks.pid
JOIN pg_catalog.pg_locks blocking_locks
  ON blocking_locks.locktype = blocked_locks.locktype
  AND blocking_locks.database IS NOT DISTINCT FROM blocked_locks.database
  AND blocking_locks.relation IS NOT DISTINCT FROM blocked_locks.relation
  AND blocking_locks.page IS NOT DISTINCT FROM blocked_locks.page
  AND blocking_locks.tuple IS NOT DISTINCT FROM blocked_locks.tuple
  AND blocking_locks.virtualxid IS NOT DISTINCT FROM blocked_locks.virtualxid
  AND blocking_locks.transactionid IS NOT DISTINCT FROM blocked_locks.transactionid
  AND blocking_locks.classid IS NOT DISTINCT FROM blocked_locks.classid
  AND blocking_locks.objid IS NOT DISTINCT FROM blocked_locks.objid
  AND blocking_locks.objsubid IS NOT DISTINCT FROM blocked_locks.objsubid
  AND blocking_locks.pid != blocked_locks.pid
JOIN pg_catalog.pg_stat_activity blocking_activity ON blocking_activity.pid = blocking_locks.pid
WHERE NOT blocked_locks.granted;
```

**Solutions**:

```sql
-- 1. Kill blocking query
SELECT pg_terminate_backend(<blocking_pid>);

-- 2. Review and optimize transaction order in code
-- Ensure all transactions acquire locks in same order

-- 3. Reduce transaction duration
-- Break large transactions into smaller ones

-- 4. Use SELECT FOR UPDATE NOWAIT
SELECT * FROM projects WHERE id = 123 FOR UPDATE NOWAIT;
```

## Storage Issues

### Problem: S3 Upload Failures

**Symptoms**:
- "Access Denied" errors
- Upload timeouts
- 403 Forbidden

**Diagnosis**:

```bash
# Check bucket policy
aws s3api get-bucket-policy --bucket companycam-photos-prod

# Check bucket ACL
aws s3api get-bucket-acl --bucket companycam-photos-prod

# Check IAM role permissions
aws iam get-role-policy \
  --role-name companycam-prod-lambda-role \
  --policy-name S3AccessPolicy

# Test upload
aws s3 cp test.jpg s3://companycam-photos-prod/test/test.jpg
```

**Solutions**:

```bash
# 1. Update bucket policy
aws s3api put-bucket-policy \
  --bucket companycam-photos-prod \
  --policy file://s3-bucket-policy.json

# 2. Update IAM role
aws iam put-role-policy \
  --role-name companycam-prod-lambda-role \
  --policy-name S3AccessPolicy \
  --policy-document file://s3-iam-policy.json

# 3. Check CORS configuration
aws s3api put-bucket-cors \
  --bucket companycam-photos-prod \
  --cors-configuration file://cors.json
```

### Problem: S3 High Latency

**Symptoms**:
- Slow photo loads
- Upload timeouts

**Diagnosis**:

```bash
# Check S3 request metrics
aws cloudwatch get-metric-statistics \
  --namespace AWS/S3 \
  --metric-name FirstByteLatency \
  --dimensions Name=BucketName,Value=companycam-photos-prod \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Average,Maximum

# Test direct access
time aws s3 cp s3://companycam-photos-prod/test.jpg ./test.jpg
```

**Solutions**:

```bash
# 1. Enable Transfer Acceleration
aws s3api put-bucket-accelerate-configuration \
  --bucket companycam-photos-prod \
  --accelerate-configuration Status=Enabled

# 2. Use CloudFront for distribution
# Create CloudFront distribution pointing to S3

# 3. Enable S3 intelligent tiering
aws s3api put-bucket-intelligent-tiering-configuration \
  --bucket companycam-photos-prod \
  --id Archive \
  --intelligent-tiering-configuration file://tiering.json

# 4. Optimize file sizes
# Compress images before upload
# Use appropriate image formats (WebP, AVIF)
```

## Authentication Issues

### Problem: JWT Token Expired

**Symptoms**:
- "Token expired" errors
- 401 Unauthorized

**Diagnosis**:

```bash
# Check token expiration in logs
aws logs filter-log-events \
  --log-group-name /aws/lambda/companycam-prod-auth-service \
  --filter-pattern "token expired" \
  --start-time $(date -d '1 hour ago' +%s)000
```

**Solutions**:

```bash
# 1. Increase token expiration (if appropriate)
aws ssm put-parameter \
  --name /companycam/prod/jwt/expiration \
  --value "24h" \
  --type String \
  --overwrite

# 2. Implement token refresh mechanism
# Client should refresh token before expiration

# 3. Check server time sync
aws lambda invoke \
  --function-name companycam-prod-auth-service \
  --payload '{"action":"checkTime"}' \
  response.json
```

### Problem: Session Issues

**Symptoms**:
- Users logged out unexpectedly
- Session not persisting

**Diagnosis**:

```bash
# Check DynamoDB session table
aws dynamodb scan \
  --table-name companycam-prod-sessions \
  --limit 10

# Check Redis (if using Redis for sessions)
redis-cli -h $REDIS_HOST INFO keyspace
redis-cli -h $REDIS_HOST TTL session:12345
```

**Solutions**:

```bash
# 1. Increase session TTL
aws ssm put-parameter \
  --name /companycam/prod/session/ttl \
  --value "86400" \
  --type String \
  --overwrite

# 2. Check DynamoDB TTL settings
aws dynamodb describe-time-to-live \
  --table-name companycam-prod-sessions

# 3. Enable DynamoDB auto-scaling
aws application-autoscaling register-scalable-target \
  --service-namespace dynamodb \
  --resource-id table/companycam-prod-sessions \
  --scalable-dimension dynamodb:table:ReadCapacityUnits \
  --min-capacity 5 \
  --max-capacity 100
```

## Network Issues

### Problem: VPC Connectivity

**Symptoms**:
- Lambda can't reach RDS
- Timeout connecting to database

**Diagnosis**:

```bash
# Check Lambda VPC configuration
aws lambda get-function-configuration \
  --function-name companycam-prod-auth-service \
  --query 'VpcConfig'

# Check security groups
aws ec2 describe-security-groups \
  --group-ids sg-xxxxx

# Check network ACLs
aws ec2 describe-network-acls \
  --filters "Name=vpc-id,Values=vpc-xxxxx"
```

**Solutions**:

```bash
# 1. Update security group rules
aws ec2 authorize-security-group-ingress \
  --group-id sg-rds-xxxxx \
  --protocol tcp \
  --port 5432 \
  --source-group sg-lambda-xxxxx

# 2. Check route tables
aws ec2 describe-route-tables \
  --filters "Name=vpc-id,Values=vpc-xxxxx"

# 3. Enable VPC Flow Logs
aws ec2 create-flow-logs \
  --resource-type VPC \
  --resource-ids vpc-xxxxx \
  --traffic-type ALL \
  --log-destination-type cloud-watch-logs \
  --log-group-name /aws/vpc/companycam-prod
```

### Problem: NAT Gateway Issues

**Symptoms**:
- Lambda can't reach internet
- External API calls failing

**Diagnosis**:

```bash
# Check NAT Gateway status
aws ec2 describe-nat-gateways \
  --filter "Name=vpc-id,Values=vpc-xxxxx"

# Check route tables
aws ec2 describe-route-tables \
  --filters "Name=vpc-id,Values=vpc-xxxxx" \
  --query 'RouteTables[*].[RouteTableId,Routes]'
```

**Solutions**:

```bash
# 1. Create NAT Gateway if missing
aws ec2 create-nat-gateway \
  --subnet-id subnet-xxxxx \
  --allocation-id eipalloc-xxxxx

# 2. Update route table
aws ec2 create-route \
  --route-table-id rtb-xxxxx \
  --destination-cidr-block 0.0.0.0/0 \
  --nat-gateway-id nat-xxxxx
```

## Performance Issues

### Problem: High Latency

**Symptoms**:
- Slow API responses
- Timeouts

**Diagnosis**:

```bash
# Check API Gateway latency
aws cloudwatch get-metric-statistics \
  --namespace AWS/ApiGateway \
  --metric-name IntegrationLatency \
  --dimensions Name=ApiName,Value=companycam-prod \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Average,Maximum

# Check Lambda duration
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Duration \
  --dimensions Name=FunctionName,Value=companycam-prod-auth-service \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Average,p99

# Enable X-Ray tracing
aws lambda update-function-configuration \
  --function-name companycam-prod-auth-service \
  --tracing-config Mode=Active
```

**Solutions**:

```bash
# 1. Implement caching
# - Add Redis caching layer
# - Enable API Gateway caching
aws apigateway update-stage \
  --rest-api-id <api-id> \
  --stage-name prod \
  --patch-operations op=replace,path=/cacheClusterEnabled,value=true

# 2. Optimize database queries
# - Add indexes
# - Use connection pooling
# - Implement query caching

# 3. Use CDN for static assets
# - CloudFront distribution
# - S3 transfer acceleration

# 4. Increase Lambda memory
aws lambda update-function-configuration \
  --function-name companycam-prod-auth-service \
  --memory-size 1024
```

## Deployment Issues

### Problem: CDK Deployment Fails

**Symptoms**:
- Stack in UPDATE_ROLLBACK_COMPLETE
- CloudFormation errors

**Diagnosis**:

```bash
# Check stack status
aws cloudformation describe-stacks \
  --stack-name CompanyCamApiStack-prod

# Check stack events
aws cloudformation describe-stack-events \
  --stack-name CompanyCamApiStack-prod \
  --max-items 20

# View specific resource errors
aws cloudformation describe-stack-resource \
  --stack-name CompanyCamApiStack-prod \
  --logical-resource-id AuthServiceFunction
```

**Solutions**:

```bash
# 1. Delete and recreate stack
aws cloudformation delete-stack --stack-name CompanyCamApiStack-prod
# Wait for deletion
aws cloudformation wait stack-delete-complete --stack-name CompanyCamApiStack-prod
# Redeploy
cd infrastructure
cdk deploy CompanyCamApiStack-prod

# 2. Manual intervention
# Fix resource in AWS Console
# Continue update
aws cloudformation continue-update-rollback --stack-name CompanyCamApiStack-prod

# 3. Check CDK diff
cdk diff CompanyCamApiStack-prod
```

### Problem: Migration Failure

**Symptoms**:
- Migration script errors
- Database schema mismatch

**Diagnosis**:

```bash
# Check migration status
npm run migrations:status

# Check migration logs
aws logs filter-log-events \
  --log-group-name /aws/lambda/companycam-prod-migrations \
  --filter-pattern "ERROR" \
  --start-time $(date -d '1 hour ago' +%s)000
```

**Solutions**:

```bash
# 1. Rollback migration
npm run migrations:down -- --steps=1

# 2. Fix migration file
# Edit migration file
# Test locally

# 3. Re-run migration
npm run migrations:up

# 4. Manual fix if needed
psql -h $DB_HOST -U $DB_USER -d $DB_NAME -f fix-schema.sql
```

## Common Error Messages

### "ValidationException: Stack is in UPDATE_ROLLBACK_COMPLETE state"

```bash
aws cloudformation delete-stack --stack-name <stack-name>
aws cloudformation wait stack-delete-complete --stack-name <stack-name>
cdk deploy <stack-name>
```

### "ResourceConflictException: The function could not be updated"

```bash
# Wait for function to become active
aws lambda wait function-active --function-name <function-name>
# Retry update
```

### "Rate exceeded"

```bash
# Wait and retry with exponential backoff
sleep 30
# Retry operation
```

### "Unable to connect to the database"

```bash
# Check security group
# Verify database is running
aws rds describe-db-instances --db-instance-identifier companycam-prod
# Check credentials in Secrets Manager
aws secretsmanager get-secret-value --secret-id companycam/prod/database/credentials
```

## Emergency Procedures

### Complete System Outage

1. **Assess Scope**
   ```bash
   ./scripts/smoke-tests.sh prod
   ```

2. **Check Recent Changes**
   ```bash
   git log --oneline -10
   aws cloudformation describe-stack-events --stack-name CompanyCamApiStack-prod --max-items 20
   ```

3. **Rollback**
   ```bash
   ./scripts/rollback.sh prod all
   ```

4. **Verify Recovery**
   ```bash
   ./scripts/smoke-tests.sh prod
   ```

5. **Communicate**
   - Post in #incidents
   - Update status page
   - Notify stakeholders

### Database Recovery

1. **Stop Application Traffic**
   ```bash
   # Disable API Gateway
   aws apigateway update-stage \
     --rest-api-id <api-id> \
     --stage-name prod \
     --patch-operations op=replace,path=/throttle/rateLimit,value=0
   ```

2. **Restore Database**
   ```bash
   aws rds restore-db-instance-from-db-snapshot \
     --db-instance-identifier companycam-prod-restored \
     --db-snapshot-identifier <snapshot-id>
   ```

3. **Update Endpoint**
   ```bash
   aws ssm put-parameter \
     --name /companycam/prod/database/host \
     --value <new-endpoint> \
     --overwrite
   ```

4. **Re-enable Traffic**
   ```bash
   aws apigateway update-stage \
     --rest-api-id <api-id> \
     --stage-name prod \
     --patch-operations op=replace,path=/throttle/rateLimit,value=1000
   ```

## Getting Help

1. **Check Logs**: CloudWatch Logs, X-Ray traces
2. **Review Metrics**: CloudWatch dashboards
3. **Search Documentation**: This guide, AWS docs
4. **Ask Team**: #companycam-devops Slack channel
5. **AWS Support**: Open support ticket
6. **Escalate**: Page on-call engineer via PagerDuty

## Related Documentation

- [Deployment Guide](./DEPLOYMENT.md)
- [Operations Runbook](./OPERATIONS.md)
- [Architecture Overview](../README.md)

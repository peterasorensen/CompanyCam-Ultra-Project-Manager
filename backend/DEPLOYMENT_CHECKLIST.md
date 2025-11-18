# Deployment Checklist for Upload-and-Infer Function

## Pre-Deployment

- [ ] Verify Roboflow API key is available
- [ ] Check that S3 bucket exists and has correct permissions
- [ ] Ensure PostgreSQL database is accessible
- [ ] Review current database schema version

## Database Migration

- [ ] Backup the database before migration
  ```bash
  pg_dump -h YOUR_DB_HOST -U YOUR_DB_USER -d companycam > backup_$(date +%Y%m%d).sql
  ```

- [ ] Run the migration
  ```bash
  cd backend/database/migrations
  psql -h YOUR_DB_HOST -U YOUR_DB_USER -d companycam -f 002_add_checklist_id_to_photos.sql
  ```

- [ ] Verify the migration
  ```sql
  \d photos  -- Should show checklist_id column
  ```

## Environment Variables

- [ ] Set ROBOFLOW_API_KEY in your deployment environment
  ```bash
  export ROBOFLOW_API_KEY="your-roboflow-api-key"
  ```

- [ ] Verify all required environment variables:
  - [ ] `ROBOFLOW_API_KEY`
  - [ ] `PHOTOS_BUCKET`
  - [ ] `AWS_REGION`
  - [ ] `DB_HOST`
  - [ ] `DB_NAME`
  - [ ] `DATABASE_SECRET_ARN`

## Build and Deploy

- [ ] Install dependencies
  ```bash
  cd backend
  npm install
  ```

- [ ] Run TypeScript build to check for errors
  ```bash
  npm run build
  ```

- [ ] Deploy CDK stack
  ```bash
  cd infrastructure
  npm run cdk deploy
  ```

- [ ] Note the API Gateway URL from deployment output

## Post-Deployment Verification

- [ ] Verify Lambda function exists in AWS Console
  - Function name: `{environment}-photos-upload-and-infer`
  - Memory: 1024 MB
  - Timeout: 60 seconds

- [ ] Check API Gateway endpoint
  - Route: `POST /photos/upload-and-infer`
  - Authorization: Cognito User Pool

- [ ] Test endpoint with sample request
  ```bash
  curl -X POST https://YOUR_API_URL/photos/upload-and-infer \
    -H "Authorization: Bearer YOUR_TOKEN" \
    -H "Content-Type: application/json" \
    -d @backend/src/functions/photos/example-request.json
  ```

- [ ] Verify CloudWatch logs are being generated
  - Check for successful invocations
  - Look for any error messages

- [ ] Test S3 uploads
  - Check `photos/{projectId}/original/` path
  - Check `photos/{projectId}/inference/` path

- [ ] Verify database records
  ```sql
  SELECT id, project_id, checklist_id, url, ai_tags
  FROM photos
  WHERE created_at > NOW() - INTERVAL '1 hour'
  LIMIT 5;
  ```

## Monitoring Setup

- [ ] Set up CloudWatch alarms for:
  - [ ] Lambda errors (threshold: > 5% error rate)
  - [ ] Lambda duration (threshold: > 50 seconds)
  - [ ] Lambda throttles (threshold: > 0)

- [ ] Create CloudWatch dashboard with:
  - [ ] Invocation count
  - [ ] Error rate
  - [ ] Average duration
  - [ ] Memory usage

## Testing

- [ ] Test with valid project ID
- [ ] Test with invalid project ID (should return 404)
- [ ] Test with unauthorized user (should return 403)
- [ ] Test with missing authentication (should return 401)
- [ ] Test with invalid image data (should return 400)
- [ ] Test with both JSON and multipart/form-data formats
- [ ] Test with optional checklist ID
- [ ] Verify inference results contain predictions
- [ ] Verify both URLs (original and inference) are accessible

## Rollback Plan

If issues occur, rollback steps:

1. [ ] Rollback database migration
   ```bash
   psql -h YOUR_DB_HOST -U YOUR_DB_USER -d companycam \
     -f 002_add_checklist_id_to_photos_rollback.sql
   ```

2. [ ] Restore previous CDK stack
   ```bash
   git checkout HEAD~1 backend/infrastructure/lib/simple-stack.ts
   npm run cdk deploy
   ```

3. [ ] Remove new Lambda function if needed
   ```bash
   aws lambda delete-function --function-name {environment}-photos-upload-and-infer
   ```

## Documentation

- [ ] Update API documentation with new endpoint
- [ ] Notify frontend team about new endpoint availability
- [ ] Share example requests with QA team
- [ ] Update Postman collection (if applicable)

## Performance Baseline

After deployment, establish baselines:

- [ ] Average response time: _________
- [ ] P95 response time: _________
- [ ] Average prediction count: _________
- [ ] S3 upload time: _________
- [ ] Roboflow inference time: _________

## Security Verification

- [ ] API endpoint requires authentication
- [ ] S3 bucket is not publicly accessible
- [ ] Database credentials are stored in Secrets Manager
- [ ] ROBOFLOW_API_KEY is not logged or exposed
- [ ] CORS is properly configured

## Cost Monitoring

- [ ] Estimate monthly costs:
  - [ ] Lambda invocations: _________
  - [ ] S3 storage: _________
  - [ ] Roboflow API calls: _________
  - [ ] Data transfer: _________

- [ ] Set up billing alerts if costs exceed threshold

## Sign-off

- [ ] Development Team Lead: _____________________ Date: _________
- [ ] DevOps Engineer: _____________________ Date: _________
- [ ] Product Owner: _____________________ Date: _________

## Notes

Add any deployment notes or issues encountered:

```
[Your notes here]
```

# Upload and Infer Lambda Implementation Summary

## Overview
A new Lambda function has been created to handle image uploads with automatic Roboflow inference for roof damage detection. This function combines image upload and AI inference into a single endpoint, making it easier for clients to get immediate analysis results.

## Files Created

### 1. Lambda Function
**Location**: `/backend/src/functions/photos/upload-and-infer.ts`

**Features**:
- Accepts both JSON (base64) and multipart/form-data image uploads
- Validates project and checklist access
- Uploads original image to S3
- Calls Roboflow API with model "ultra-roof-damage-detector-ipf3o/6"
- Saves inference visualization image to S3
- Stores prediction data in database
- Returns comprehensive response with URLs and predictions

**Key Capabilities**:
- Multipart form data parsing for direct file uploads
- Base64 decoding with automatic data URL prefix removal
- Cognito authentication integration
- Project and checklist access control
- Comprehensive error handling

### 2. Database Migrations
**Location**: `/backend/database/migrations/`

Two migration files were created:

**002_add_checklist_id_to_photos.sql**:
- Adds `checklist_id` column to the `photos` table
- Creates index for query performance
- Adds foreign key constraint to `checklists` table

**002_add_checklist_id_to_photos_rollback.sql**:
- Rollback script to remove the column and index

### 3. Documentation
**Location**: `/backend/src/functions/photos/UPLOAD_AND_INFER_README.md`

Comprehensive documentation including:
- API endpoint details
- Request/response formats
- Example usage in cURL, JavaScript, and Python
- Environment variable requirements
- Deployment instructions

**Location**: `/backend/src/functions/photos/example-request.json`

Example JSON request payload for testing.

## Infrastructure Changes

### Updated: `/backend/infrastructure/lib/simple-stack.ts`

**Lambda Function Definition** (lines 338-348):
```typescript
const photosUploadAndInferFunction = new nodejs.NodejsFunction(this, 'PhotosUploadAndInfer', {
  ...commonLambdaProps,
  functionName: `${config.environment}-photos-upload-and-infer`,
  entry: path.join(__dirname, '../../src/functions/photos/upload-and-infer.ts'),
  timeout: cdk.Duration.seconds(60), // Longer timeout for AI inference
  memorySize: 1024, // More memory for image processing
  environment: {
    ...commonLambdaProps.environment,
    ROBOFLOW_API_KEY: process.env.ROBOFLOW_API_KEY || '',
  },
});
```

**API Gateway Route** (lines 399-402):
```typescript
photos.addResource('upload-and-infer').addMethod('POST', new apigateway.LambdaIntegration(photosUploadAndInferFunction), {
  authorizer,
  authorizationType: apigateway.AuthorizationType.COGNITO,
});
```

## API Endpoint

**Endpoint**: `POST /photos/upload-and-infer`

**Authentication**: Cognito JWT token required

**Request Format** (JSON):
```json
{
  "projectId": "uuid",
  "checklistId": "uuid (optional)",
  "fileName": "string",
  "fileType": "string (mime type)",
  "imageData": "string (base64 with optional data URL prefix)",
  "caption": "string (optional)"
}
```

**Response Format**:
```json
{
  "success": true,
  "data": {
    "photoId": "uuid",
    "originalUrl": "string",
    "inferenceUrl": "string",
    "predictions": [
      {
        "class": "string",
        "confidence": "number",
        "bbox": {
          "x": "number",
          "y": "number",
          "width": "number",
          "height": "number"
        }
      }
    ],
    "tags": ["string"],
    "imageSize": {
      "width": "number",
      "height": "number"
    },
    "predictionCount": "number"
  }
}
```

## S3 Storage Structure

**Original Images**:
```
photos/{projectId}/original/{timestamp}-{sanitized-filename}
```

**Inference Images**:
```
photos/{projectId}/inference/{timestamp}-{sanitized-filename}
```

## Roboflow Configuration

**Model**: `ultra-roof-damage-detector-ipf3o/6`

**Parameters**:
- Confidence threshold: 40%
- Overlap threshold: 30%
- Output format: Image with bounding boxes

**Environment Variable**:
- `ROBOFLOW_API_KEY`: Must be set in the environment

## Database Schema Changes

The function stores data in the `photos` table with the following fields:

```sql
CREATE TABLE photos (
  id UUID PRIMARY KEY,
  project_id UUID REFERENCES projects(id),
  checklist_id UUID REFERENCES checklists(id), -- NEW FIELD
  user_id UUID REFERENCES users(id),
  url TEXT NOT NULL,
  caption TEXT,
  ai_tags TEXT[],
  metadata JSONB,
  -- other fields...
);
```

**Metadata Structure**:
```json
{
  "originalFileName": "string",
  "inferenceUrl": "string",
  "ai_analysis": {
    "predictions": [
      {
        "class": "string",
        "confidence": "number",
        "bbox": {
          "x": "number",
          "y": "number",
          "width": "number",
          "height": "number"
        }
      }
    ],
    "analyzed_at": "ISO timestamp",
    "model": "model-id",
    "image_dimensions": {
      "width": "number",
      "height": "number"
    }
  }
}
```

## Deployment Steps

### 1. Set Environment Variables
Ensure the following environment variables are set:

```bash
export ROBOFLOW_API_KEY="your-api-key"
```

### 2. Run Database Migration
```bash
cd backend/database/migrations
psql -h YOUR_DB_HOST -U YOUR_DB_USER -d companycam -f 002_add_checklist_id_to_photos.sql
```

### 3. Deploy Infrastructure
```bash
cd backend/infrastructure
npm run cdk deploy
```

This will:
- Create the new Lambda function
- Add the API Gateway route
- Configure all necessary permissions

## Testing

### Using cURL
```bash
# Base64 encode an image
IMAGE_BASE64=$(base64 -i roof.jpg)

# Make the request
curl -X POST https://YOUR_API_URL/photos/upload-and-infer \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{
    \"projectId\": \"YOUR_PROJECT_ID\",
    \"fileName\": \"roof.jpg\",
    \"fileType\": \"image/jpeg\",
    \"imageData\": \"data:image/jpeg;base64,$IMAGE_BASE64\",
    \"caption\": \"Test roof image\"
  }"
```

### Using Postman
1. Set method to POST
2. Add Authorization header with Bearer token
3. Use Body > raw > JSON
4. Paste JSON payload from `example-request.json`
5. Replace imageData with actual base64 image

## Error Handling

The function handles the following error cases:

1. **Authentication Errors** (401):
   - Invalid or missing token
   - Expired token

2. **Authorization Errors** (403):
   - User doesn't have access to the project
   - Invalid project/checklist relationship

3. **Validation Errors** (400):
   - Invalid UUIDs
   - Missing required fields
   - Invalid image data

4. **Not Found Errors** (404):
   - Project doesn't exist
   - Checklist doesn't exist

5. **Service Errors** (500):
   - Roboflow API key not configured
   - S3 upload failures
   - Database errors
   - Roboflow API errors

## Performance Considerations

**Lambda Configuration**:
- Memory: 1024 MB (for image processing)
- Timeout: 60 seconds (for Roboflow API calls)

**Expected Latency**:
- Image upload to S3: ~500ms
- Roboflow inference: 2-5 seconds
- Database write: ~100ms
- **Total**: 3-6 seconds

**Optimization Tips**:
- Use smaller image sizes when possible
- Consider implementing async processing for very large batches
- Monitor Roboflow API quota and usage

## Security

**Access Control**:
- Cognito authentication required
- Project-level access validation
- Role-based permissions (admin, contractor, client)

**Data Protection**:
- Images stored in private S3 bucket with CORS configuration
- Database uses parameterized queries to prevent SQL injection
- Sensitive data (API keys) stored in environment variables

## Monitoring and Logging

The function uses structured logging with context:
- Request ID tracking
- User ID tracking
- Error logging with stack traces
- Performance metrics (image size, prediction count)

**CloudWatch Metrics**:
- Lambda invocations
- Error rates
- Duration
- Memory usage

## Future Enhancements

Potential improvements:
1. Add support for batch uploads
2. Implement caching for repeated inferences
3. Add webhook notifications for completed inferences
4. Support additional AI models
5. Generate thumbnail images
6. Add image preprocessing (resize, compression)
7. Implement retry logic for Roboflow API failures

## Related Functions

This function complements existing photo functions:

1. **upload.ts**: Presigned URL upload (for client-side uploads)
2. **analyze.ts**: Post-upload analysis (for existing photos)
3. **get.ts**: Retrieve photo details
4. **list.ts**: List photos for a project

The new `upload-and-infer.ts` provides a combined approach for immediate results.

## Support

For issues or questions:
1. Check CloudWatch logs for Lambda errors
2. Verify environment variables are set correctly
3. Test Roboflow API key separately
4. Ensure database migration was applied
5. Check S3 bucket permissions

## Changelog

**v1.0.0** (2025-11-16)
- Initial implementation
- Support for JSON and multipart/form-data uploads
- Roboflow integration with ultra-roof-damage-detector model
- Database schema updates for checklist association
- Comprehensive documentation and examples

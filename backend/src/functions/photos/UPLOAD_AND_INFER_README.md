# Upload and Infer Photo Lambda Function

This Lambda function handles image uploads with automatic Roboflow inference for roof damage detection.

## Endpoint

`POST /photos/upload-and-infer`

## Authentication

Requires Cognito authorization token in the `Authorization` header:
```
Authorization: Bearer <cognito-token>
```

## Request Formats

The function supports two request formats:

### 1. JSON with Base64 (Recommended)

```json
{
  "projectId": "123e4567-e89b-12d3-a456-426614174000",
  "checklistId": "optional-checklist-uuid",
  "fileName": "roof-image.jpg",
  "fileType": "image/jpeg",
  "imageData": "data:image/jpeg;base64,/9j/4AAQSkZJRg...",
  "caption": "North side roof damage"
}
```

### 2. Multipart Form Data

```
Content-Type: multipart/form-data; boundary=----WebKitFormBoundary7MA4YWxkTrZu0gW

------WebKitFormBoundary7MA4YWxkTrZu0gW
Content-Disposition: form-data; name="projectId"

123e4567-e89b-12d3-a456-426614174000
------WebKitFormBoundary7MA4YWxkTrZu0gW
Content-Disposition: form-data; name="image"; filename="roof.jpg"
Content-Type: image/jpeg

<binary image data>
------WebKitFormBoundary7MA4YWxkTrZu0gW--
```

## Request Parameters

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| projectId | UUID | Yes | Project ID to associate the photo with |
| checklistId | UUID | No | Optional checklist ID to associate with |
| fileName | string | Yes | Original file name |
| fileType | string | Yes | MIME type (e.g., "image/jpeg", "image/png") |
| imageData | string | Yes | Base64 encoded image data (can include data URL prefix) |
| caption | string | No | Optional caption or description |

## Response

### Success Response (200)

```json
{
  "success": true,
  "data": {
    "photoId": "987fcdeb-51a2-43f7-8e9a-123456789abc",
    "originalUrl": "https://bucket.s3.region.amazonaws.com/photos/project-id/original/1234567890-roof.jpg",
    "inferenceUrl": "https://bucket.s3.region.amazonaws.com/photos/project-id/inference/1234567890-roof.jpg",
    "predictions": [
      {
        "class": "Missing Shingles",
        "confidence": 0.89,
        "bbox": {
          "x": 512,
          "y": 384,
          "width": 120,
          "height": 80
        }
      },
      {
        "class": "Damaged Flashing",
        "confidence": 0.76,
        "bbox": {
          "x": 200,
          "y": 150,
          "width": 60,
          "height": 40
        }
      }
    ],
    "tags": ["Missing Shingles", "Damaged Flashing"],
    "imageSize": {
      "width": 1024,
      "height": 768
    },
    "predictionCount": 2
  }
}
```

### Error Responses

#### 400 Bad Request - Invalid Input
```json
{
  "success": false,
  "error": {
    "message": "Validation failed",
    "code": "VALIDATION_ERROR",
    "details": [
      {
        "path": "projectId",
        "message": "Invalid project ID"
      }
    ]
  }
}
```

#### 401 Unauthorized
```json
{
  "success": false,
  "error": {
    "message": "Unauthorized",
    "code": "UNAUTHORIZED"
  }
}
```

#### 403 Forbidden
```json
{
  "success": false,
  "error": {
    "message": "You do not have access to this project",
    "code": "FORBIDDEN"
  }
}
```

#### 404 Not Found
```json
{
  "success": false,
  "error": {
    "message": "Project not found",
    "code": "NOT_FOUND"
  }
}
```

#### 500 Internal Server Error
```json
{
  "success": false,
  "error": {
    "message": "AI detection service not configured",
    "code": "SERVICE_NOT_CONFIGURED"
  }
}
```

## Environment Variables

The following environment variables must be set:

- `ROBOFLOW_API_KEY`: Your Roboflow API key for inference
- `PHOTOS_BUCKET`: S3 bucket name for storing photos
- `AWS_REGION`: AWS region for S3

## Model Details

- **Model ID**: `ultra-roof-damage-detector-ipf3o/6`
- **Confidence Threshold**: 40%
- **Overlap Threshold**: 30%
- **Output Format**: Predictions with bounding boxes and visualization image

## S3 Storage Paths

- Original images: `photos/{projectId}/original/{timestamp}-{filename}`
- Inference images: `photos/{projectId}/inference/{timestamp}-{filename}`

## Database Schema

The function creates a record in the `photos` table with:
- All prediction data stored in `metadata.ai_analysis`
- Unique tag labels in `ai_tags` array
- Reference to checklist if provided

## Example Usage

### cURL Example

```bash
curl -X POST https://api-url/photos/upload-and-infer \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "projectId": "123e4567-e89b-12d3-a456-426614174000",
    "fileName": "roof.jpg",
    "fileType": "image/jpeg",
    "imageData": "data:image/jpeg;base64,/9j/4AAQSkZJRg...",
    "caption": "North side roof"
  }'
```

### JavaScript Example

```javascript
// Read image file
const file = document.getElementById('fileInput').files[0];
const reader = new FileReader();

reader.onload = async function(e) {
  const base64Image = e.target.result; // Already includes "data:image/...;base64,"

  const response = await fetch('https://api-url/photos/upload-and-infer', {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${token}`,
      'Content-Type': 'application/json'
    },
    body: JSON.stringify({
      projectId: '123e4567-e89b-12d3-a456-426614174000',
      fileName: file.name,
      fileType: file.type,
      imageData: base64Image,
      caption: 'Roof inspection photo'
    })
  });

  const result = await response.json();
  console.log('Upload successful:', result.data);
};

reader.readAsDataURL(file);
```

### Python Example

```python
import requests
import base64

# Read and encode image
with open('roof.jpg', 'rb') as f:
    image_data = base64.b64encode(f.read()).decode('utf-8')

# Add data URL prefix
image_data_url = f"data:image/jpeg;base64,{image_data}"

# Make request
response = requests.post(
    'https://api-url/photos/upload-and-infer',
    headers={
        'Authorization': f'Bearer {token}',
        'Content-Type': 'application/json'
    },
    json={
        'projectId': '123e4567-e89b-12d3-a456-426614174000',
        'fileName': 'roof.jpg',
        'fileType': 'image/jpeg',
        'imageData': image_data_url,
        'caption': 'Roof inspection'
    }
)

result = response.json()
print(f"Predictions: {result['data']['predictions']}")
```

## Migration Required

Before deploying, run the following migration to add the `checklist_id` column to the `photos` table:

```bash
cd backend/database/migrations
psql -h YOUR_DB_HOST -U YOUR_DB_USER -d companycam -f 002_add_checklist_id_to_photos.sql
```

## Deployment

1. Ensure `ROBOFLOW_API_KEY` is set in your environment
2. Run the database migration
3. Deploy the CDK stack:

```bash
cd backend/infrastructure
npm run cdk deploy
```

The endpoint will be available at: `{API_GATEWAY_URL}/photos/upload-and-infer`

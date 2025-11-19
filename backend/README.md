# CompanyCam Backend

AWS CDK serverless backend with TypeScript Lambda functions for photo upload, AI inference, and project management.

## Quick Start

```bash
cd infrastructure
npm install
npx cdk bootstrap  # one time
export ROBOFLOW_API_KEY="your-api-key"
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

# Database migrations
cd database
npm run migrate        # Run migrations
npm run seed          # Seed database
npm run rollback      # Rollback last migration
```

## Key API Endpoints

- `POST /auth/login` - Cognito authentication
- `POST /auth/register` - User registration
- `POST /auth/refresh` - Refresh JWT token
- `GET/POST /projects` - List/create projects
- `GET/PUT/DELETE /projects/{id}` - Manage projects
- `POST /photos/upload-and-infer` - Upload photo with Roboflow AI inference (damage detection)
- `GET /photos/{id}` - Get photo details
- `POST /checklists` - Create checklist
- `PUT /checklists/{id}` - Update checklist

## Photo Upload & AI Inference

The `/photos/upload-and-infer` endpoint combines image upload with Roboflow damage detection:

**Request (JSON)**:
```json
{
  "projectId": "uuid",
  "checklistId": "uuid (optional)",
  "fileName": "roof.jpg",
  "fileType": "image/jpeg",
  "imageData": "base64-encoded-image",
  "caption": "North side roof"
}
```

**Response**:
```json
{
  "photoId": "uuid",
  "originalUrl": "s3://...",
  "predictions": [
    {
      "class": "Missing Shingles",
      "confidence": 0.89,
      "bbox": { "x": 512, "y": 384, "width": 120, "height": 80 }
    }
  ],
  "tags": ["Missing Shingles"],
  "imageSize": { "width": 1024, "height": 768 },
  "predictionCount": 1
}
```

**Model**: `ultra-roof-damage-detector-ipf3o/6`
**Confidence Threshold**: 40%

## Environment Variables

Required for deployment:
```bash
export ROBOFLOW_API_KEY="your-roboflow-api-key"
export OPENAI_API_KEY="your-openai-api-key"  # Optional for voice features
```

## Database Schema

Key tables:
- `users` - User accounts (Cognito integration)
- `projects` - Construction projects
- `photos` - Photos with AI analysis stored in JSONB `ai_analysis` field
- `checklists` - Task checklists
- `checklist_items` - Individual tasks
- `reports` - Generated reports

The `photos` table includes:
- `original_image_url` - S3 URL to original
- `inference_image_url` - S3 URL to annotated image
- `inference_data` - JSONB with predictions, bounding boxes, confidence scores
- `model_version` - AI model identifier

## Configuration

Edit `infrastructure/config/dev.json` or `prod.json` for:
- AWS account/region
- VPC settings
- Database config (RDS PostgreSQL)
- Lambda memory/timeout
- API throttling
- S3 bucket names

## What's Deployed

- **Lambda functions** (TypeScript with esbuild bundling)
- **API Gateway** with Cognito authorizer
- **RDS PostgreSQL** database
- **S3 buckets** for photos, videos, reports
- **CloudWatch** logs and metrics
- **Cognito User Pool** for authentication

## Deployment Checklist

Before deploying:
- [ ] Set `ROBOFLOW_API_KEY` environment variable
- [ ] Verify database credentials in AWS Secrets Manager
- [ ] Run database migrations
- [ ] Test Roboflow API key separately
- [ ] Review CDK diff before deployment

## Troubleshooting

**PDF generation issues**: Ensure ShareHelper.swift syntax errors are resolved
**Roboflow API errors**: Verify API key and model ID are correct
**Database connection errors**: Check security group allows Lambda access
**CORS errors**: Verify S3 bucket CORS configuration

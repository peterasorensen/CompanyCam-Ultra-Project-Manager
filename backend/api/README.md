# CompanyCam API Gateway Configuration

Complete API Gateway configuration for CompanyCam Project Management backend with REST and WebSocket APIs.

## Overview

This directory contains:
- **OpenAPI 3.0 Specification** - Complete REST API documentation
- **Lambda Authorizer** - JWT-based authentication and authorization
- **WebSocket Handlers** - Real-time connection management
- **Request Validators** - Schema validation for all endpoints

## Architecture

### REST API
- **Base URL**: `https://api.companycam.example.com/v1`
- **Authentication**: JWT Bearer tokens
- **Rate Limiting**: 1000 requests/minute per user
- **CORS**: Enabled for allowed origins

### WebSocket API
- **URL**: `wss://ws.companycam.example.com`
- **Protocol**: Real-time bidirectional communication
- **Authentication**: JWT token via query parameter
- **Use Cases**: Live project updates, photo analysis notifications, checklist changes

## API Endpoints (40+)

### Authentication (4 endpoints)
- `POST /auth/register` - Register new user
- `POST /auth/login` - User login
- `POST /auth/refresh` - Refresh token
- `POST /auth/logout` - User logout

### Users (2 endpoints)
- `GET /users/me` - Get current user profile
- `PUT /users/me` - Update current user profile
- `GET /users/{userId}` - Get user by ID

### Projects (5 endpoints)
- `GET /projects` - List all projects (paginated)
- `POST /projects` - Create new project
- `GET /projects/{projectId}` - Get project details
- `PUT /projects/{projectId}` - Update project
- `DELETE /projects/{projectId}` - Delete project

### Checklists (7 endpoints)
- `GET /projects/{projectId}/checklists` - Get project checklists
- `POST /projects/{projectId}/checklists` - Create checklist
- `GET /checklists/{checklistId}` - Get checklist by ID
- `PUT /checklists/{checklistId}` - Update checklist
- `DELETE /checklists/{checklistId}` - Delete checklist
- `PUT /checklists/{checklistId}/items/{itemId}` - Update checklist item
- `POST /checklists/{checklistId}/items/{itemId}/complete` - Mark item complete
- `GET /checklists/{checklistId}/items/next` - Get next incomplete item

### Photos (6 endpoints)
- `GET /projects/{projectId}/photos` - Get project photos
- `POST /projects/{projectId}/photos` - Upload photo
- `GET /photos/{photoId}` - Get photo by ID
- `PUT /photos/{photoId}` - Update photo metadata
- `DELETE /photos/{photoId}` - Delete photo
- `POST /photos/{photoId}/analyze` - Trigger AI analysis
- `GET /photos/{photoId}/analysis` - Get analysis results

### Videos (4 endpoints)
- `GET /projects/{projectId}/videos` - Get project videos
- `POST /projects/{projectId}/videos` - Upload video
- `GET /videos/{videoId}` - Get video by ID
- `DELETE /videos/{videoId}` - Delete video

### Materials (3 endpoints)
- `GET /projects/{projectId}/materials` - Get project materials
- `POST /projects/{projectId}/materials` - Add material
- `POST /materials/{materialId}/verify` - Verify material delivery

### Reports (4 endpoints)
- `GET /projects/{projectId}/reports` - Get project reports
- `POST /projects/{projectId}/reports` - Generate new report
- `GET /reports/{reportId}` - Get report by ID
- `GET /reports/{reportId}/download` - Download report (PDF/Excel/JSON)

### AI Analysis (2 endpoints)
- `POST /ai/checklist/update` - Update checklist via natural language
- `POST /ai/checklist/query` - Query checklist via natural language

### System (1 endpoint)
- `GET /health` - Health check

## WebSocket Events

### Client → Server

#### Connect
```json
// Query string: ?token=<JWT_TOKEN>
```

#### Subscribe to Resource Updates
```json
{
  "action": "subscribe",
  "resourceType": "project",
  "resourceId": "123e4567-e89b-12d3-a456-426614174000"
}
```

#### Unsubscribe from Updates
```json
{
  "action": "unsubscribe",
  "resourceType": "project",
  "resourceId": "123e4567-e89b-12d3-a456-426614174000"
}
```

#### Ping (Keep-alive)
```json
{
  "action": "ping"
}
```

#### List Subscriptions
```json
{
  "action": "listSubscriptions"
}
```

### Server → Client

#### Subscription Confirmation
```json
{
  "type": "subscription_response",
  "action": "subscribe",
  "success": true,
  "resourceType": "project",
  "resourceId": "123e4567-e89b-12d3-a456-426614174000",
  "message": "Subscribed successfully",
  "timestamp": "2025-11-11T12:00:00Z"
}
```

#### Resource Update
```json
{
  "type": "resource_update",
  "resourceType": "photo",
  "resourceId": "abc-123",
  "data": {
    "status": "analyzed",
    "aiAnalysis": {
      "damageDetection": {
        "detected": true,
        "damages": [...]
      }
    }
  },
  "timestamp": "2025-11-11T12:00:00Z"
}
```

#### Pong Response
```json
{
  "type": "pong",
  "timestamp": "2025-11-11T12:00:00Z"
}
```

## Authentication & Authorization

### JWT Token Structure
```json
{
  "userId": "123e4567-e89b-12d3-a456-426614174000",
  "email": "user@example.com",
  "role": "contractor",
  "organizationId": "org-123",
  "permissions": ["read:projects", "write:photos"],
  "iat": 1699704000,
  "exp": 1699707600
}
```

### Token Caching
- JWT secret cached for 5 minutes
- Authorization policies cached for 5 minutes
- Reduces Secrets Manager API calls and improves performance

### Role-Based Permissions

#### Admin
- Full access to all resources
- Can manage users and organizations
- Can broadcast messages

#### Manager
- Create and manage projects
- View and update checklists
- Upload photos and materials
- Generate reports

#### Contractor
- View assigned projects
- Update checklists
- Upload photos and videos
- Trigger AI analysis
- Use natural language features

#### Adjuster
- View projects (read-only)
- Access photos and analysis results
- View and download reports

## Request Validation

All endpoints use JSON Schema validation for:
- Request body structure
- Path parameters
- Query parameters
- Data types and formats
- Required fields

### Example Validation Error Response
```json
{
  "error": "ValidationError",
  "message": "Request validation failed",
  "statusCode": 422,
  "validationErrors": [
    {
      "field": "email",
      "message": "must be a valid email format"
    },
    {
      "field": "password",
      "message": "must be at least 8 characters"
    }
  ]
}
```

## Rate Limiting

### Default Limits
- **1000 requests/minute** per user
- **10 concurrent connections** per user (WebSocket)
- Burst capacity: 2000 requests

### Rate Limit Response
```json
{
  "error": "RateLimitExceeded",
  "message": "Rate limit exceeded. Maximum 1000 requests per minute.",
  "statusCode": 429,
  "retryAfter": 45
}
```

## Error Handling

### Standard Error Response
```json
{
  "error": "ErrorType",
  "message": "Human-readable error message",
  "statusCode": 400,
  "details": {
    "additionalContext": "value"
  }
}
```

### HTTP Status Codes
- `200` - Success
- `201` - Created
- `202` - Accepted (async operations)
- `204` - No Content
- `400` - Bad Request
- `401` - Unauthorized
- `403` - Forbidden
- `404` - Not Found
- `413` - Payload Too Large
- `422` - Validation Error
- `429` - Rate Limit Exceeded
- `500` - Internal Server Error

## File Upload Limits

### Photos
- Max size: **25 MB**
- Formats: JPEG, PNG, WebP
- Metadata preserved

### Videos
- Max size: **500 MB**
- Formats: MP4, MOV, AVI
- Duration limit: 10 minutes

## CORS Configuration

### Allowed Origins
- `https://app.companycam.com`
- `https://staging.companycam.com`
- `http://localhost:3000` (development)

### Allowed Methods
- GET, POST, PUT, DELETE, OPTIONS

### Allowed Headers
- `Content-Type`
- `Authorization`
- `X-Requested-With`

## CloudWatch Metrics

### Tracked Metrics
- Request count by endpoint
- Error rate by type
- Latency (p50, p95, p99)
- WebSocket connection count
- Active subscriptions
- AI analysis processing time

### Alarms
- Error rate > 5%
- Latency p95 > 2000ms
- Failed authentications > 10/min
- WebSocket disconnect rate > 20%

## WAF Rules

### Protection Against
- SQL injection
- XSS attacks
- Rate-based attacks
- Known bad IP addresses
- Geo-blocking (configurable)

## Deployment

### Infrastructure as Code
The API Gateway is deployed using AWS CDK (see infrastructure directory).

### Environment Variables
```bash
# Required
AWS_REGION=us-east-1
JWT_SECRET_NAME=companycam/jwt-secret
CONNECTIONS_TABLE=websocket-connections
SUBSCRIPTIONS_TABLE=websocket-subscriptions

# Optional
LOG_LEVEL=info
CORS_ALLOWED_ORIGINS=https://app.companycam.com
RATE_LIMIT_PER_MINUTE=1000
```

### DynamoDB Tables

#### websocket-connections
- Primary Key: `connectionId` (String)
- Attributes:
  - `userId` (String)
  - `email` (String)
  - `role` (String)
  - `organizationId` (String)
  - `subscriptions` (List)
  - `connectedAt` (String)
  - `lastActivity` (String)
  - `ttl` (Number) - Auto-expire after 2 hours

#### websocket-subscriptions
- Primary Key: `resourceId` (String)
- Sort Key: `connectionId` (String)
- Attributes:
  - `userId` (String)
  - `resourceType` (String)
  - `subscribedAt` (String)
  - `ttl` (Number)

## Testing

### REST API Example
```bash
# Login
curl -X POST https://api.companycam.example.com/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"user@example.com","password":"password123"}'

# Get projects (with auth)
curl https://api.companycam.example.com/v1/projects \
  -H "Authorization: Bearer <token>"

# Upload photo
curl -X POST https://api.companycam.example.com/v1/projects/{id}/photos \
  -H "Authorization: Bearer <token>" \
  -F "file=@photo.jpg" \
  -F "autoAnalyze=true"
```

### WebSocket Example
```javascript
const ws = new WebSocket('wss://ws.companycam.example.com?token=<JWT_TOKEN>');

ws.onopen = () => {
  // Subscribe to project updates
  ws.send(JSON.stringify({
    action: 'subscribe',
    resourceType: 'project',
    resourceId: '123e4567-e89b-12d3-a456-426614174000'
  }));
};

ws.onmessage = (event) => {
  const message = JSON.parse(event.data);
  console.log('Received:', message);
};
```

## Performance Considerations

### Optimization Strategies
1. **Token Caching** - 5-minute TTL reduces secret retrieval calls
2. **Policy Caching** - Reuse authorization decisions
3. **Connection Pooling** - DynamoDB client reuse
4. **Lazy Loading** - Load schemas on demand
5. **Compression** - Enable gzip for responses

### Latency Targets
- Authentication: < 100ms
- Simple queries: < 200ms
- Photo upload: < 2s
- AI analysis trigger: < 500ms
- WebSocket message: < 50ms

## Security Best Practices

1. **JWT Secret Rotation** - Stored in AWS Secrets Manager
2. **TLS 1.2+** - All connections encrypted
3. **Input Validation** - All requests validated
4. **SQL Injection Prevention** - Parameterized queries
5. **XSS Prevention** - Content Security Policy headers
6. **Rate Limiting** - Per-user and IP-based
7. **WAF Integration** - Layer 7 protection
8. **Audit Logging** - All actions logged to CloudWatch

## Monitoring & Alerts

### Key Dashboards
1. API Performance Dashboard
2. WebSocket Connections Dashboard
3. Error Rate Dashboard
4. Security Events Dashboard

### Alert Rules
- Error rate > 5% for 5 minutes
- P95 latency > 2000ms for 5 minutes
- Failed auth attempts > 50/min
- WebSocket disconnect rate > 20%
- DynamoDB throttling detected

## Support

For API support and documentation:
- Email: api-support@companycam.com
- Docs: https://docs.companycam.com/api
- Status: https://status.companycam.com

## Version History

### v1.0.0 (Current)
- Initial release with 40+ REST endpoints
- WebSocket support for real-time updates
- JWT authentication and authorization
- AI-powered content detection
- Natural language checklist management
- Comprehensive validation and error handling

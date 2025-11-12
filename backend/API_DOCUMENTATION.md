# API Documentation

Base URL: `https://your-api-gateway.execute-api.us-east-1.amazonaws.com/prod`

## Authentication

All endpoints except `/auth/*` require a valid JWT token in the Authorization header:

```
Authorization: Bearer <your-jwt-token>
```

## Response Format

### Success Response
```json
{
  "success": true,
  "data": { /* response data */ },
  "metadata": { /* optional pagination/metadata */ }
}
```

### Error Response
```json
{
  "success": false,
  "error": {
    "message": "Error description",
    "code": "ERROR_CODE",
    "details": { /* optional error details */ }
  }
}
```

## Authentication Endpoints

### Register User
**POST** `/auth/register`

Register a new user account.

**Request Body:**
```json
{
  "email": "user@example.com",
  "password": "SecurePass123!",
  "firstName": "John",
  "lastName": "Doe",
  "role": "contractor"
}
```

**Validation:**
- `email`: Valid email format
- `password`: Min 8 chars, must contain uppercase, lowercase, and number
- `firstName`: Required, min 1 char
- `lastName`: Required, min 1 char
- `role`: One of: `admin`, `contractor`, `client` (default: `contractor`)

**Response:** `201 Created`
```json
{
  "success": true,
  "data": {
    "user": {
      "id": "uuid",
      "email": "user@example.com",
      "firstName": "John",
      "lastName": "Doe",
      "role": "contractor"
    },
    "accessToken": "eyJhbGc...",
    "refreshToken": "eyJhbGc..."
  }
}
```

---

### Login
**POST** `/auth/login`

Authenticate and receive tokens.

**Request Body:**
```json
{
  "email": "user@example.com",
  "password": "SecurePass123!"
}
```

**Response:** `200 OK`
```json
{
  "success": true,
  "data": {
    "user": {
      "id": "uuid",
      "email": "user@example.com",
      "firstName": "John",
      "lastName": "Doe",
      "role": "contractor"
    },
    "accessToken": "eyJhbGc...",
    "refreshToken": "eyJhbGc..."
  }
}
```

---

### Refresh Token
**POST** `/auth/refresh`

Get new access token using refresh token.

**Request Body:**
```json
{
  "refreshToken": "eyJhbGc..."
}
```

**Response:** `200 OK`
```json
{
  "success": true,
  "data": {
    "accessToken": "eyJhbGc...",
    "refreshToken": "eyJhbGc..."
  }
}
```

---

## Project Endpoints

### Create Project
**POST** `/projects`

Create a new project with optional industry template.

**Headers:**
```
Authorization: Bearer <token>
```

**Request Body:**
```json
{
  "name": "Main Street Roofing",
  "description": "Complete roof replacement",
  "industry": "roofing",
  "address": "123 Main St, City, ST 12345",
  "clientId": "client-uuid",
  "status": "planning",
  "startDate": "2025-01-15T08:00:00Z",
  "endDate": "2025-01-30T17:00:00Z",
  "budget": 15000.00,
  "metadata": {
    "roofType": "asphalt shingle",
    "squareFeet": 2500
  }
}
```

**Response:** `201 Created`
```json
{
  "success": true,
  "data": {
    "id": "project-uuid",
    "name": "Main Street Roofing",
    "description": "Complete roof replacement",
    "industry": "roofing",
    "address": "123 Main St, City, ST 12345",
    "clientId": "client-uuid",
    "contractorId": "contractor-uuid",
    "status": "planning",
    "startDate": "2025-01-15T08:00:00Z",
    "endDate": "2025-01-30T17:00:00Z",
    "budget": 15000.00,
    "metadata": {
      "roofType": "asphalt shingle",
      "squareFeet": 2500,
      "template": "roofing",
      "checklistTemplate": [...]
    },
    "createdAt": "2025-01-10T10:00:00Z",
    "updatedAt": "2025-01-10T10:00:00Z"
  }
}
```

---

### List Projects
**GET** `/projects`

List all projects with filtering and pagination.

**Headers:**
```
Authorization: Bearer <token>
```

**Query Parameters:**
- `page` (optional): Page number, default 1
- `limit` (optional): Results per page, default 20, max 100
- `status` (optional): Filter by status (`planning`, `in_progress`, `completed`, `on_hold`)
- `industry` (optional): Filter by industry
- `clientId` (optional): Filter by client
- `search` (optional): Search in name/description

**Example Request:**
```
GET /projects?page=1&limit=20&status=in_progress&industry=roofing
```

**Response:** `200 OK`
```json
{
  "success": true,
  "data": [
    {
      "id": "project-uuid",
      "name": "Main Street Roofing",
      "industry": "roofing",
      "status": "in_progress",
      ...
    }
  ],
  "metadata": {
    "page": 1,
    "limit": 20,
    "total": 45,
    "totalPages": 3
  }
}
```

---

### Get Project
**GET** `/projects/{id}`

Get detailed project information.

**Headers:**
```
Authorization: Bearer <token>
```

**Response:** `200 OK`
```json
{
  "success": true,
  "data": {
    "id": "project-uuid",
    "name": "Main Street Roofing",
    "description": "Complete roof replacement",
    "industry": "roofing",
    "address": "123 Main St, City, ST 12345",
    "client": {
      "id": "client-uuid",
      "email": "client@example.com",
      "firstName": "Jane",
      "lastName": "Smith"
    },
    "contractor": {
      "id": "contractor-uuid",
      "email": "contractor@example.com",
      "firstName": "John",
      "lastName": "Doe"
    },
    "status": "in_progress",
    "startDate": "2025-01-15T08:00:00Z",
    "endDate": "2025-01-30T17:00:00Z",
    "budget": 15000.00,
    "metadata": {...},
    "photoCount": 24,
    "checklistCount": 2,
    "createdAt": "2025-01-10T10:00:00Z",
    "updatedAt": "2025-01-15T14:30:00Z"
  }
}
```

---

### Update Project
**PUT** `/projects/{id}`

Update project information.

**Headers:**
```
Authorization: Bearer <token>
```

**Request Body:** (all fields optional)
```json
{
  "name": "Updated Project Name",
  "description": "Updated description",
  "address": "New address",
  "status": "completed",
  "endDate": "2025-01-28T17:00:00Z",
  "budget": 16500.00,
  "metadata": {
    "additionalField": "value"
  }
}
```

**Response:** `200 OK`
```json
{
  "success": true,
  "data": {
    "id": "project-uuid",
    "name": "Updated Project Name",
    ...
  }
}
```

---

### Delete Project
**DELETE** `/projects/{id}`

Soft delete a project (sets deleted_at timestamp).

**Headers:**
```
Authorization: Bearer <token>
```

**Response:** `200 OK`
```json
{
  "success": true,
  "data": {
    "message": "Project deleted successfully",
    "projectId": "project-uuid"
  }
}
```

---

## Photo Endpoints

### Generate Upload URL
**POST** `/photos/upload`

Generate a presigned S3 URL for photo upload.

**Headers:**
```
Authorization: Bearer <token>
```

**Request Body:**
```json
{
  "projectId": "project-uuid",
  "fileName": "roof-front-view.jpg",
  "fileType": "image/jpeg",
  "caption": "Front view of roof"
}
```

**Response:** `200 OK`
```json
{
  "success": true,
  "data": {
    "photoId": "photo-uuid",
    "uploadUrl": "https://s3.amazonaws.com/...",
    "photoUrl": "https://s3.amazonaws.com/final-url",
    "expiresIn": 3600
  }
}
```

**Upload Process:**
1. Call this endpoint to get presigned URL
2. Use the `uploadUrl` to PUT the file directly to S3
3. Photo record is created in database
4. Use `photoId` for future references

---

### List Photos
**GET** `/photos`

List photos for a project.

**Headers:**
```
Authorization: Bearer <token>
```

**Query Parameters:**
- `projectId` (required): Project UUID
- `page` (optional): Page number
- `limit` (optional): Results per page
- `tag` (optional): Filter by AI tag

**Example Request:**
```
GET /photos?projectId=project-uuid&page=1&limit=20&tag=roof
```

**Response:** `200 OK`
```json
{
  "success": true,
  "data": [
    {
      "id": "photo-uuid",
      "projectId": "project-uuid",
      "userId": "user-uuid",
      "userName": "John Doe",
      "url": "https://s3.amazonaws.com/...",
      "thumbnailUrl": "https://s3.amazonaws.com/...",
      "caption": "Front view of roof",
      "aiTags": ["roof", "shingles", "exterior"],
      "aiDescription": "Close-up of asphalt shingle roof",
      "metadata": {...},
      "capturedAt": "2025-01-15T14:30:00Z",
      "createdAt": "2025-01-15T14:30:00Z"
    }
  ],
  "metadata": {
    "page": 1,
    "limit": 20,
    "total": 24,
    "totalPages": 2
  }
}
```

---

### Get Photo
**GET** `/photos/{id}`

Get detailed photo information.

**Headers:**
```
Authorization: Bearer <token>
```

**Response:** `200 OK`
```json
{
  "success": true,
  "data": {
    "id": "photo-uuid",
    "projectId": "project-uuid",
    "projectName": "Main Street Roofing",
    "user": {
      "id": "user-uuid",
      "firstName": "John",
      "lastName": "Doe",
      "email": "john@example.com"
    },
    "url": "https://s3.amazonaws.com/...",
    "thumbnailUrl": "https://s3.amazonaws.com/...",
    "caption": "Front view of roof",
    "aiTags": ["roof", "shingles", "exterior"],
    "aiDescription": "Close-up of asphalt shingle roof",
    "metadata": {...},
    "capturedAt": "2025-01-15T14:30:00Z",
    "createdAt": "2025-01-15T14:30:00Z",
    "updatedAt": "2025-01-15T14:30:00Z"
  }
}
```

---

## Checklist Endpoints

### Create Checklist
**POST** `/checklists`

Create a checklist for a project.

**Headers:**
```
Authorization: Bearer <token>
```

**Request Body:**
```json
{
  "projectId": "project-uuid",
  "name": "Roofing Installation Checklist",
  "useTemplate": true
}
```

Or provide custom items:
```json
{
  "projectId": "project-uuid",
  "name": "Custom Checklist",
  "useTemplate": false,
  "items": [
    {
      "text": "Inspect existing roof",
      "completed": false
    },
    {
      "text": "Order materials",
      "completed": true
    }
  ]
}
```

**Response:** `201 Created`
```json
{
  "success": true,
  "data": {
    "id": "checklist-uuid",
    "projectId": "project-uuid",
    "name": "Roofing Installation Checklist",
    "templateId": "roofing",
    "items": [
      {
        "id": "item-uuid-1",
        "text": "Initial roof inspection",
        "completed": false
      },
      {
        "id": "item-uuid-2",
        "text": "Material delivery verification",
        "completed": false
      }
    ],
    "createdBy": "user-uuid",
    "createdAt": "2025-01-15T10:00:00Z",
    "updatedAt": "2025-01-15T10:00:00Z"
  }
}
```

---

### Update Checklist
**PUT** `/checklists/{id}`

Update checklist name or items.

**Headers:**
```
Authorization: Bearer <token>
```

**Request Body:**
```json
{
  "name": "Updated Checklist Name",
  "items": [
    {
      "itemId": "item-uuid-1",
      "completed": true,
      "photoIds": ["photo-uuid-1", "photo-uuid-2"],
      "voiceNoteUrl": "https://s3.amazonaws.com/voice-note.mp3"
    },
    {
      "itemId": "item-uuid-2",
      "completed": false
    }
  ]
}
```

**Response:** `200 OK`
```json
{
  "success": true,
  "data": {
    "id": "checklist-uuid",
    "projectId": "project-uuid",
    "name": "Updated Checklist Name",
    "templateId": "roofing",
    "items": [
      {
        "id": "item-uuid-1",
        "text": "Initial roof inspection",
        "completed": true,
        "photoIds": ["photo-uuid-1", "photo-uuid-2"],
        "voiceNoteUrl": "https://s3.amazonaws.com/voice-note.mp3",
        "completedAt": "2025-01-15T15:00:00Z",
        "completedBy": "user-uuid"
      },
      {
        "id": "item-uuid-2",
        "text": "Material delivery verification",
        "completed": false
      }
    ],
    "createdBy": "user-uuid",
    "createdAt": "2025-01-15T10:00:00Z",
    "updatedAt": "2025-01-15T15:00:00Z"
  }
}
```

---

## Error Codes

| Code | Description |
|------|-------------|
| `INTERNAL_ERROR` | Server error, check logs |
| `VALIDATION_ERROR` | Request validation failed |
| `UNAUTHORIZED` | Missing or invalid token |
| `FORBIDDEN` | Insufficient permissions |
| `NOT_FOUND` | Resource not found |
| `EMAIL_EXISTS` | Email already registered |
| `INVALID_CREDENTIALS` | Login failed |
| `INVALID_TOKEN` | Token expired or invalid |
| `INVALID_CLIENT` | Client ID not found |
| `MISSING_PROJECT_ID` | Project ID required |
| `NO_UPDATES` | No fields to update |

---

## Rate Limits

- **Authentication endpoints**: 10 requests per minute
- **Other endpoints**: 100 requests per minute per user

Rate limit headers included in response:
```
X-RateLimit-Limit: 100
X-RateLimit-Remaining: 95
X-RateLimit-Reset: 1642521600
```

---

## Industry Templates

Available industry templates with pre-configured checklists:

### Roofing
- Initial roof inspection
- Material delivery verification
- Old shingle removal
- Deck inspection and repair
- Underlayment installation
- Shingle installation
- Flashing installation
- Final inspection

### Landscaping
- Site assessment
- Soil preparation
- Irrigation setup
- Planting
- Mulching
- Final walkthrough

### HVAC
- Equipment removal
- Ductwork inspection
- New equipment installation
- System testing
- Thermostat programming

---

## Best Practices

1. **Token Management**: Store tokens securely, refresh before expiry
2. **Error Handling**: Always check `success` field and handle errors
3. **Pagination**: Use pagination for large datasets
4. **File Uploads**: Use presigned URLs for direct S3 uploads
5. **Idempotency**: Retry failed requests with exponential backoff
6. **Caching**: Cache project/photo data on client side
7. **Compression**: Enable gzip compression for requests/responses

# Quick Start Guide

Get your CompanyCam backend API running in minutes.

## Prerequisites

- Node.js 18.x or later
- npm or yarn
- AWS account
- PostgreSQL database

## 1. Install Dependencies

```bash
cd backend
npm install
```

## 2. Configure Environment

```bash
# Copy environment template
cp .env.example .env

# Edit .env with your settings
nano .env
```

**Minimum required variables:**
```bash
DB_HOST=your-database-host
DB_PORT=5432
DB_NAME=companycam
DB_USER=postgres
DB_PASSWORD=your-password
JWT_SECRET=your-secure-secret-minimum-32-characters
S3_BUCKET=your-s3-bucket-name
AWS_REGION=us-east-1
```

## 3. Set Up Database

```bash
# Connect to PostgreSQL
psql -h your-db-host -U postgres -d companycam

# Run schema
\i src/db/schema.sql

# Exit
\q
```

Or run directly:
```bash
psql -h your-db-host -U postgres -d companycam -f src/db/schema.sql
```

## 4. Build TypeScript

```bash
npm run build
```

## 5. Deploy to AWS

```bash
# Install Serverless Framework globally (if not already installed)
npm install -g serverless

# Deploy to dev environment
serverless deploy --stage dev

# Note the API endpoint in output
```

## 6. Test Your API

```bash
# Set your API URL from deployment output
export API_URL="https://xxxxx.execute-api.us-east-1.amazonaws.com/dev"

# Test registration
curl -X POST "$API_URL/auth/register" \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "password": "Test123!",
    "firstName": "Test",
    "lastName": "User",
    "role": "contractor"
  }'

# Save the accessToken from response

# Test login
curl -X POST "$API_URL/auth/login" \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "password": "Test123!"
  }'

# Test authenticated endpoint (replace TOKEN with your access token)
curl -X GET "$API_URL/projects" \
  -H "Authorization: Bearer TOKEN"
```

## 7. Create Your First Project

```bash
# First, register a client user
curl -X POST "$API_URL/auth/register" \
  -H "Content-Type: application/json" \
  -d '{
    "email": "client@example.com",
    "password": "Client123!",
    "firstName": "Jane",
    "lastName": "Client",
    "role": "client"
  }'

# Note the client user ID from response

# Create a project (as contractor)
curl -X POST "$API_URL/projects" \
  -H "Authorization: Bearer YOUR_CONTRACTOR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Main Street Roofing",
    "description": "Complete roof replacement",
    "industry": "roofing",
    "address": "123 Main St, City, ST 12345",
    "clientId": "CLIENT_USER_ID",
    "status": "planning",
    "startDate": "2025-01-15T08:00:00Z",
    "budget": 15000.00
  }'
```

## Common Commands

```bash
# View logs
serverless logs -f auth-login --tail

# Deploy single function
serverless deploy function -f auth-login

# Remove deployment
serverless remove

# Run locally (with serverless-offline)
serverless offline

# Lint code
npm run lint

# Format code
npm run format

# Run tests (when implemented)
npm test
```

## Local Development

```bash
# Install serverless-offline
npm install --save-dev serverless-offline

# Start local API
serverless offline

# API will be available at http://localhost:3000
```

## Troubleshooting

### Can't connect to database
- Verify DB_HOST, DB_USER, DB_PASSWORD in .env
- Check if database accepts connections from your IP
- Ensure PostgreSQL is running

### Deployment fails
- Check AWS credentials: `aws configure`
- Verify IAM permissions for Lambda, S3, API Gateway
- Check region settings

### Lambda timeout errors
- Increase timeout in serverless.yml
- Optimize database queries
- Check database connection pool settings

### 401 Unauthorized errors
- Verify JWT_SECRET is set correctly
- Check token expiration
- Ensure Authorization header format: `Bearer <token>`

## Next Steps

1. **Read the docs**: Check API_DOCUMENTATION.md for all endpoints
2. **Configure production**: Follow DEPLOYMENT.md for production setup
3. **Add monitoring**: Set up CloudWatch alarms
4. **Implement CI/CD**: Use GitHub Actions for automated deployments
5. **Scale**: Add caching, read replicas, CDN as needed

## API Endpoints

All 13 endpoints are now live:

### Authentication
- `POST /auth/register` - Register user
- `POST /auth/login` - Login
- `POST /auth/refresh` - Refresh token

### Projects
- `POST /projects` - Create project
- `GET /projects` - List projects (with filters)
- `GET /projects/{id}` - Get project
- `PUT /projects/{id}` - Update project
- `DELETE /projects/{id}` - Delete project

### Photos
- `POST /photos/upload` - Generate upload URL
- `GET /photos?projectId={id}` - List photos
- `GET /photos/{id}` - Get photo

### Checklists
- `POST /checklists` - Create checklist
- `PUT /checklists/{id}` - Update checklist

## Support

- **Documentation**: See README.md, API_DOCUMENTATION.md, DEPLOYMENT.md
- **Issues**: Check logs with `serverless logs`
- **Database**: Review schema in src/db/schema.sql
- **Types**: Check TypeScript definitions in src/types/index.ts

## Development Tips

1. **Use TypeScript strict mode**: Already configured in tsconfig.json
2. **Follow existing patterns**: Check other Lambda functions for examples
3. **Test thoroughly**: Test authentication, permissions, error cases
4. **Log everything**: Use the logger utility for all operations
5. **Validate inputs**: Use Zod schemas for all request validation
6. **Handle errors**: Always return proper error responses with status codes

---

**You're all set! Your CompanyCam backend API is ready to use.**

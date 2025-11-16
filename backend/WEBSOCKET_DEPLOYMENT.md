# WebSocket API Deployment Guide

## Prerequisites

1. **AWS Account**: Active AWS account with appropriate permissions
2. **OpenAI API Key**: Valid OpenAI API key with access to Realtime API
3. **AWS CLI**: Configured with credentials
4. **Node.js**: Version 18.x or higher
5. **AWS CDK**: Version 2.x installed globally

## Installation Steps

### 1. Install Dependencies

```bash
# Install backend dependencies
cd backend
npm install

# Install infrastructure dependencies
cd infrastructure
npm install
```

### 2. Configure Environment Variables

Create a `.env` file in the backend directory:

```bash
cp .env.example .env
```

Edit `.env` and add your OpenAI API key:

```env
OPENAI_API_KEY=sk-your-actual-openai-api-key
ROBOFLOW_API_KEY=your-roboflow-key  # Optional, for photo analysis
```

### 3. Build TypeScript Code

```bash
# From the backend directory
npm run build
```

### 4. Deploy Infrastructure

```bash
# From the infrastructure directory
cd infrastructure

# Export OpenAI API key for CDK
export OPENAI_API_KEY=sk-your-actual-openai-api-key

# Synthesize CloudFormation template (optional, for review)
npm run synth

# Deploy to development environment
npm run deploy:dev

# Or deploy to production
# npm run deploy:prod
```

### 5. Note the Outputs

After deployment, CDK will output important values:

```
Outputs:
SimpleStack.WebSocketApiUrl = wss://abc123xyz.execute-api.us-east-1.amazonaws.com/dev
SimpleStack.ConnectionsTableName = dev-websocket-connections
SimpleStack.WebSocketApiId = abc123xyz
```

**Save these values** - you'll need them for the iOS app configuration.

## Architecture Overview

### Components Created

1. **API Gateway WebSocket API**
   - Routes: `$connect`, `$disconnect`, `$default`, `sendAudio`
   - Stage: `dev` or `prod`

2. **Lambda Functions**
   - `dev-websocket-connect`: Handle new connections
   - `dev-websocket-disconnect`: Handle disconnections
   - `dev-websocket-send-audio`: Process audio chunks
   - `dev-websocket-default`: Handle unmatched messages

3. **DynamoDB Table**
   - Name: `dev-websocket-connections`
   - Partition Key: `connectionId`
   - GSI: `UserIdIndex` (partition key: `userId`)
   - TTL: 24 hours

4. **IAM Roles and Policies**
   - Lambda execution role with DynamoDB access
   - API Gateway Management API permissions

## Verification

### 1. Check CloudFormation Stack

```bash
aws cloudformation describe-stacks --stack-name SimpleStack --region us-east-1
```

### 2. Test WebSocket Connection

Using `wscat` (install with `npm install -g wscat`):

```bash
wscat -c "wss://abc123xyz.execute-api.us-east-1.amazonaws.com/dev?userId=test-user-123"
```

Expected response:
```json
Connected (press CTRL+C to quit)
```

### 3. Send Test Message

After connecting with wscat:

```json
{"action":"sendAudio","data":{"audio":"SGVsbG8gV29ybGQ=","sampleRate":16000}}
```

Expected response:
```json
{"type":"audio.received","data":{"timestamp":"2024-01-15T10:30:00.000Z"}}
```

### 4. Check DynamoDB

```bash
aws dynamodb scan --table-name dev-websocket-connections --region us-east-1
```

Should show your connection entry.

### 5. Check CloudWatch Logs

```bash
# Connect handler logs
aws logs tail /aws/lambda/dev-websocket-connect --follow

# Send audio handler logs
aws logs tail /aws/lambda/dev-websocket-send-audio --follow
```

## Configuration for iOS App

Update your iOS app configuration with the WebSocket URL:

```swift
// Config.swift
struct APIConfig {
    static let websocketURL = "wss://abc123xyz.execute-api.us-east-1.amazonaws.com/dev"
    static let cognitoUserPoolId = "us-east-1_xxxxxxxxx"
    static let cognitoClientId = "xxxxxxxxxxxxxxxxxxxxxxxxxx"
}
```

## Monitoring and Debugging

### CloudWatch Logs

Each Lambda function logs to CloudWatch:

- `/aws/lambda/dev-websocket-connect`
- `/aws/lambda/dev-websocket-disconnect`
- `/aws/lambda/dev-websocket-send-audio`
- `/aws/lambda/dev-websocket-default`

### CloudWatch Metrics

Monitor these metrics in CloudWatch:

1. **API Gateway**
   - `ConnectCount`: Number of new connections
   - `MessageCount`: Number of messages sent/received
   - `IntegrationError`: Lambda integration errors
   - `ClientError`: Client-side errors (4xx)
   - `ExecutionError`: Server-side errors (5xx)

2. **Lambda**
   - `Invocations`: Number of invocations
   - `Duration`: Execution time
   - `Errors`: Number of errors
   - `Throttles`: Number of throttled requests

3. **DynamoDB**
   - `ConsumedReadCapacityUnits`: Read capacity usage
   - `ConsumedWriteCapacityUnits`: Write capacity usage

### Enable Debug Logging

Add `DEBUG=true` to Lambda environment variables:

```bash
aws lambda update-function-configuration \
  --function-name dev-websocket-send-audio \
  --environment Variables={DEBUG=true,OPENAI_API_KEY=sk-...} \
  --region us-east-1
```

## Troubleshooting

### Issue: Connection Fails Immediately

**Possible Causes:**
- Missing userId in query string
- Invalid WebSocket URL
- CORS issues (should not apply to WebSocket)

**Solution:**
```bash
# Check Lambda logs
aws logs tail /aws/lambda/dev-websocket-connect --follow --region us-east-1
```

### Issue: No Transcription Received

**Possible Causes:**
- Invalid OpenAI API key
- Audio format incorrect (must be PCM16)
- OpenAI API rate limit reached

**Solution:**
1. Verify API key is correct:
   ```bash
   aws lambda get-function-configuration \
     --function-name dev-websocket-send-audio \
     --query 'Environment.Variables.OPENAI_API_KEY'
   ```

2. Check send-audio logs:
   ```bash
   aws logs tail /aws/lambda/dev-websocket-send-audio --follow
   ```

### Issue: High Costs

**Possible Causes:**
- Connections not closing properly
- Too many DynamoDB writes
- Lambda execution time too long

**Solution:**
1. Check DynamoDB item count:
   ```bash
   aws dynamodb describe-table \
     --table-name dev-websocket-connections \
     --query 'Table.ItemCount'
   ```

2. Enable TTL to auto-cleanup (already enabled in CDK)
3. Review Lambda execution times in CloudWatch

### Issue: Lambda Timeout

**Possible Causes:**
- OpenAI API response slow
- Large audio chunks
- Network issues

**Solution:**
1. Increase Lambda timeout (currently 60s for send-audio):
   ```typescript
   // In websocket-stack.ts
   timeout: cdk.Duration.seconds(90),
   ```

2. Send smaller audio chunks from client
3. Implement retry logic

## Updating the Stack

### Update Lambda Code

```bash
# Make code changes
cd backend
npm run build

# Redeploy
cd infrastructure
npm run deploy:dev
```

### Update Environment Variables

```bash
# Update OpenAI API key
export OPENAI_API_KEY=sk-new-key
npm run deploy:dev
```

### Rollback Deployment

```bash
# Rollback to previous version
aws cloudformation update-stack \
  --stack-name SimpleStack \
  --use-previous-template \
  --region us-east-1
```

## Cleanup

To remove all resources:

```bash
cd infrastructure
npm run destroy

# Confirm deletion when prompted
```

**Warning:** This will delete:
- WebSocket API
- All Lambda functions
- DynamoDB table (and all connection data)
- IAM roles and policies

## Security Considerations

1. **Authentication**: Connections require valid userId (consider adding Cognito JWT validation)
2. **API Keys**: OpenAI API key stored in Lambda environment (consider using AWS Secrets Manager)
3. **Rate Limiting**: No built-in rate limiting (consider adding throttling)
4. **Connection TTL**: Connections auto-expire after 24 hours
5. **HTTPS Only**: WebSocket uses WSS (encrypted)

## Performance Optimization

1. **Lambda Memory**: Increase for better performance
   ```typescript
   memorySize: 1024, // or 2048
   ```

2. **Connection Pooling**: Reuse OpenAI WebSocket connections
3. **Batching**: Send audio chunks in optimal sizes (100-200ms)
4. **Caching**: Cache OpenAI sessions in memory

## Cost Estimation

**Monthly costs for moderate usage (1000 hours of transcription):**

- **API Gateway WebSocket**: ~$30
  - Connections: $1 per million connection minutes
  - Messages: $1 per million messages

- **Lambda**: ~$20
  - Invocations: First 1M free
  - Duration: $0.0000166667 per GB-second

- **DynamoDB**: ~$5
  - Pay-per-request pricing
  - 1M write requests ≈ $1.25

- **OpenAI Realtime API**: Variable (see OpenAI pricing)
  - Audio input: ~$0.06 per minute
  - Transcription: Included with Realtime API

**Total AWS costs**: ~$55/month (excluding OpenAI)

## Support

For issues or questions:
1. Check CloudWatch Logs
2. Review this deployment guide
3. Consult AWS documentation
4. Check OpenAI Realtime API status

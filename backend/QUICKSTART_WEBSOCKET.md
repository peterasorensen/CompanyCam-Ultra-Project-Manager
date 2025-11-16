# WebSocket API Quick Start Guide

## 5-Minute Setup

### 1. Set Environment Variable
```bash
export OPENAI_API_KEY=sk-your-actual-openai-api-key
```

### 2. Install Dependencies
```bash
cd /Users/Apple/workspace/gauntlet/CompanyCamProjectManagement/backend
npm install

cd infrastructure
npm install
```

### 3. Deploy
```bash
npm run deploy:dev
```

### 4. Note the WebSocket URL
After deployment completes, you'll see:
```
Outputs:
SimpleStack.WebSocketApiUrl = wss://abc123xyz.execute-api.us-east-1.amazonaws.com/dev
```

### 5. Test Connection
```bash
# Install wscat if you haven't already
npm install -g wscat

# Connect to your WebSocket API
wscat -c "wss://abc123xyz.execute-api.us-east-1.amazonaws.com/dev?userId=test-user-123"
```

### 6. Send Test Audio
After connecting, type:
```json
{"action":"sendAudio","data":{"audio":"SGVsbG8gV29ybGQ=","sampleRate":16000}}
```

Expected response:
```json
{"type":"audio.received","data":{"timestamp":"2024-11-13T..."}}
```

## What Was Deployed?

- **WebSocket API**: Real-time audio transcription endpoint
- **4 Lambda Functions**: Connect, disconnect, send-audio, default
- **DynamoDB Table**: Connection management with auto-cleanup
- **IAM Roles**: Proper permissions for Lambda and API Gateway

## Architecture at a Glance

```
iOS App
  ↓ (WSS)
API Gateway WebSocket
  ↓
Lambda Functions
  ↓
OpenAI Realtime API
  ↓
Transcription + Structured Data
  ↓
Back to iOS App
```

## iOS Integration

Update your iOS app with the WebSocket URL:

```swift
let websocketURL = "wss://abc123xyz.execute-api.us-east-1.amazonaws.com/dev"
let userId = "user-123" // From Cognito

let url = URL(string: "\(websocketURL)?userId=\(userId)")!
let webSocket = URLSession.shared.webSocketTask(with: url)
webSocket.resume()
```

## Next Steps

1. **Test with real audio**: Send actual PCM16 audio from iOS
2. **Monitor CloudWatch**: Check logs for debugging
3. **Review costs**: Monitor AWS billing dashboard
4. **Read full docs**:
   - `WEBSOCKET_API.md` - Complete API reference
   - `WEBSOCKET_DEPLOYMENT.md` - Detailed deployment guide
   - `IMPLEMENTATION_SUMMARY.md` - Architecture overview

## Key Files

| File | Purpose |
|------|---------|
| `infrastructure/lib/websocket-stack.ts` | CDK infrastructure |
| `src/functions/websocket/connect.ts` | Connection handler |
| `src/functions/websocket/send-audio.ts` | Audio processing |
| `src/services/openai-realtime.ts` | OpenAI integration |
| `src/utils/websocket.ts` | Message utilities |

## Common Issues

### "Connection failed"
→ Check userId in query string

### "No transcription received"
→ Verify OpenAI API key is set and valid

### "Lambda timeout"
→ Check CloudWatch logs for errors

## Resources

- **CloudWatch Logs**: `/aws/lambda/dev-websocket-*`
- **DynamoDB Table**: `dev-websocket-connections`
- **API Gateway**: AWS Console → API Gateway → WebSocket APIs

## Cleanup

To remove everything:
```bash
cd infrastructure
npm run destroy
```

---

That's it! You now have a fully functional WebSocket API for real-time audio transcription.

For detailed documentation, see:
- `WEBSOCKET_API.md`
- `WEBSOCKET_DEPLOYMENT.md`
- `IMPLEMENTATION_SUMMARY.md`

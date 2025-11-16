# WebSocket API for Real-time Audio Transcription

## Overview

This WebSocket API provides real-time audio transcription using OpenAI's Realtime API. It enables iOS clients to stream audio data and receive transcription deltas and structured project data in real-time.

## WebSocket URL

After deployment, the WebSocket URL will be available in the CloudFormation outputs:
```
wss://{api-id}.execute-api.{region}.amazonaws.com/{stage}
```

## Connection

### Establishing Connection

Connect to the WebSocket API with a userId in the query string:

```
wss://{api-id}.execute-api.{region}.amazonaws.com/{stage}?userId={userId}
```

**Query Parameters:**
- `userId` (required): The authenticated user's ID from Cognito

**Connection Flow:**
1. Client initiates WebSocket connection with userId
2. Lambda validates connection and stores in DynamoDB
3. Returns 200 OK if successful
4. Connection is maintained until client disconnects

## Routes

### $connect
- **Description**: Handles new WebSocket connections
- **Authentication**: Requires valid userId in query string
- **Action**: Stores connection in DynamoDB with TTL of 24 hours

### $disconnect
- **Description**: Handles WebSocket disconnections
- **Action**: Removes connection from DynamoDB and cleans up OpenAI sessions

### $default
- **Description**: Fallback route for unmatched messages
- **Action**: Returns available actions to client

### sendAudio
- **Description**: Send audio chunks for transcription
- **Action**: Forwards audio to OpenAI Realtime API and streams back transcription deltas

## Message Formats

### Client → Server

#### Send Audio Chunk
```json
{
  "action": "sendAudio",
  "data": {
    "audio": "base64_encoded_pcm16_audio_data",
    "sampleRate": 16000
  }
}
```

**Audio Format Requirements:**
- Format: PCM16 (16-bit linear PCM)
- Sample Rate: 16000 Hz (recommended)
- Encoding: Base64
- Chunk Size: 100-200ms of audio recommended

### Server → Client

#### Audio Received Acknowledgment
```json
{
  "type": "audio.received",
  "data": {
    "timestamp": "2024-01-15T10:30:00.000Z"
  }
}
```

#### Transcription Delta
```json
{
  "type": "transcription.delta",
  "data": {
    "delta": "partial transcription text",
    "itemId": "item_abc123"
  }
}
```

**Description**: Sent continuously as speech is transcribed. The client should accumulate these deltas to build the full transcription.

#### Structured Output
```json
{
  "type": "structured.output",
  "data": {
    "projectName": "Downtown Office Renovation",
    "description": "Complete interior renovation of downtown office building",
    "industry": "Commercial Construction",
    "address": "123 Main Street, City, State 12345",
    "budget": 500000,
    "startDate": "2024-02-01"
  }
}
```

**Description**: Sent when OpenAI extracts structured project data from the transcription. Fields are optional and only included if mentioned in the audio.

#### Error
```json
{
  "type": "error",
  "data": {
    "message": "Error description",
    "code": "ERROR_CODE"
  }
}
```

**Common Error Codes:**
- `OPENAI_ERROR`: Error from OpenAI Realtime API
- `INVALID_AUDIO`: Audio format is invalid
- `CONNECTION_ERROR`: WebSocket connection issue

#### Info (Default Route)
```json
{
  "type": "info",
  "data": {
    "message": "Message received on default route",
    "availableActions": ["sendAudio"],
    "timestamp": "2024-01-15T10:30:00.000Z"
  }
}
```

## Usage Flow

### 1. Establish Connection
```javascript
const ws = new WebSocket('wss://{api-id}.execute-api.{region}.amazonaws.com/dev?userId=user123');

ws.onopen = () => {
  console.log('Connected to WebSocket API');
};
```

### 2. Send Audio Chunks
```javascript
// Record audio and convert to PCM16 base64
const audioBase64 = convertAudioToBase64PCM16(audioData);

ws.send(JSON.stringify({
  action: 'sendAudio',
  data: {
    audio: audioBase64,
    sampleRate: 16000
  }
}));
```

### 3. Receive Transcription Deltas
```javascript
let accumulatedTranscription = '';

ws.onmessage = (event) => {
  const message = JSON.parse(event.data);

  switch (message.type) {
    case 'transcription.delta':
      accumulatedTranscription += message.data.delta;
      console.log('Current transcription:', accumulatedTranscription);
      break;

    case 'structured.output':
      console.log('Extracted project data:', message.data);
      // Use this data to pre-fill the project creation form
      break;

    case 'error':
      console.error('Error:', message.data.message);
      break;
  }
};
```

### 4. Close Connection
```javascript
ws.close();
```

## iOS Implementation Example

### AVAudioEngine Setup
```swift
import AVFoundation

class AudioStreamManager {
    private var audioEngine: AVAudioEngine!
    private var inputNode: AVAudioInputNode!
    private var webSocket: URLSessionWebSocketTask!

    func startRecording() {
        audioEngine = AVAudioEngine()
        inputNode = audioEngine.inputNode

        let recordingFormat = AVAudioFormat(
            commonFormat: .pcmFormatInt16,
            sampleRate: 16000,
            channels: 1,
            interleaved: false
        )!

        inputNode.installTap(onBus: 0, bufferSize: 4096, format: recordingFormat) { [weak self] buffer, _ in
            self?.sendAudioChunk(buffer: buffer)
        }

        try? audioEngine.start()
    }

    func sendAudioChunk(buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.int16ChannelData else { return }

        let audioData = Data(
            bytes: channelData[0],
            count: Int(buffer.frameLength) * MemoryLayout<Int16>.size
        )

        let base64Audio = audioData.base64EncodedString()

        let message: [String: Any] = [
            "action": "sendAudio",
            "data": [
                "audio": base64Audio,
                "sampleRate": 16000
            ]
        ]

        let jsonData = try! JSONSerialization.data(withJSONObject: message)
        webSocket.send(.string(String(data: jsonData, encoding: .utf8)!)) { error in
            if let error = error {
                print("WebSocket send error: \(error)")
            }
        }
    }
}
```

## OpenAI Realtime API Integration

The backend automatically manages connections to OpenAI's Realtime API:

1. **Session Creation**: When the first audio chunk is received, a new OpenAI Realtime session is created
2. **Configuration**: Session is configured for:
   - Model: `gpt-4o-realtime-preview-2024-10-01`
   - Input Audio Format: PCM16
   - Voice Activity Detection (VAD) enabled
   - Transcription enabled via Whisper
3. **Audio Streaming**: Audio chunks are appended to the input buffer
4. **Transcription**: Server-side VAD detects speech and triggers transcription
5. **Extraction**: GPT-4o-mini extracts structured project data from completed transcriptions

## DynamoDB Connection Table

The connections are stored in DynamoDB with the following schema:

```
{
  "connectionId": "string (Partition Key)",
  "userId": "string (GSI Partition Key)",
  "connectedAt": "ISO 8601 timestamp",
  "openaiSessionId": "string (optional)",
  "ttl": "number (24 hours from connection)"
}
```

## Environment Variables

Required environment variables for Lambda functions:

- `CONNECTIONS_TABLE`: DynamoDB table name for WebSocket connections
- `OPENAI_API_KEY`: OpenAI API key for Realtime API access
- `WEBSOCKET_API_ENDPOINT`: WebSocket API endpoint URL
- `COGNITO_USER_POOL_ID`: Cognito User Pool ID for authentication

## Deployment

1. Set environment variables:
   ```bash
   export OPENAI_API_KEY=sk-...
   ```

2. Deploy infrastructure:
   ```bash
   cd infrastructure
   npm run deploy:dev
   ```

3. Note the WebSocket URL from CloudFormation outputs

## Monitoring

- **CloudWatch Logs**: All Lambda functions log to CloudWatch with structured JSON logging
- **DynamoDB Metrics**: Monitor connection table read/write capacity
- **WebSocket Metrics**: Track connections, messages, and errors in API Gateway metrics

## Best Practices

1. **Audio Chunking**: Send audio in 100-200ms chunks for optimal real-time performance
2. **Error Handling**: Always handle `error` type messages and reconnect if needed
3. **Connection Management**: Close connections when not in use to avoid unnecessary costs
4. **Transcription Accumulation**: Client should accumulate deltas to build full transcription
5. **Structured Data**: Use structured output to pre-fill forms, but allow user editing

## Limitations

- **Connection Duration**: Connections automatically expire after 24 hours (DynamoDB TTL)
- **Lambda Timeout**: send-audio handler has 60 second timeout
- **Audio Format**: Only PCM16 at 16kHz is supported
- **Concurrent Connections**: Limited by AWS API Gateway WebSocket limits (default: 500 per account)

## Cost Optimization

- DynamoDB TTL automatically cleans up stale connections
- Pay-per-request billing for DynamoDB
- Lambda functions only charged when processing messages
- WebSocket connections charged per minute connected and per message

## Troubleshooting

### Connection Fails
- Verify userId is included in query string
- Check Cognito authentication is valid
- Review CloudWatch logs for connection Lambda

### No Transcription Received
- Verify audio format is PCM16 at 16kHz
- Check audio data is properly base64 encoded
- Ensure OPENAI_API_KEY is valid
- Review send-audio Lambda logs

### Structured Output Not Received
- Speak clearly and include all required project fields
- Wait for VAD to detect end of speech
- Check OpenAI API rate limits and quotas

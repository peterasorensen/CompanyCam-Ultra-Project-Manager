# CompanyCam Project Management iOS App

Full-featured iOS app for contractors with AI-powered photo analysis and voice-controlled checklists. Supports 19 industries including roofing, HVAC, solar, landscaping, restoration, and more.

## Features

- **AWS Cognito Authentication**: Secure email-based login with JWT tokens, automatic refresh, and Keychain storage
- **AI Photo Analysis**: Roboflow-powered damage detection with bounding boxes, real-time camera overlays
- **Voice Commands**: Multi-action natural language - "Add 'Install windows', mark 'Paint walls' done, delete 'Old task'" with sequential animations
- **Industry Templates**: Pre-built workflows for 19 contractor industries (Roofing, HVAC, Solar, Restoration, Landscaping, Electrical, Plumbing, and more)
- **Professional Reports**: Generate and export reports (PDF, Share, Print) for insurance claims, delivery confirmations, project summaries
- **Swipe-to-Delete**: Manage checklist items with native iOS gestures
- **Offline-First**: Works without internet, syncs when connected

## Tech Stack

- Swift 5.9+, SwiftUI, iOS 16.0+
- OpenAI GPT-4 Vision & Whisper for AI features
- AWS backend (Cognito, RDS Postgres, Lambda, S3, API Gateway)
- MVVM architecture with async/await and Combine

## Quick Start

### 1. Create Xcode Project

```bash
# Open Xcode > File > New > Project > iOS App
# Name: CompanyCamProjectManagement
# Interface: SwiftUI, Language: Swift

# Drag CompanyCamProjectManagement/ folder into project navigator
```

### 2. Authentication Setup

AWS Cognito is pre-configured in `Config/AppConfiguration.swift`:

```swift
static let cognitoUserPoolId = "us-east-1_VK25joRoN"
static let cognitoClientId = "1c0lmmnpfi9igfm818r9jojh0u"
static let backendBaseURL = "https://p9j1rtwfbe.execute-api.us-east-1.amazonaws.com/prod"
```

**First Run**: Tap "Sign Up" to create an account. Check your email for verification link before signing in.

See `AUTHENTICATION.md` for complete auth documentation.

### 3. Build and Run

Press `Cmd + R`. Camera features require a physical device.

## Project Structure

```
CompanyCamProjectManagement/
├── Config/                   # App configuration (Cognito, API keys)
├── Models/                   # Data models
│   └── IndustryTemplates/    # 19 industry configs
├── Services/                 # Business logic (Auth, AI, Voice, Sync)
├── AIDetection/              # Damage/material/volume detection
├── Networking/               # API client, Auth manager, S3 upload
├── ViewModels/               # MVVM presentation (Auth, Projects, etc.)
├── Views/                    # SwiftUI interface
│   ├── Auth/                 # Login, SignUp screens
│   └── ...                   # Projects, Camera, Checklists, Reports
└── AWS-Architecture/         # Backend deployment specs
```

## Deploying AWS Backend

### Database (RDS Postgres)

```bash
aws rds create-db-instance \
    --db-instance-identifier companycam-db \
    --db-instance-class db.t3.medium \
    --engine postgres \
    --master-username postgres \
    --master-user-password YOUR_PASSWORD \
    --allocated-storage 20

# Run schema
psql -h your-endpoint.amazonaws.com -U postgres < AWS-Architecture/RDS-PostgreSQL-Schema.sql
```

Creates 15 tables including users, projects, photos (with JSONB for AI metadata), checklists, reports.

### S3 Buckets

```bash
aws s3 mb s3://companycam-photos-prod
aws s3 mb s3://companycam-videos-prod
aws s3 mb s3://companycam-reports-prod

# Enable CORS for iOS uploads
aws s3api put-bucket-cors --bucket companycam-photos-prod --cors-configuration '{
  "CORSRules": [{
    "AllowedOrigins": ["*"],
    "AllowedMethods": ["GET", "PUT", "POST", "DELETE"],
    "AllowedHeaders": ["*"]
  }]
}'
```

### Lambda Functions

See `AWS-Architecture/Lambda-Functions-Spec.md` for 25+ function specs.

Key functions:
- `auth-login`: JWT authentication
- `photo-processor`: AI analysis worker (triggered by S3 uploads)
- `projects-*`, `checklists-*`, `reports-*`: CRUD operations

Deploy example:
```bash
cd lambda-functions/auth-login
zip -r function.zip .
aws lambda create-function \
    --function-name auth-login \
    --runtime nodejs18.x \
    --handler index.handler \
    --zip-file fileb://function.zip \
    --role arn:aws:iam::ACCOUNT:role/lambda-role
```

### API Gateway

```bash
aws apigateway create-rest-api --name CompanyCamAPI

# Create 40+ endpoints per AWS-Architecture/API-Gateway-Endpoints.md
# Example: POST /auth/login → auth-login Lambda
# Example: GET /projects → projects-list Lambda
# Example: POST /photos/upload → photos-upload Lambda
```

Update `Configuration.swift` with API Gateway URL.

### WebSocket (Optional)

```bash
aws apigatewayv2 create-api \
    --name CompanyCamWebSocket \
    --protocol-type WEBSOCKET \
    --route-selection-expression '$request.body.action'
```

For real-time checklist updates across devices.

## How It Works

### AI Photo Analysis

1. User captures photo in camera view
2. `AIDetectionService` sends to OpenAI Vision or Replicate
3. Returns damages, materials, or volume estimates with bounding boxes
4. Results rendered as overlay on image
5. Metadata saved to photo model (JSONB in database)

```swift
let result = try await AIDetectionService().detectDamage(
    in: image,
    options: DamageDetectionOptions(types: [.hailImpact, .missingShingles])
)
// result.damages = [Damage(type: .hailImpact, confidence: 0.88, boundingBox: ...)]
```

### Voice Commands

1. User taps mic, speaks command
2. Apple Speech framework transcribes
3. `NLPService` sends to GPT-4 for intent extraction
4. Executes action (complete task, add task, query status, etc.)
5. Text-to-speech confirmation

```swift
let intent = try await NLPService().processCommand(
    "Mark roof inspection complete",
    context: .checklist(id: "123")
)
// Completes matching task if confidence > 85%
```

### Industry Templates

19 pre-built templates in `Models/IndustryTemplates/`:

```swift
let templates = IndustryTemplateFactory.getAllTemplates()
let roofing = templates.first { $0.industry == .roofing }
// Contains: 12 checklist items, AI detection categories, material types, report templates
```

Each template includes industry-specific workflows, time estimates, and AI detection keywords.

### Offline Sync

Changes saved to CoreData when offline, queued in `OfflineSyncManager`. Background sync runs every 5 minutes. Conflicts resolved with configurable strategy (use_local, use_server, merge).

## Development

### Mock Mode

Test without backend:

```swift
// In Configuration.swift
static let useMockServices = true
```

AI detection returns fake bounding boxes, voice commands parse locally.

### Testing

```bash
xcodebuild test -scheme CompanyCamProjectManagement
# Or Cmd + U in Xcode
```

## Architecture

- **Pattern**: MVVM with Clean Architecture
- **Flow**: SwiftUI View → ViewModel (@Published) → Service (protocol) → Networking → AWS
- **Concurrency**: async/await, Combine publishers
- **Storage**: CoreData (offline), RDS Postgres (backend)
- **AI Providers**: OpenAI (dev), Replicate fine-tuned models (prod)

## Requirements

- iOS 16.0+, Swift 5.9+, Xcode 15.0+
- Permissions: Camera, Microphone, Speech Recognition, Photos, Location
- AWS account for backend deployment

## License

Proprietary - CompanyCam

---

Built with SwiftUI · async/await · Protocol-oriented design · MVVM architecture

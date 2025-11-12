# AWS Cognito Authentication Integration

This document describes the AWS Cognito authentication system integrated into the CompanyCam iOS app.

## Overview

The iOS app now includes a complete authentication system powered by AWS Cognito, featuring:
- Modern, sleek login and sign-up screens
- Email-based authentication
- Secure token storage in iOS Keychain
- Automatic token refresh
- Protected API endpoints

## AWS Cognito Configuration

### Backend Resources
The authentication infrastructure is deployed via AWS CDK and includes:

- **User Pool ID**: `us-east-1_VK25joRoN`
- **Client ID**: `1c0lmmnpfi9igfm818r9jojh0u`
- **Region**: `us-east-1`
- **API Base URL**: `https://p9j1rtwfbe.execute-api.us-east-1.amazonaws.com/prod`

### Password Policy
Cognito enforces the following password requirements:
- Minimum 8 characters
- At least one uppercase letter
- At least one lowercase letter
- At least one number

## Architecture

### Components

1. **AuthenticationService** (`Services/AuthenticationService.swift`)
   - Singleton service managing all authentication operations
   - Handles sign up, sign in, sign out, and token refresh
   - Stores tokens securely in iOS Keychain
   - Publishes authentication state changes

2. **AuthViewModel** (`ViewModels/AuthViewModel.swift`)
   - SwiftUI view model for authentication screens
   - Manages loading states and error messages
   - Bridges UI with AuthenticationService

3. **LoginView** (`Views/Auth/LoginView.swift`)
   - Modern, gradient-based login screen
   - Email and password input fields
   - Real-time validation and error handling
   - Link to sign-up screen

4. **SignUpView** (`Views/Auth/SignUpView.swift`)
   - User registration screen
   - Password strength indicator
   - Email verification flow
   - Real-time password validation

5. **AuthManager** (`Networking/AuthManager.swift`)
   - Actor-based token management for API requests
   - Automatic token refresh before expiration
   - Integrates with APIClient for authenticated requests

6. **APIClient** (`Networking/APIClient.swift`)
   - Automatically includes Bearer token in all API requests
   - Handles 401 responses by refreshing tokens

## User Flow

### Sign Up Flow
1. User taps "Sign Up" from login screen
2. User enters email and password (with validation)
3. Password requirements are shown in real-time
4. On successful registration, verification email is sent
5. User must verify email before signing in
6. Success message displayed, then redirected to login

### Sign In Flow
1. User enters email and password
2. App sends credentials to Cognito via backend Lambda
3. On success, tokens are stored in Keychain
4. App updates authentication state
5. User sees main app interface

### Token Management
- Access tokens are stored securely in iOS Keychain
- Tokens are automatically included in API requests
- AuthManager refreshes tokens before expiration (5-minute buffer)
- On refresh failure, user is signed out

### Sign Out Flow
1. User navigates to Settings > Sign Out
2. Confirmation dialog appears
3. On confirmation, all tokens are removed from Keychain
4. Authentication state updates
5. User sees login screen

## API Endpoints

The backend provides three authentication endpoints:

### POST /auth/register
Register a new user account.

**Request:**
```json
{
  "email": "user@example.com",
  "password": "Password123"
}
```

**Response (200):**
```json
{
  "message": "User registered successfully. Please check your email to verify your account."
}
```

### POST /auth/login
Sign in with email and password.

**Request:**
```json
{
  "email": "user@example.com",
  "password": "Password123"
}
```

**Response (200):**
```json
{
  "AuthenticationResult": {
    "AccessToken": "eyJra...",
    "RefreshToken": "eyJjd...",
    "IdToken": "eyJra...",
    "ExpiresIn": 3600,
    "TokenType": "Bearer"
  }
}
```

### POST /auth/refresh
Refresh access token using refresh token.

**Request:**
```json
{
  "refreshToken": "eyJjd..."
}
```

**Response (200):**
```json
{
  "AuthenticationResult": {
    "AccessToken": "eyJra...",
    "IdToken": "eyJra...",
    "ExpiresIn": 3600,
    "TokenType": "Bearer"
  }
}
```

## Security Features

### Token Storage
- Tokens are stored in iOS Keychain with `kSecAttrAccessibleAfterFirstUnlock`
- Keychain service identifier: `com.companycam.auth`
- Keys: `accessToken`, `refreshToken`, `idToken`

### Token Types
- **Access Token**: Short-lived token for API authentication (1 hour)
- **ID Token**: Contains user claims (email, user ID, verification status)
- **Refresh Token**: Long-lived token for obtaining new access tokens

### JWT Decoding
The app decodes ID tokens to extract user information:
- Email address
- User ID (sub claim)
- Email verification status

### Automatic Protection
All API requests through `APIClient` automatically include:
- Bearer token in Authorization header
- Automatic token refresh when needed
- 401 handling with re-authentication

## Usage Examples

### Check Authentication State
```swift
let authService = AuthenticationService.shared
if authService.isAuthenticated {
    print("User is logged in")
    print("Email: \(authService.currentUser?.email ?? "N/A")")
}
```

### Sign In
```swift
let viewModel = AuthViewModel()
await viewModel.signIn(email: "user@example.com", password: "Password123")
```

### Sign Out
```swift
let authService = AuthenticationService.shared
authService.signOut()
```

### Make Authenticated API Request
```swift
// APIClient automatically handles authentication
let client = APIClient.shared
let projects: [Project] = try await client.request(
    .projects,
    method: .get
)
```

## Testing

### Test Account Creation
1. Launch the app in simulator or device
2. Tap "Sign Up" on login screen
3. Enter a valid email address (you must have access to this email)
4. Create a password meeting all requirements
5. Tap "Create Account"
6. Check your email for verification link
7. Click verification link
8. Return to app and sign in

### Testing Protected Endpoints
1. Sign in to the app
2. Navigate to Projects, Photos, or Checklists
3. All API calls will automatically include authentication
4. Try signing out and accessing protected features (should redirect to login)

## Error Handling

The app handles various authentication errors:

| Error | Message | User Action |
|-------|---------|-------------|
| Invalid credentials | "Invalid email or password" | Check credentials and retry |
| User not confirmed | "Please verify your email address" | Check email for verification link |
| Weak password | "Password must be at least 8 characters..." | Create stronger password |
| User exists | "An account with this email already exists" | Use different email or sign in |
| Network error | "Network error: [details]" | Check internet connection |
| Expired token | "Your session has expired..." | Sign in again |

## Configuration

### Update Cognito Settings
If you need to change Cognito settings, update these files:

1. **AppConfiguration.swift**
```swift
static let cognitoUserPoolId = "YOUR_USER_POOL_ID"
static let cognitoClientId = "YOUR_CLIENT_ID"
static let cognitoRegion = "YOUR_REGION"
static let backendBaseURL = "YOUR_API_GATEWAY_URL"
```

2. **Backend CDK Stack** (`backend/infrastructure/lib/backend-stack.ts`)
   - Update Cognito configuration
   - Redeploy with `npx cdk deploy`

## Troubleshooting

### "Invalid email or password" on correct credentials
- Ensure email is verified (check inbox/spam)
- Wait a few minutes after verification before signing in
- Check that backend Lambda functions are deployed

### Token refresh fails
- Check network connectivity
- Verify backend API is accessible
- Check CloudWatch logs for Lambda errors

### Keychain access issues
- Reset simulator: Device > Erase All Content and Settings
- On physical device: Sign out and sign in again
- Check app capabilities include Keychain Sharing

### Email verification not received
- Check spam folder
- Verify SES is out of sandbox mode in production
- Check Cognito email configuration in AWS Console

## Best Practices

1. **Never hardcode credentials** - Use environment variables or secure storage
2. **Always handle auth state changes** - Listen to `isAuthenticated` publisher
3. **Implement proper error handling** - Show meaningful messages to users
4. **Test token refresh** - Verify automatic refresh works before expiration
5. **Secure keychain access** - Use appropriate accessibility settings
6. **Log auth events** - For debugging and security auditing
7. **Handle offline scenarios** - Gracefully handle network errors

## Future Enhancements

Potential improvements for the authentication system:

- [ ] Biometric authentication (Face ID / Touch ID)
- [ ] Social login (Google, Apple, Facebook)
- [ ] Password reset flow
- [ ] Multi-factor authentication (MFA)
- [ ] Email change functionality
- [ ] Account deletion
- [ ] Session management across devices
- [ ] "Remember me" functionality
- [ ] OAuth 2.0 PKCE flow

## Support

For issues or questions:
1. Check CloudWatch logs in AWS Console
2. Review API Gateway logs
3. Verify Cognito user pool configuration
4. Check app logs for detailed error messages

## License

Copyright 2025 CompanyCam. All rights reserved.

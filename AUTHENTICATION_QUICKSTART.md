# Authentication Quick Start Guide

Get started with AWS Cognito authentication in the CompanyCam iOS app.

## What's Been Added

The iOS app now has a complete authentication system with:

- **Modern Login Screen**: Beautiful gradient UI with email/password fields
- **Sign Up Flow**: User registration with real-time password validation
- **Email Verification**: AWS Cognito sends verification emails automatically
- **Secure Token Storage**: All tokens stored in iOS Keychain
- **Auto Token Refresh**: Tokens refresh automatically before expiration
- **Protected API Calls**: All backend requests include authentication
- **User Profile**: Shows email and verification status in Settings

## Quick Test

### 1. Launch the App
Open the project in Xcode and run on simulator or device. You'll see the login screen.

### 2. Create an Account
1. Tap **"Sign Up"**
2. Enter your email (must be a real email you can access)
3. Create a password with:
   - At least 8 characters
   - One uppercase letter
   - One lowercase letter
   - One number
4. Tap **"Create Account"**
5. Check your email for verification link

### 3. Verify Your Email
1. Open the verification email from AWS Cognito
2. Click the verification link
3. You'll see a confirmation page

### 4. Sign In
1. Return to the app
2. Enter your email and password
3. Tap **"Sign In"**
4. You'll see the main app interface

### 5. Check Your Profile
1. Navigate to the **Settings** tab
2. See your email and verification status
3. Try the **"Sign Out"** button

## AWS Cognito Details

Your backend is already deployed with these credentials:

```
User Pool ID:    us-east-1_VK25joRoN
Client ID:       1c0lmmnpfi9igfm818r9jojh0u
Region:          us-east-1
API URL:         https://p9j1rtwfbe.execute-api.us-east-1.amazonaws.com/prod
```

## Password Requirements

Passwords must include:
- ✓ Minimum 8 characters
- ✓ At least one uppercase letter (A-Z)
- ✓ At least one lowercase letter (a-z)
- ✓ At least one number (0-9)

## Features

### Login Screen
- Modern gradient background
- Email and password fields
- Show/hide password toggle
- Error messages with details
- Loading state during sign in
- Link to sign up

### Sign Up Screen
- Real-time password validation
- Visual password requirements checklist
- Password matching indicator
- Email format validation
- Success message after registration
- Auto-dismiss after success

### Authentication Flow
- Automatic token storage in Keychain
- Bearer tokens added to all API requests
- Token refresh before expiration
- Sign out clears all tokens
- Redirects to login when not authenticated

### Settings Integration
- Displays user email
- Shows email verification status
- Sign out button with confirmation
- Graceful state management

## File Structure

```
CompanyCamProjectManagement/
├── Config/
│   └── AppConfiguration.swift          # Cognito configuration
├── Services/
│   └── AuthenticationService.swift     # Core auth logic
├── ViewModels/
│   └── AuthViewModel.swift             # UI state management
├── Views/
│   └── Auth/
│       ├── LoginView.swift             # Login screen
│       └── SignUpView.swift            # Registration screen
├── Networking/
│   ├── AuthManager.swift               # Token management for API
│   └── APIClient.swift                 # Authenticated requests
└── CompanyCamProjectManagementApp.swift # App entry point
```

## Troubleshooting

### Issue: "Invalid email or password"
**Solution**: Make sure you verified your email by clicking the link sent to your inbox.

### Issue: "User already exists"
**Solution**: This email is already registered. Use the sign in screen instead.

### Issue: Email not received
**Solution**:
- Check your spam folder
- Make sure you entered a valid email address
- Wait a few minutes for delivery

### Issue: App crashes on sign in
**Solution**:
- Clean build folder (Cmd+Shift+K)
- Delete and reinstall the app
- Check the console for error messages

### Issue: Token expired error
**Solution**: This is normal after 1 hour. Just sign in again. The app will automatically refresh tokens before they expire during normal use.

## API Endpoints

The backend provides these authentication endpoints:

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/auth/register` | POST | Create new user account |
| `/auth/login` | POST | Sign in and get tokens |
| `/auth/refresh` | POST | Refresh expired tokens |

All project/photo/checklist endpoints require authentication:
- `/projects/*`
- `/photos/*`
- `/checklists/*`

## Testing Tips

1. **Test Sign Up**: Use a real email address you can access
2. **Test Error Handling**: Try wrong password, unverified email
3. **Test Token Refresh**: Leave app running for over an hour
4. **Test Sign Out**: Verify you're returned to login screen
5. **Test Persistence**: Close and reopen app (should stay logged in)

## Next Steps

After testing authentication, you can:

1. Create projects using the authenticated API
2. Upload photos with automatic auth headers
3. Manage checklists with user-specific data
4. Generate reports for authenticated users

## Security Notes

- Tokens are stored securely in iOS Keychain
- Never logged or displayed in UI
- Automatically cleared on sign out
- Refresh tokens are used to get new access tokens
- All API communication uses HTTPS

## Need Help?

- See `AUTHENTICATION.md` for complete documentation
- Check AWS Console > Cognito for user management
- Review CloudWatch logs for Lambda errors
- Check API Gateway logs for request/response details

---

**Happy Building!** 🚀

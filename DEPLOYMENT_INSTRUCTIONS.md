# Deployment Instructions for Image Loading Fix

## Issue Summary
Images were not displaying in project and checklist views because the S3 buckets were not configured for public read access. The iOS app was receiving 403 Forbidden errors when attempting to download images from S3.

## Changes Made

### 1. Backend Infrastructure Changes
**File:** `/Users/Apple/workspace/gauntlet/CompanyCamProjectManagement/backend/infrastructure/lib/simple-stack.ts`

Modified the S3 bucket configurations to enable public read access:

- Added `publicReadAccess: true` to both photosBucket and videosBucket
- Added `blockPublicAccess: s3.BlockPublicAccess.BLOCK_ACLS` (allows bucket policy but blocks ACLs)
- Added explicit bucket policy to grant public GetObject permissions

### 2. iOS App Improvements
**File:** `/Users/Apple/workspace/gauntlet/CompanyCamProjectManagement/CompanyCamProjectManagement/Services/S3ImageCache.swift`

Enhanced error handling and logging:
- Added detailed HTTP status code logging (403, 404, etc.)
- Added specific error messages for access denied and not found errors
- Added network error handling with error details
- Added new `networkError` case to `CacheError` enum

**File:** `/Users/Apple/workspace/gauntlet/CompanyCamProjectManagement/CompanyCamProjectManagement/Views/Projects/ProjectDetailView.swift`

Added URL validation logging:
- Checks for empty s3Url values
- Validates URL format before attempting to load

## Deployment Steps

### Step 1: Deploy Backend Infrastructure Changes

1. Navigate to the backend infrastructure directory:
```bash
cd /Users/Apple/workspace/gauntlet/CompanyCamProjectManagement/backend/infrastructure
```

2. Install dependencies (if not already done):
```bash
npm install
```

3. Deploy the updated stack:
```bash
npm run deploy
```

This will update the S3 bucket policies to allow public read access.

### Step 2: Verify S3 Bucket Permissions

After deployment, verify the bucket permissions:

1. Log into AWS Console
2. Navigate to S3
3. Find the photos bucket (named like `dev-companycam-photos-{account-id}`)
4. Check the bucket policy - it should include a statement allowing public GetObject access
5. Under "Permissions" -> "Block public access", verify that only ACLs are blocked, not bucket policies

### Step 3: Test Image Loading

1. Build and run the iOS app
2. Navigate to a project with photos
3. Check the Xcode console for log messages:
   - Look for "S3ImageCache" log messages
   - Verify images are loading with HTTP 200 status
   - If you see 403 errors, the bucket policy may not have been applied correctly

### Step 4: Handle Existing Photos (if needed)

If you already have photos in the S3 bucket from before the fix:
- They should now be accessible with the new bucket policy
- No migration is needed - the bucket policy applies to all objects

## Troubleshooting

### Images still not loading

1. **Check the console logs:**
   ```
   Look for messages like:
   - "PhotoThumbnailView - s3Url: '...'"  (verify URL is not empty)
   - "S3ImageCache: HTTP Status ..."      (check for 403/404 errors)
   ```

2. **Verify S3 bucket policy was applied:**
   ```bash
   aws s3api get-bucket-policy --bucket dev-companycam-photos-{account-id}
   ```

   Should return a policy with:
   ```json
   {
     "Effect": "Allow",
     "Principal": "*",
     "Action": "s3:GetObject",
     "Resource": "arn:aws:s3:::bucket-name/*"
   }
   ```

3. **Check if photos exist in backend:**
   - Verify photos are being returned from the `/photos?projectId=...` endpoint
   - Check that `url` and `originalImageUrl` fields are populated

4. **Verify photo records in local SwiftData:**
   - Look for log messages from PhotoService about syncing photos
   - Check that `s3Url` field is being populated correctly

### 403 Forbidden Errors Persist

If you continue to see 403 errors after deployment:

1. Manually update the bucket policy in AWS Console:
   - Go to S3 -> Select bucket -> Permissions -> Bucket Policy
   - Add the policy from the CDK template

2. Check CloudFormation stack events for any policy update failures

3. Verify the CDK deployment completed successfully without errors

## Security Considerations

**Public Read Access:**
- The photos bucket now allows public read access to all objects
- This is appropriate for a photo management application where photos need to be accessible
- Write operations still require authentication (enforced by Lambda functions)
- Consider adding CloudFront CDN in the future for better performance and security

**Alternative Approaches (Future Enhancements):**
- Use pre-signed URLs for time-limited access
- Implement CloudFront with signed cookies/URLs
- Add object-level encryption for sensitive photos

## Verification Checklist

- [ ] CDK deployment completed successfully
- [ ] S3 bucket policy includes public GetObject permissions
- [ ] iOS app builds without errors
- [ ] Images load correctly in project views
- [ ] Images load correctly in checklist views
- [ ] Console logs show HTTP 200 responses
- [ ] No 403 or 404 errors in logs

## Rollback Procedure

If you need to rollback the changes:

1. Revert the infrastructure changes:
```bash
cd backend/infrastructure
git revert <commit-hash>
npm run deploy
```

2. This will remove public read access from the buckets
3. Note: Images will stop loading until the issue is fixed properly

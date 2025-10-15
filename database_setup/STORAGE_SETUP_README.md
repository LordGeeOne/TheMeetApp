# Profile Avatar Storage Setup Guide

## Step 1: Create the Storage Bucket

1. Go to your Supabase Dashboard
2. Navigate to **Storage**
3. Click **"New bucket"**
4. Enter bucket name: `profile-avatars`
5. Set **Public**: `Yes`
6. Click **"Create bucket"**

## Step 2: Set up RLS Policies (Manual Method)

Since SQL policies require admin permissions, create them manually:

1. Go to **Storage** > **profile-avatars** bucket
2. Click on the **"Policies"** tab
3. Click **"New policy"** for each policy below:

### Policy 1: Upload Permission
- **Policy name**: `Users can upload their own profile avatars`
- **Allowed operation**: `INSERT`
- **Target roles**: `authenticated`
- **USING expression**: 
  ```sql
  (bucket_id = 'profile-avatars') AND (auth.uid()::text = (storage.foldername(name))[1])
  ```

### Policy 2: Update Permission  
- **Policy name**: `Users can update their own profile avatars`
- **Allowed operation**: `UPDATE`
- **Target roles**: `authenticated`
- **USING expression**:
  ```sql
  (bucket_id = 'profile-avatars') AND (auth.uid()::text = (storage.foldername(name))[1])
  ```
- **WITH CHECK expression**: (same as USING)
  ```sql
  (bucket_id = 'profile-avatars') AND (auth.uid()::text = (storage.foldername(name))[1])
  ```

### Policy 3: Delete Permission
- **Policy name**: `Users can delete their own profile avatars`
- **Allowed operation**: `DELETE`
- **Target roles**: `authenticated`
- **USING expression**:
  ```sql
  (bucket_id = 'profile-avatars') AND (auth.uid()::text = (storage.foldername(name))[1])
  ```

### Policy 4: Read Permission (Public)
- **Policy name**: `Anyone can view profile avatars`
- **Allowed operation**: `SELECT`
- **Target roles**: `public`
- **USING expression**:
  ```sql
  bucket_id = 'profile-avatars'
  ```

## Step 3: Verify Setup

After running the SQL, test the profile image upload in the app.

## File Structure

The app will upload files with this structure:
```
profile-avatars/
├── [user-id-1]/
│   └── profile.jpg
├── [user-id-2]/
│   └── profile.jpg
└── ...
```

This structure ensures that:
- Each user can only access their own profile folder
- Files are organized by user ID for easy management
- RLS policies can properly enforce access control

## Troubleshooting

If you still get permission errors:
1. Verify the bucket exists and is public
2. Check that RLS policies were created successfully
3. Ensure the user is authenticated when uploading
4. Verify the file path matches the expected pattern: `{user-id}/profile.jpg`
-- Profile Avatars Storage Bucket Setup
-- This script creates the storage bucket and RLS policies for profile avatars

-- IMPORTANT: Storage policies in Supabase need to be created through the Dashboard
-- This SQL is for reference only. Follow the manual steps below instead.

-- Step 1: Create bucket manually in Supabase Dashboard
-- 1. Go to Storage in your Supabase dashboard
-- 2. Click "New bucket"
-- 3. Name: profile-avatars
-- 4. Set to Public: Yes
-- 5. Click Create

-- Step 2: Create policies manually in the Dashboard
-- Go to Storage > profile-avatars bucket > Policies
-- Create these policies:

-- Policy 1: "Users can upload their own profile avatars"
-- Operation: INSERT
-- Policy: 
-- (bucket_id = 'profile-avatars') AND (auth.uid()::text = (storage.foldername(name))[1])

-- Policy 2: "Users can update their own profile avatars"  
-- Operation: UPDATE
-- Policy:
-- (bucket_id = 'profile-avatars') AND (auth.uid()::text = (storage.foldername(name))[1])

-- Policy 3: "Users can delete their own profile avatars"
-- Operation: DELETE
-- Policy:
-- (bucket_id = 'profile-avatars') AND (auth.uid()::text = (storage.foldername(name))[1])

-- Policy 4: "Anyone can view profile avatars"
-- Operation: SELECT
-- Policy:
-- bucket_id = 'profile-avatars'

-- Alternative: Try these SQL commands if you have admin access
-- (Run these one at a time if the manual approach doesn't work)

-- CREATE POLICY "profile_avatars_upload" ON storage.objects
-- FOR INSERT TO authenticated
-- WITH CHECK (bucket_id = 'profile-avatars' AND auth.uid()::text = (storage.foldername(name))[1]);

-- CREATE POLICY "profile_avatars_update" ON storage.objects  
-- FOR UPDATE TO authenticated
-- USING (bucket_id = 'profile-avatars' AND auth.uid()::text = (storage.foldername(name))[1])
-- WITH CHECK (bucket_id = 'profile-avatars' AND auth.uid()::text = (storage.foldername(name))[1]);

-- CREATE POLICY "profile_avatars_delete" ON storage.objects
-- FOR DELETE TO authenticated
-- USING (bucket_id = 'profile-avatars' AND auth.uid()::text = (storage.foldername(name))[1]);

-- CREATE POLICY "profile_avatars_select" ON storage.objects
-- FOR SELECT TO public
-- USING (bucket_id = 'profile-avatars');
-- Storage Setup for TheMeetApp
-- IMPORTANT: This file is for documentation only. Follow these steps in the Supabase Dashboard.

-- STEP 1: Create Storage Bucket
-- 1. Go to Storage in Supabase Dashboard
-- 2. Click "Create Bucket"
-- 3. Set name to: meet-images
-- 4. Enable public access
-- 5. Set file size limit (optional)

-- STEP 2: Create Storage Policies
-- Go to Storage → Policies and create these policies:

-- Policy 1: Upload Images
-- Operation: INSERT
-- Policy Name: Users can upload meet images
-- USING expression: bucket_id = 'meet-images' AND auth.role() = 'authenticated'

-- Policy 2: View Images
-- Operation: SELECT
-- Policy Name: Anyone can view meet images
-- USING expression: bucket_id = 'meet-images'

-- Policy 3: Update Images
-- Operation: UPDATE
-- Policy Name: Users can update their meet images
-- USING expression: bucket_id = 'meet-images' AND auth.uid()::uuid = owner::uuid

-- Policy 4: Delete Images
-- Operation: DELETE
-- Policy Name: Users can delete their meet images
-- USING expression: bucket_id = 'meet-images' AND auth.uid()::uuid = owner::uuid

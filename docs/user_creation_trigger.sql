-- User creation trigger for TheMeetApp - Clean Implementation
-- Run this in your Supabase SQL editor

-- Drop existing trigger and function
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP FUNCTION IF EXISTS handle_new_user() CASCADE;

-- Create the update trigger function for users
CREATE OR REPLACE FUNCTION handle_user_update()
RETURNS TRIGGER AS $$
BEGIN
    -- Update last_sign_in in user_details table
    UPDATE public.user_details 
    SET last_sign_in = NEW.last_sign_in_at,
        updated_at = NOW()
    WHERE id = NEW.id;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Populate last_sign_in in user_details for existing users
DO $$
BEGIN
    UPDATE public.user_details ud
    SET last_sign_in = au.last_sign_in_at
    FROM auth.users au
    WHERE ud.id = au.id
    AND au.last_sign_in_at IS NOT NULL;
EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Error updating last_sign_in: % %', SQLERRM, SQLSTATE;
END $$;

-- Ensure the user_details table has the required columns
DO $$ 
BEGIN
    -- Add preferences column if it doesn't exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                  WHERE table_name = 'user_details' 
                  AND column_name = 'preferences') THEN
        ALTER TABLE user_details ADD COLUMN preferences JSONB DEFAULT '{}'::jsonb;
    END IF;
    
    -- Add notification_settings if it doesn't exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                  WHERE table_name = 'user_details' 
                  AND column_name = 'notification_settings') THEN
        ALTER TABLE user_details ADD COLUMN notification_settings JSONB DEFAULT '{"email": true, "push": true}'::jsonb;
    END IF;
END $$;

-- Create simple user creation function with validation
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
    v_email text;
    v_display_name text;
    v_full_name text;
BEGIN
    -- Normalize and validate email
    v_email := LOWER(TRIM(COALESCE(NEW.email, '')));
    IF v_email = '' THEN
        RAISE EXCEPTION 'Email is required';
    END IF;

    -- Extract and validate names
    v_display_name := COALESCE(
        NEW.raw_user_meta_data->>'display_name',
        NEW.raw_user_meta_data->>'full_name',
        split_part(v_email, '@', 1)
    );

    v_full_name := COALESCE(
        NEW.raw_user_meta_data->>'full_name',
        NEW.raw_user_meta_data->>'display_name',
        v_display_name
    );

    -- Insert into user_details with validated data and proper confirmation handling
    INSERT INTO public.user_details (
        id,
        email,
        display_name,
        full_name,
        user_type,
        is_verified,
        preferences,
        notification_settings,
        created_at,
        updated_at
    )
    VALUES (
        NEW.id,
        v_email,
        v_display_name,
        v_full_name,
    CASE 
      WHEN v_email LIKE '%@spu.ac.za' THEN 'spu'
      WHEN v_email LIKE '%@gmail.com' THEN 'gmail'
      ELSE 'other'
    END,
    CASE 
      WHEN v_email LIKE '%@spu.ac.za' THEN true
      WHEN NEW.email_confirmed_at IS NOT NULL THEN true
      WHEN NEW.confirmed_at IS NOT NULL THEN true
      ELSE false
    END,
    '{}'::jsonb,
    '{"email": true, "push": true}'::jsonb,
    NOW(),
    NOW()
  )
  ON CONFLICT (id) DO UPDATE 
  SET 
    email = EXCLUDED.email,
    display_name = EXCLUDED.display_name,
    full_name = EXCLUDED.full_name,
    is_verified = 
      CASE 
        WHEN user_details.is_verified THEN true  -- Keep verified status if already verified
        WHEN NEW.email_confirmed_at IS NOT NULL THEN true
        WHEN NEW.confirmed_at IS NOT NULL THEN true
        ELSE false
      END,
    updated_at = NOW()
  WHERE user_details.id = EXCLUDED.id;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create triggers with SECURITY DEFINER to bypass RLS
-- Handle new user creation
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION handle_new_user();

-- Handle user updates (including sign-ins)
CREATE TRIGGER on_auth_user_updated
    AFTER UPDATE ON auth.users
    FOR EACH ROW
    WHEN (NEW.last_sign_in_at IS DISTINCT FROM OLD.last_sign_in_at)
    EXECUTE FUNCTION handle_user_update();

-- Reset and grant necessary permissions
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM anon, authenticated;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM anon, authenticated;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM anon, authenticated;

-- Grant basic permissions
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT ALL ON ALL TABLES IN SCHEMA public TO postgres;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO anon;
GRANT SELECT, UPDATE ON ALL TABLES IN SCHEMA public TO authenticated;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO authenticated;

-- No need for users table policies since we're using user_details

-- Ensure RLS is properly configured
ALTER TABLE user_details ENABLE ROW LEVEL SECURITY;

-- Drop ALL existing policies first using dynamic SQL to ensure all policies are removed
DO $$ 
DECLARE
    pol record;
BEGIN
    FOR pol IN 
        SELECT policyname 
        FROM pg_policies 
        WHERE tablename = 'user_details'
    LOOP
        EXECUTE format('DROP POLICY IF EXISTS %I ON user_details', pol.policyname);
    END LOOP;
END $$;

-- Create new unified policies with distinct names
-- Allow public read access to basic user details
CREATE POLICY "user_details_read_policy" ON user_details 
FOR SELECT USING (true);

-- Allow authenticated users to update their own records
CREATE POLICY "user_details_update_policy" ON user_details 
FOR UPDATE USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- Allow service role and self to insert user details
CREATE POLICY "user_details_insert_policy" ON user_details 
FOR INSERT WITH CHECK (
    auth.role() = 'service_role' 
    OR auth.uid() = id
);

-- Success message
SELECT '✅ User creation trigger updated successfully!' as status;
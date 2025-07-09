-- Complete user trigger fix for TheMeetApp
-- This script will completely replace the user creation trigger

-- Step 1: Remove ALL existing triggers and functions related to user creation
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP FUNCTION IF EXISTS handle_new_user_details() CASCADE;

-- Step 2: Create the new improved function
CREATE OR REPLACE FUNCTION handle_new_user_details()
RETURNS TRIGGER AS $$
DECLARE
    user_type TEXT := 'other';
    is_verified BOOLEAN := true;
    email TEXT;
    display_name TEXT;
    full_name TEXT;
    user_exists BOOLEAN := false;
BEGIN
    -- Only proceed if this is a new user insertion
    IF TG_OP = 'INSERT' THEN
        -- Check if user already exists in user_details (to avoid duplicates)
        SELECT EXISTS(SELECT 1 FROM public.user_details WHERE id = NEW.id) INTO user_exists;
        
        IF NOT user_exists THEN
            -- Get email and determine user type
            email := LOWER(COALESCE(NEW.email, ''));
            
            -- Set user type and verification based on email domain
            IF email LIKE '%@spu.ac.za' THEN
                user_type := 'spu';
                is_verified := true;
            ELSIF email LIKE '%@gmail.com' THEN
                user_type := 'gmail';
                is_verified := true;
            ELSE
                user_type := 'other';
                is_verified := true;
            END IF;
            
            -- Extract names from metadata or email
            display_name := COALESCE(
                NEW.raw_user_meta_data->>'name',
                NEW.raw_user_meta_data->>'full_name',
                split_part(COALESCE(NEW.email, 'user'), '@', 1)
            );
            
            full_name := COALESCE(
                NEW.raw_user_meta_data->>'full_name',
                NEW.raw_user_meta_data->>'name',
                display_name
            );
            
            -- Insert user details with minimal required fields
            INSERT INTO public.user_details (
                id,
                display_name,
                full_name,
                preferences,
                created_at,
                updated_at,
                last_seen
            )
            VALUES (
                NEW.id,
                display_name,
                full_name,
                jsonb_build_object(
                    'user_type', user_type,
                    'is_verified', is_verified,
                    'interests', '[]'::jsonb,
                    'meets_created', 0,
                    'meets_joined', 0
                ),
                NOW(),
                NOW(),
                NOW()
            );
            
            RAISE NOTICE 'Successfully created user_details for user % with email %', NEW.id, NEW.email;
        ELSE
            RAISE NOTICE 'User % already exists in user_details, skipping creation', NEW.id;
        END IF;
    END IF;
    
    RETURN NEW;
EXCEPTION
    WHEN OTHERS THEN
        -- Log detailed error information
        RAISE WARNING 'Failed to create user_details for user % (email: %): % - %', NEW.id, NEW.email, SQLSTATE, SQLERRM;
        -- Return NEW to not block user creation
        RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Step 3: Create the trigger
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION handle_new_user_details();

-- Step 4: Grant necessary permissions
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT ALL ON public.user_details TO authenticated;
GRANT SELECT ON public.user_details TO anon;

-- Step 5: Test the trigger by showing current users (for verification)
-- SELECT 'Trigger setup complete. Current user count in user_details: ' || COUNT(*) FROM public.user_details;

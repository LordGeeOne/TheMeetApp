-- Improved user creation trigger for TheMeetApp
-- This replaces the existing trigger to handle user creation more robustly

-- Drop existing trigger and function for new user handling
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP FUNCTION IF EXISTS handle_new_user_details();

-- Create improved function to handle new user signup
CREATE OR REPLACE FUNCTION handle_new_user_details()
RETURNS TRIGGER AS $$
DECLARE
    user_type TEXT := 'other';
    is_verified BOOLEAN := true;
    email TEXT;
    display_name TEXT;
    full_name TEXT;
BEGIN
    -- Only proceed if this is a new user (not an update)
    IF TG_OP = 'INSERT' THEN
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
        
        -- Insert user details with basic required fields only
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
        )
        ON CONFLICT (id) DO UPDATE
        SET 
            display_name = COALESCE(EXCLUDED.display_name, user_details.display_name),
            full_name = COALESCE(EXCLUDED.full_name, user_details.full_name),
            preferences = jsonb_build_object(
                'user_type', user_type,
                'is_verified', is_verified,
                'interests', COALESCE(user_details.preferences->'interests', '[]'::jsonb),
                'meets_created', COALESCE(user_details.preferences->'meets_created', 0),
                'meets_joined', COALESCE(user_details.preferences->'meets_joined', 0)
            ),
            updated_at = NOW(),
            last_seen = NOW();
            
    END IF;
    
    RETURN NEW;
EXCEPTION
    WHEN OTHERS THEN
        -- Log the error with more details
        RAISE WARNING 'Failed to create user_details for user % (email: %): % %', NEW.id, NEW.email, SQLSTATE, SQLERRM;
        -- Don't fail the user creation - return NEW to continue
        RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create trigger to automatically create user details on signup
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION handle_new_user_details();

-- Grant necessary permissions
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT ALL ON public.user_details TO authenticated;
GRANT SELECT ON public.user_details TO anon;

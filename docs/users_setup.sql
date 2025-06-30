-- User Details Setup for TheMeetApp

-- Create user_details table
CREATE TABLE IF NOT EXISTS user_details (
    id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    display_name text,
    full_name text,
    avatar_url text,
    bio text,
    phone_number text,
    emergency_contacts jsonb DEFAULT '[]'::jsonb,
    preferences jsonb DEFAULT '{}'::jsonb,
    last_seen TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes
DROP INDEX IF EXISTS idx_user_details_display_name;
DROP INDEX IF EXISTS idx_user_details_last_seen;
CREATE INDEX idx_user_details_display_name ON user_details(display_name);
CREATE INDEX idx_user_details_last_seen ON user_details(last_seen);

-- Enable RLS
ALTER TABLE user_details ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if they exist
DROP POLICY IF EXISTS "Users can view other users' basic details" ON user_details;
DROP POLICY IF EXISTS "Users can update their own details" ON user_details;
DROP POLICY IF EXISTS "Users can insert their own details" ON user_details;

-- Create policies
CREATE POLICY "Users can view other users' basic details" ON user_details
    FOR SELECT USING (true);

CREATE POLICY "Users can update their own details" ON user_details
    FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Users can insert their own details" ON user_details
    FOR INSERT WITH CHECK (auth.uid() = id);

-- Drop existing trigger and function
DROP TRIGGER IF EXISTS update_user_details_updated_at ON user_details;
DROP FUNCTION IF EXISTS update_user_details_updated_at();

-- Create updated_at trigger
CREATE FUNCTION update_user_details_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_user_details_updated_at
    BEFORE UPDATE ON user_details
    FOR EACH ROW
    EXECUTE FUNCTION update_user_details_updated_at();

-- Drop existing trigger and function for new user handling
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP FUNCTION IF EXISTS handle_new_user_details();

-- Create function to handle new user signup
CREATE FUNCTION handle_new_user_details()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.user_details (
        id,
        display_name,
        full_name,
        created_at,
        updated_at
    )
    VALUES (
        NEW.id,
        COALESCE(NEW.raw_user_meta_data->>'full_name', split_part(NEW.email, '@', 1)),
        NEW.raw_user_meta_data->>'full_name',
        NOW(),
        NOW()
    )
    ON CONFLICT (id) DO UPDATE
    SET 
        display_name = EXCLUDED.display_name,
        full_name = EXCLUDED.full_name,
        updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create trigger to automatically create user details on signup
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION handle_new_user_details();

-- Drop existing profile function
DROP FUNCTION IF EXISTS get_user_profile(uuid);

-- Create function to get user profile
CREATE FUNCTION get_user_profile(user_id uuid)
RETURNS json AS $$
SELECT json_build_object(
    'id', ud.id,
    'display_name', ud.display_name,
    'avatar_url', ud.avatar_url,
    'bio', ud.bio,
    'last_seen', ud.last_seen
)
FROM user_details ud
WHERE ud.id = user_id;
$$ LANGUAGE sql SECURITY DEFINER;

-- Grant necessary permissions
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT ALL ON public.user_details TO authenticated;
GRANT SELECT ON public.user_details TO anon;

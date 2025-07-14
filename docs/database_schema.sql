-- Complete Database Schema for TheMeetApp
-- IMPORTANT: This script includes table cleanup. Set CLEAN_DATABASE to true only when you want to reset everything!

-- Safety function to control database cleanup
CREATE OR REPLACE FUNCTION should_clean_database()
RETURNS boolean AS $$
BEGIN
    -- Check if CLEAN_DATABASE setting is true
    RETURN current_setting('app.clean_database', true)::boolean;
EXCEPTION
    WHEN undefined_object THEN
        RETURN false; -- Default to false if setting isn't defined
END;
$$ LANGUAGE plpgsql;

-- Cleanup block - Only runs if explicitly enabled
DO $$ 
DECLARE
    _sql text;
    cleaning_enabled boolean;
BEGIN
    -- Check if cleaning is enabled
    cleaning_enabled := should_clean_database();
    
    IF NOT cleaning_enabled THEN
        RAISE NOTICE 'Database cleanup is disabled. Skipping table drops. To enable cleanup, run: SET app.clean_database = true;';
        RETURN;
    END IF;
    
    RAISE NOTICE 'Starting database cleanup...';
    
    -- Begin transaction
    BEGIN
        -- First, disable all triggers to prevent conflicts
        SET session_replication_role = 'replica';
        
        -- Drop all existing triggers first
        FOR _sql IN (
            SELECT 'DROP TRIGGER IF EXISTS ' || tgname || ' ON ' || tgrelid::regclass || ' CASCADE;'
            FROM pg_trigger
            WHERE tgrelid IN (
                SELECT oid 
                FROM pg_class 
                WHERE relnamespace = 'public'::regnamespace 
                AND relkind = 'r'
            )
        ) LOOP
            EXECUTE _sql;
        END LOOP;

        -- Drop all tables with CASCADE to handle dependencies
        DROP TABLE IF EXISTS chat_participants CASCADE;
        DROP TABLE IF EXISTS chat_read_status CASCADE;
        DROP TABLE IF EXISTS messages CASCADE;
        DROP TABLE IF EXISTS chats CASCADE;
        DROP TABLE IF EXISTS emergency_alerts CASCADE;
        DROP TABLE IF EXISTS safewalk_logs CASCADE;
        DROP TABLE IF EXISTS meet_participants CASCADE;
        DROP TABLE IF EXISTS meets CASCADE;
        DROP TABLE IF EXISTS user_details CASCADE;
        DROP TABLE IF EXISTS users CASCADE;
        
        -- Drop all auth triggers explicitly
        DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
        DROP TRIGGER IF EXISTS on_auth_user_updated ON auth.users;
        DROP TRIGGER IF EXISTS on_auth_user_signin ON auth.users;
        
        -- Drop all functions
        FOR _sql IN (
            SELECT 'DROP FUNCTION IF EXISTS ' || ns.nspname || '.' || p.proname || '(' || 
                   pg_get_function_identity_arguments(p.oid) || ') CASCADE;'
            FROM pg_proc p
            JOIN pg_namespace ns ON p.pronamespace = ns.oid
            WHERE ns.nspname = 'public'
        ) LOOP
            EXECUTE _sql;
        END LOOP;
        
        -- Re-enable triggers
        SET session_replication_role = 'origin';
        
        RAISE NOTICE 'Database cleanup completed successfully';
    EXCEPTION
        WHEN OTHERS THEN
            -- Re-enable triggers even if there's an error
            SET session_replication_role = 'origin';
            RAISE EXCEPTION 'Error during cleanup: % %', SQLSTATE, SQLERRM;
    END;
END $$;

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Step 2: Create users table to track auth user data
CREATE TABLE users (
    id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email text,
    last_sign_in timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);

-- Create trigger function for users table
CREATE OR REPLACE FUNCTION handle_user_signin()
RETURNS TRIGGER AS $$
BEGIN
    -- First ensure the user record exists in users table
    INSERT INTO public.users (id, email, last_sign_in)
    VALUES (NEW.id, NEW.email, NEW.last_sign_in_at)
    ON CONFLICT (id) DO UPDATE
    SET 
        email = EXCLUDED.email,
        last_sign_in = NEW.last_sign_in_at,
        updated_at = NOW();

    -- Then ensure user details exist
    INSERT INTO public.user_details (
        id,
        email,
        display_name,
        full_name,
        created_at,
        updated_at
    )
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'name', split_part(NEW.email, '@', 1)),
        COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.raw_user_meta_data->>'name', split_part(NEW.email, '@', 1)),
        NOW(),
        NOW()
    )
    ON CONFLICT (id) DO NOTHING;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create trigger for user sign-ins
CREATE TRIGGER on_auth_user_signin
    AFTER UPDATE ON auth.users
    FOR EACH ROW
    WHEN (NEW.last_sign_in_at IS DISTINCT FROM OLD.last_sign_in_at)
    EXECUTE FUNCTION handle_user_signin();

-- Create index on users table
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_last_signin ON users(last_sign_in);

-- Step 3: Create user_details table (clean and simple)
CREATE TABLE user_details (
    id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email text NOT NULL,
    display_name text NOT NULL,
    full_name text,
    avatar_url text,
    bio text DEFAULT '',
    phone_number text,
    is_verified boolean DEFAULT false,
    user_type text DEFAULT 'other', -- 'spu', 'gmail', 'other'
    school text DEFAULT '',
    major text DEFAULT '',
    graduation_year text DEFAULT '',
    interests text[] DEFAULT ARRAY[]::text[], -- Use PostgreSQL array instead of JSON
    emergency_contacts jsonb DEFAULT '[]'::jsonb,
    notification_preferences jsonb DEFAULT '{"push": true, "email": true, "meet_reminders": true, "safewalk_alerts": true}'::jsonb,
    settings jsonb DEFAULT '{}'::jsonb,
    meets_created integer DEFAULT 0,
    meets_joined integer DEFAULT 0,
    last_seen timestamp with time zone DEFAULT now(),
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);

-- Step 3: Create meets table (simplified and robust)
CREATE TABLE meets (
    id uuid DEFAULT uuid_generate_v4() PRIMARY KEY,
    title text NOT NULL,
    description text DEFAULT '',
    type text NOT NULL, -- 'SafeWalk', 'Study', 'Social', 'Sports', etc.
    location text NOT NULL,
    latitude decimal(10, 8),
    longitude decimal(11, 8),
    meet_time timestamp with time zone NOT NULL,
    max_participants integer DEFAULT 10,
    creator_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    image_url text,
    chat_id text,
    status text DEFAULT 'active', -- 'active', 'completed', 'cancelled', 'emergency'
    emergency_triggered_by uuid REFERENCES auth.users(id),
    emergency_time timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);

-- Step 4: Create meet_participants table (separate table for participants - much cleaner)
CREATE TABLE meet_participants (
    id uuid DEFAULT uuid_generate_v4() PRIMARY KEY,
    meet_id uuid NOT NULL REFERENCES meets(id) ON DELETE CASCADE,
    user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    joined_at timestamp with time zone DEFAULT now(),
    status text DEFAULT 'active', -- 'active', 'left', 'removed'
    UNIQUE(meet_id, user_id)
);

-- Step 5: Create chats table
CREATE TABLE chats (
    id text PRIMARY KEY,
    meet_id uuid REFERENCES meets(id) ON DELETE CASCADE,
    type text NOT NULL DEFAULT 'meet', -- 'meet', 'group', 'direct'
    name text NOT NULL,
    created_by uuid NOT NULL REFERENCES auth.users(id),
    last_message text,
    last_message_time timestamp with time zone,
    created_at timestamp with time zone DEFAULT now()
);

-- Step 6: Create chat_participants table (cleaner than JSON array)
CREATE TABLE chat_participants (
    id uuid DEFAULT uuid_generate_v4() PRIMARY KEY,
    chat_id text NOT NULL REFERENCES chats(id) ON DELETE CASCADE,
    user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    joined_at timestamp with time zone DEFAULT now(),
    UNIQUE(chat_id, user_id)
);

-- Step 7: Create messages table
CREATE TABLE messages (
    id uuid DEFAULT uuid_generate_v4() PRIMARY KEY,
    chat_id text REFERENCES chats(id) ON DELETE CASCADE,
    sender_id uuid NOT NULL REFERENCES auth.users(id),
    message text NOT NULL,
    message_type text DEFAULT 'text', -- 'text', 'image', 'location', 'system'
    created_at timestamp with time zone DEFAULT now()
);

-- Step 8: Create chat_read_status table
CREATE TABLE chat_read_status (
    id uuid DEFAULT uuid_generate_v4() PRIMARY KEY,
    chat_id text REFERENCES chats(id) ON DELETE CASCADE,
    user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    last_read_at timestamp with time zone DEFAULT now(),
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    UNIQUE(chat_id, user_id)
);

-- Step 9: Create safewalk_logs table for security monitoring
CREATE TABLE safewalk_logs (
    id uuid DEFAULT uuid_generate_v4() PRIMARY KEY,
    meet_id uuid REFERENCES meets(id) ON DELETE CASCADE,
    route text NOT NULL,
    start_location text,
    end_location text,
    scheduled_time timestamp with time zone NOT NULL,
    creator_id uuid NOT NULL REFERENCES auth.users(id),
    security_notified boolean DEFAULT false,
    emergency_enabled boolean DEFAULT true,
    max_participants integer DEFAULT 5,
    status text DEFAULT 'scheduled', -- 'scheduled', 'active', 'completed', 'emergency', 'cancelled'
    emergency_triggered boolean DEFAULT false,
    emergency_time timestamp with time zone,
    emergency_user uuid REFERENCES auth.users(id),
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);

-- Step 10: Create emergency_alerts table
CREATE TABLE emergency_alerts (
    id uuid DEFAULT uuid_generate_v4() PRIMARY KEY,
    meet_id uuid REFERENCES meets(id) ON DELETE CASCADE,
    user_id uuid NOT NULL REFERENCES user_details(id),
    alert_type text NOT NULL, -- 'panic_button', 'route_deviation', 'overdue'
    location_data jsonb DEFAULT '{}'::jsonb,
    timestamp timestamp with time zone DEFAULT now(),
    status text DEFAULT 'active', -- 'active', 'responded', 'resolved'
    response_time timestamp with time zone,
    resolved_time timestamp with time zone
);

-- Step 11: Create indexes for performance
CREATE INDEX idx_user_details_email ON user_details(email);
CREATE INDEX idx_user_details_display_name ON user_details(display_name);
CREATE INDEX idx_user_details_user_type ON user_details(user_type);
CREATE INDEX idx_user_details_last_seen ON user_details(last_seen);

CREATE INDEX idx_meets_type ON meets(type);
CREATE INDEX idx_meets_meet_time ON meets(meet_time);
CREATE INDEX idx_meets_creator ON meets(creator_id);
CREATE INDEX idx_meets_status ON meets(status);
CREATE INDEX idx_meets_location ON meets(location);

CREATE INDEX idx_meet_participants_meet ON meet_participants(meet_id);
CREATE INDEX idx_meet_participants_user ON meet_participants(user_id);
CREATE INDEX idx_meet_participants_status ON meet_participants(status);

CREATE INDEX idx_chats_meet ON chats(meet_id);
CREATE INDEX idx_chat_participants_chat ON chat_participants(chat_id);
CREATE INDEX idx_chat_participants_user ON chat_participants(user_id);

CREATE INDEX idx_messages_chat ON messages(chat_id);
CREATE INDEX idx_messages_sender ON messages(sender_id);
CREATE INDEX idx_messages_time ON messages(created_at);

CREATE INDEX idx_safewalk_status ON safewalk_logs(status);
CREATE INDEX idx_safewalk_time ON safewalk_logs(scheduled_time);
CREATE INDEX idx_emergency_status ON emergency_alerts(status);
CREATE INDEX idx_emergency_time ON emergency_alerts(timestamp);

-- Step 12: Create updated_at trigger function
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Step 13: Create updated_at triggers
CREATE TRIGGER update_user_details_updated_at 
    BEFORE UPDATE ON user_details 
    FOR EACH ROW 
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_meets_updated_at 
    BEFORE UPDATE ON meets 
    FOR EACH ROW 
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_safewalk_logs_updated_at 
    BEFORE UPDATE ON safewalk_logs 
    FOR EACH ROW 
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_chat_read_status_updated_at 
    BEFORE UPDATE ON chat_read_status 
    FOR EACH ROW 
    EXECUTE FUNCTION update_updated_at_column();

-- Step 14: Create user creation trigger
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
    user_type TEXT := 'other';
    is_verified BOOLEAN := false;
    email TEXT;
    display_name TEXT;
    full_name TEXT;
BEGIN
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
        is_verified := false;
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
    
    -- Insert user details
    INSERT INTO public.user_details (
        id,
        email,
        display_name,
        full_name,
        avatar_url,
        is_verified,
        user_type,
        created_at,
        updated_at,
        last_seen
    )
    VALUES (
        NEW.id,
        email,
        display_name,
        full_name,
        NEW.raw_user_meta_data->>'avatar_url',
        is_verified,
        user_type,
        NOW(),
        NOW(),
        NOW()
    );
    
    RETURN NEW;
EXCEPTION
    WHEN OTHERS THEN
        -- Log error but don't block user creation
        RAISE WARNING 'Failed to create user_details for user %: % - %', NEW.id, SQLSTATE, SQLERRM;
        RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create the trigger
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION handle_new_user();

-- Step 15: Enable RLS (Row Level Security)
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_details ENABLE ROW LEVEL SECURITY;
ALTER TABLE meets ENABLE ROW LEVEL SECURITY;
ALTER TABLE meet_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE chats ENABLE ROW LEVEL SECURITY;
ALTER TABLE chat_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE chat_read_status ENABLE ROW LEVEL SECURITY;
ALTER TABLE safewalk_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE emergency_alerts ENABLE ROW LEVEL SECURITY;

-- Step 16: Create RLS policies
-- Users table policies
CREATE POLICY "Users can view own record" ON users
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Service can manage user records" ON users
    FOR ALL USING (auth.role() = 'service_role');

-- User details policies
CREATE POLICY "Anyone can view user details" ON user_details 
    FOR SELECT USING (true);

CREATE POLICY "Users can update their own details" ON user_details 
    FOR UPDATE USING (auth.uid() = id OR auth.role() = 'service_role');

CREATE POLICY "System can create user details" ON user_details 
    FOR INSERT WITH CHECK (
        auth.uid() = id 
        OR auth.role() = 'service_role'
        OR EXISTS (
            SELECT 1 FROM auth.users 
            WHERE auth.users.id = user_details.id
        )
    );

-- Meets policies
CREATE POLICY "Anyone can view active meets" ON meets FOR SELECT USING (status = 'active');
CREATE POLICY "Users can create meets" ON meets FOR INSERT WITH CHECK (auth.uid() = creator_id);
CREATE POLICY "Creators can update their meets" ON meets FOR UPDATE USING (auth.uid() = creator_id);
CREATE POLICY "Creators can delete their meets" ON meets FOR DELETE USING (auth.uid() = creator_id);

-- Meet participants policies
CREATE POLICY "Users can view meet participants" ON meet_participants FOR SELECT USING (true);
CREATE POLICY "Users can join meets" ON meet_participants FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can leave meets" ON meet_participants FOR UPDATE USING (auth.uid() = user_id);
CREATE POLICY "Users can delete their participation" ON meet_participants FOR DELETE USING (auth.uid() = user_id);

-- Chat policies
CREATE POLICY "Service role can manage chats" ON chats
    FOR ALL USING (auth.role() = 'service_role');

CREATE POLICY "Meet creators can manage chats" ON chats
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM meets
            WHERE meets.id = chats.meet_id
            AND meets.creator_id = auth.uid()
        )
    );

CREATE POLICY "Participants can view chats" ON chats 
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM chat_participants 
            WHERE chat_participants.chat_id = chats.id 
            AND chat_participants.user_id = auth.uid()
        )
        OR 
        EXISTS (
            SELECT 1 FROM meets
            WHERE meets.id = chats.meet_id
            AND meets.creator_id = auth.uid()
        )
    );

CREATE POLICY "Meet creators can create chats" ON chats 
    FOR INSERT WITH CHECK (
        auth.uid() = created_by
        AND EXISTS (
            SELECT 1 FROM meets
            WHERE meets.id = chats.meet_id
            AND meets.creator_id = auth.uid()
        )
    );

-- Chat participants policies
CREATE POLICY "Anyone can view chat participants" ON chat_participants 
    FOR SELECT USING (true);

CREATE POLICY "Service role can manage chat participants" ON chat_participants
    FOR ALL USING (auth.role() = 'service_role');

CREATE POLICY "Meet creators can manage participants" ON chat_participants
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM chats
            JOIN meets ON chats.meet_id = meets.id
            WHERE chats.id = chat_participants.chat_id
            AND meets.creator_id = auth.uid()
        )
    );

CREATE POLICY "Users can join their own chats" ON chat_participants 
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- SafeWalk logs policies
CREATE POLICY "SafeWalk service policy" ON safewalk_logs
    FOR ALL USING (auth.role() = 'service_role');

CREATE POLICY "SafeWalk creator access" ON safewalk_logs
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM meets
            WHERE meets.id = safewalk_logs.meet_id
            AND meets.creator_id = auth.uid()
        )
        OR auth.uid() = creator_id
    );

CREATE POLICY "SafeWalk participant view" ON safewalk_logs
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM meet_participants
            WHERE meet_participants.meet_id = safewalk_logs.meet_id
            AND meet_participants.user_id = auth.uid()
            AND meet_participants.status = 'active'
        )
    );

-- Chat read status policies
CREATE POLICY "Service role can manage read status" ON chat_read_status
    FOR ALL USING (auth.role() = 'service_role');

CREATE POLICY "Users can manage their own read status" ON chat_read_status
    FOR ALL USING (auth.uid() = user_id);

-- Messages policies
CREATE POLICY "Participants can view messages" ON messages FOR SELECT USING (
    EXISTS (
        SELECT 1 FROM chat_participants 
        WHERE chat_participants.chat_id = messages.chat_id 
        AND chat_participants.user_id = auth.uid()
    )
);
CREATE POLICY "Users can send messages" ON messages FOR INSERT WITH CHECK (auth.uid() = sender_id);

-- Emergency alerts policies
CREATE POLICY "Users can view emergency alerts" ON emergency_alerts 
    FOR SELECT USING (
        auth.uid() = user_id 
        OR EXISTS (
            SELECT 1 FROM meets 
            WHERE meets.id = emergency_alerts.meet_id 
            AND meets.creator_id = auth.uid()
        )
    );

CREATE POLICY "Users can create emergency alerts" ON emergency_alerts 
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their emergency alerts" ON emergency_alerts 
    FOR UPDATE USING (
        auth.uid() = user_id 
        OR EXISTS (
            SELECT 1 FROM meets 
            WHERE meets.id = emergency_alerts.meet_id 
            AND meets.creator_id = auth.uid()
        )
    );

-- System can mark meets as inactive based on time
CREATE POLICY "System can mark meets as inactive" ON meets
FOR UPDATE USING (
    status = 'active' AND 
    meet_time < (NOW() - INTERVAL '31 minutes')
)
WITH CHECK (
    status = 'inactive'
);

-- Function to ensure user details exist
CREATE OR REPLACE FUNCTION ensure_user_details_exist()
RETURNS trigger AS $$
BEGIN
    INSERT INTO public.user_details (
        id,
        email,
        display_name,
        created_at,
        updated_at
    )
    SELECT
        auth.uid(),
        LOWER(current_setting('request.jwt.claims')::json->>'email'),
        COALESCE(
            current_setting('request.jwt.claims')::json->>'name',
            split_part(LOWER(current_setting('request.jwt_claims')::json->>'email'), '@', 1)
        ),
        NOW(),
        NOW()
    WHERE NOT EXISTS (
        SELECT 1 FROM public.user_details WHERE id = auth.uid()
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to ensure user details exist before any operation
CREATE TRIGGER ensure_user_details_exist_trigger
    BEFORE INSERT OR UPDATE OR DELETE
    ON meets
    FOR EACH ROW
    EXECUTE FUNCTION ensure_user_details_exist();

CREATE TRIGGER ensure_user_details_exist_trigger_safewalk
    BEFORE INSERT OR UPDATE OR DELETE
    ON safewalk_logs
    FOR EACH ROW
    EXECUTE FUNCTION ensure_user_details_exist();

-- Add helper functions for session management
CREATE OR REPLACE FUNCTION set_session_replica()
RETURNS void AS $$
BEGIN
    SET session_replication_role = 'replica';
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION set_session_origin()
RETURNS void AS $$
BEGIN
    SET session_replication_role = 'origin';
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Grant execute permissions
GRANT EXECUTE ON FUNCTION set_session_replica() TO authenticated;
GRANT EXECUTE ON FUNCTION set_session_origin() TO authenticated;

-- Grant permissions
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT ALL ON ALL TABLES IN SCHEMA public TO authenticated;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO anon;

-- Function to automatically create chat for meets
CREATE OR REPLACE FUNCTION create_meet_chat()
RETURNS TRIGGER AS $$
DECLARE
    new_chat_id text;
BEGIN
    -- Generate a chat ID using meet ID
    new_chat_id := 'meet_' || NEW.id;
    
    -- Create the chat
    INSERT INTO chats (
        id,
        meet_id,
        type,
        name,
        created_by
    ) VALUES (
        new_chat_id,
        NEW.id,
        'meet',
        NEW.title,
        NEW.creator_id
    );
    
    -- Update the meet with the chat ID
    UPDATE meets 
    SET chat_id = new_chat_id
    WHERE id = NEW.id;
    
    -- Add the creator as first participant
    INSERT INTO chat_participants (
        chat_id,
        user_id,
        joined_at
    ) VALUES (
        new_chat_id,
        NEW.creator_id,
        NOW()
    );
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create trigger for automatic chat creation
CREATE TRIGGER create_meet_chat_trigger
    AFTER INSERT ON meets
    FOR EACH ROW
    EXECUTE FUNCTION create_meet_chat();

-- Success message
SELECT 'Database reset and redesign completed successfully!' as status;

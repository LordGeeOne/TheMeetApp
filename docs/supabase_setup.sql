-- This is now a wrapper file that documents the correct order to run the scripts

-- Run these files in the following order:
-- 1. tables.sql - Create all database tables and indexes
-- 2. policies.sql - Set up Row Level Security policies
-- 3. functions.sql - Create functions and triggers
-- 4. storage.sql - Set up storage buckets and policies

-- Example usage in Supabase SQL Editor:
-- 1. Open each file
-- 2. Execute the SQL in the order above
-- 3. Check for any errors after each execution
    location text NOT NULL,
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),
    time TIMESTAMP WITH TIME ZONE NOT NULL,
    max_participants INTEGER DEFAULT 10,
    creator_id uuid NOT NULL,
    participant_ids jsonb DEFAULT '[]'::jsonb,
    image_url text,
    chat_id text,
    status text DEFAULT 'active',
    emergency_triggered_by uuid,
    emergency_time TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create chats table
CREATE TABLE IF NOT EXISTS chats (
    id text PRIMARY KEY,
    meet_id uuid REFERENCES meets(id) ON DELETE CASCADE,
    type text NOT NULL, -- 'meet', 'group', 'direct'
    name text NOT NULL,
    participant_ids jsonb DEFAULT '[]'::jsonb,
    created_by uuid NOT NULL,
    last_message text,
    last_message_time TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create messages table
CREATE TABLE IF NOT EXISTS messages (
    id uuid DEFAULT uuid_generate_v4() PRIMARY KEY,
    chat_id text REFERENCES chats(id) ON DELETE CASCADE,
    sender_id uuid NOT NULL,
    message text NOT NULL,
    message_type text DEFAULT 'text',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create safewalk_logs table for security monitoring
CREATE TABLE IF NOT EXISTS safewalk_logs (
    id uuid DEFAULT uuid_generate_v4() PRIMARY KEY,
    meet_id uuid REFERENCES meets(id) ON DELETE CASCADE,
    route text NOT NULL,
    start_location text,
    end_location text,
    scheduled_time TIMESTAMP WITH TIME ZONE NOT NULL,
    creator_id uuid NOT NULL,
    security_notified BOOLEAN DEFAULT false,
    emergency_enabled BOOLEAN DEFAULT true,
    max_participants INTEGER DEFAULT 5,
    status text DEFAULT 'scheduled', -- 'scheduled', 'active', 'completed', 'emergency', 'cancelled'
    emergency_triggered BOOLEAN DEFAULT false,
    emergency_time TIMESTAMP WITH TIME ZONE,
    emergency_user uuid,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create emergency_alerts table
CREATE TABLE IF NOT EXISTS emergency_alerts (
    id uuid DEFAULT uuid_generate_v4() PRIMARY KEY,
    meet_id uuid REFERENCES meets(id) ON DELETE CASCADE,
    user_id uuid NOT NULL,
    alert_type text NOT NULL, -- 'panic_button', 'route_deviation', 'overdue'
    location_data jsonb,
    timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    status text DEFAULT 'active', -- 'active', 'responded', 'resolved'
    response_time TIMESTAMP WITH TIME ZONE,
    resolved_time TIMESTAMP WITH TIME ZONE
);

-- Create chat_read_status table for tracking read messages
CREATE TABLE IF NOT EXISTS chat_read_status (
    id uuid DEFAULT uuid_generate_v4() PRIMARY KEY,
    chat_id text REFERENCES chats(id) ON DELETE CASCADE,
    user_id uuid NOT NULL,
    last_read_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(chat_id, user_id)
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_meets_type ON meets(type);
CREATE INDEX IF NOT EXISTS idx_meets_time ON meets(time);
CREATE INDEX IF NOT EXISTS idx_meets_creator ON meets(creator_id);
CREATE INDEX IF NOT EXISTS idx_meets_participants ON meets USING GIN(participant_ids);
CREATE INDEX IF NOT EXISTS idx_chats_meet ON chats(meet_id);
CREATE INDEX IF NOT EXISTS idx_chats_participants ON chats USING GIN(participant_ids);
CREATE INDEX IF NOT EXISTS idx_messages_chat ON messages(chat_id);
CREATE INDEX IF NOT EXISTS idx_messages_time ON messages(created_at);
CREATE INDEX IF NOT EXISTS idx_safewalk_status ON safewalk_logs(status);
CREATE INDEX IF NOT EXISTS idx_safewalk_time ON safewalk_logs(scheduled_time);
CREATE INDEX IF NOT EXISTS idx_emergency_status ON emergency_alerts(status);
CREATE INDEX IF NOT EXISTS idx_emergency_time ON emergency_alerts(timestamp);

-- Create Row Level Security (RLS) policies

-- Enable RLS on all tables
ALTER TABLE meets ENABLE ROW LEVEL SECURITY;
ALTER TABLE chats ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE safewalk_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE emergency_alerts ENABLE ROW LEVEL SECURITY;
ALTER TABLE chat_read_status ENABLE ROW LEVEL SECURITY;

-- Meets policies
CREATE POLICY "Users can view all meets" ON meets
    FOR SELECT USING (true);

CREATE POLICY "Users can create meets" ON meets
    FOR INSERT WITH CHECK (auth.uid()::uuid = creator_id);

CREATE POLICY "Creators can update their meets" ON meets
    FOR UPDATE USING (auth.uid()::uuid = creator_id);

CREATE POLICY "Creators can delete their meets" ON meets
    FOR DELETE USING (auth.uid()::uuid = creator_id);

-- Chats policies
CREATE POLICY "Users can view chats they participate in" ON chats
    FOR SELECT USING (
        auth.uid()::text = ANY(SELECT jsonb_array_elements_text(participant_ids))
    );

CREATE POLICY "Users can create chats" ON chats
    FOR INSERT WITH CHECK (auth.uid()::uuid = created_by);

CREATE POLICY "Participants can update chat info" ON chats
    FOR UPDATE USING (
        auth.uid()::text = ANY(SELECT jsonb_array_elements_text(participant_ids))
    );

-- Messages policies
CREATE POLICY "Users can view messages in their chats" ON messages
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM chats 
            WHERE chats.id = messages.chat_id 
            AND auth.uid()::text = ANY(SELECT jsonb_array_elements_text(participant_ids))
        )
    );

CREATE POLICY "Users can send messages to their chats" ON messages
    FOR INSERT WITH CHECK (
        auth.uid()::uuid = sender_id AND
        EXISTS (
            SELECT 1 FROM chats 
            WHERE chats.id = messages.chat_id 
            AND auth.uid()::text = ANY(SELECT jsonb_array_elements_text(participant_ids))
        )
    );

-- SafeWalk logs policies (security personnel can view all)
CREATE POLICY "Users can view their safewalk logs" ON safewalk_logs
    FOR SELECT USING (auth.uid()::uuid = creator_id);

CREATE POLICY "Users can create safewalk logs" ON safewalk_logs
    FOR INSERT WITH CHECK (auth.uid()::uuid = creator_id);

CREATE POLICY "Users can update their safewalk logs" ON safewalk_logs
    FOR UPDATE USING (auth.uid()::uuid = creator_id);

-- Add a policy for security to view all safewalk logs
CREATE POLICY "Security can view all safewalk logs" ON safewalk_logs
    FOR SELECT USING (auth.jwt() ->> 'role' = 'security');

-- Emergency alerts policies (users can create, security can view all)
CREATE POLICY "Users can create emergency alerts" ON emergency_alerts
    FOR INSERT WITH CHECK (auth.uid()::uuid = user_id);

CREATE POLICY "Users can view their emergency alerts" ON emergency_alerts
    FOR SELECT USING (auth.uid()::uuid = user_id);

-- Add a policy for security to view all emergency alerts
CREATE POLICY "Security can view all emergency alerts" ON emergency_alerts
    FOR SELECT USING (auth.jwt() ->> 'role' = 'security');

-- Chat read status policies
CREATE POLICY "Users can view their chat read status" ON chat_read_status
    FOR SELECT USING (auth.uid()::uuid = user_id);

CREATE POLICY "Users can create chat read status" ON chat_read_status
    FOR INSERT WITH CHECK (auth.uid()::uuid = user_id);

CREATE POLICY "Users can update their chat read status" ON chat_read_status
    FOR UPDATE USING (auth.uid()::uuid = user_id);

-- Create functions for automated tasks

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Create triggers for updated_at
CREATE TRIGGER update_meets_updated_at BEFORE UPDATE ON meets
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_safewalk_logs_updated_at BEFORE UPDATE ON safewalk_logs
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_chat_read_status_updated_at BEFORE UPDATE ON chat_read_status
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Function to automatically create chat when meet is created
CREATE OR REPLACE FUNCTION create_meet_chat()
RETURNS TRIGGER AS $$
BEGIN
    -- Only create chat for meets that don't already have one
    IF NEW.chat_id IS NULL THEN
        INSERT INTO chats (id, meet_id, type, name, participant_ids, created_by)
        VALUES (
            'chat_' || NEW.id || '_' || EXTRACT(EPOCH FROM NOW()),
            NEW.id,
            'meet',
            NEW.title || ' Chat',
            NEW.participant_ids,
            NEW.creator_id::uuid
        );
        
        -- Update the meet with the chat_id
        NEW.chat_id := 'chat_' || NEW.id || '_' || EXTRACT(EPOCH FROM NOW());
    END IF;
    
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Create trigger for automatic chat creation
CREATE TRIGGER create_chat_on_meet_creation BEFORE INSERT ON meets
    FOR EACH ROW EXECUTE FUNCTION create_meet_chat();

-- Create storage bucket for meet images (run in Supabase Storage)
INSERT INTO storage.buckets (id, name, public) 
VALUES ('meet-images', 'meet-images', true)
ON CONFLICT (id) DO NOTHING;

-- Create storage policy for meet images
CREATE POLICY "Users can upload meet images" ON storage.objects
    FOR INSERT WITH CHECK (bucket_id = 'meet-images' AND auth.role() = 'authenticated');

CREATE POLICY "Anyone can view meet images" ON storage.objects
    FOR SELECT USING (bucket_id = 'meet-images');

CREATE POLICY "Users can update their meet images" ON storage.objects
    FOR UPDATE USING (bucket_id = 'meet-images' AND auth.uid()::text = owner);

CREATE POLICY "Users can delete their meet images" ON storage.objects
    FOR DELETE USING (bucket_id = 'meet-images' AND auth.uid()::text = owner);

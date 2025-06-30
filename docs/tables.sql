-- Tables and Indexes for TheMeetApp

-- Enable necessary extensions
CREATE extension if not exists "uuid-ossp";

-- Create meets table
CREATE TABLE IF NOT EXISTS meets (
    id uuid DEFAULT uuid_generate_v4() PRIMARY KEY,
    title text NOT NULL,
    description text,
    type text NOT NULL,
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

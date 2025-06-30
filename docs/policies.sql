-- Row Level Security (RLS) policies for TheMeetApp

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

-- SafeWalk logs policies
CREATE POLICY "Users can view their safewalk logs" ON safewalk_logs
    FOR SELECT USING (auth.uid()::uuid = creator_id);

CREATE POLICY "Users can create safewalk logs" ON safewalk_logs
    FOR INSERT WITH CHECK (auth.uid()::uuid = creator_id);

CREATE POLICY "Users can update their safewalk logs" ON safewalk_logs
    FOR UPDATE USING (auth.uid()::uuid = creator_id);

-- Security personnel policies
CREATE POLICY "Security can view all safewalk logs" ON safewalk_logs
    FOR SELECT USING (auth.jwt() ->> 'role' = 'security');

-- Emergency alerts policies
CREATE POLICY "Users can create emergency alerts" ON emergency_alerts
    FOR INSERT WITH CHECK (auth.uid()::uuid = user_id);

CREATE POLICY "Users can view their emergency alerts" ON emergency_alerts
    FOR SELECT USING (auth.uid()::uuid = user_id);

CREATE POLICY "Security can view all emergency alerts" ON emergency_alerts
    FOR SELECT USING (auth.jwt() ->> 'role' = 'security');

-- Chat read status policies
CREATE POLICY "Users can view their chat read status" ON chat_read_status
    FOR SELECT USING (auth.uid()::uuid = user_id);

CREATE POLICY "Users can create chat read status" ON chat_read_status
    FOR INSERT WITH CHECK (auth.uid()::uuid = user_id);

CREATE POLICY "Users can update their chat read status" ON chat_read_status
    FOR UPDATE USING (auth.uid()::uuid = user_id);

-- Enhanced Chat System Database Schema Updates
-- This script adds the new tables and columns needed for the modern chat features

-- Enable UUID extension if not already enabled
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Update existing messages table with enhanced fields
ALTER TABLE messages ADD COLUMN IF NOT EXISTS type VARCHAR(20) DEFAULT 'text';
ALTER TABLE messages ADD COLUMN IF NOT EXISTS status VARCHAR(20) DEFAULT 'sent';
ALTER TABLE messages ADD COLUMN IF NOT EXISTS reply_to_message_id UUID REFERENCES messages(id);
ALTER TABLE messages ADD COLUMN IF NOT EXISTS metadata JSONB;
ALTER TABLE messages ADD COLUMN IF NOT EXISTS is_deleted BOOLEAN DEFAULT false;
ALTER TABLE messages ADD COLUMN IF NOT EXISTS deleted_reason TEXT;
ALTER TABLE messages ADD COLUMN IF NOT EXISTS edited_at TIMESTAMP WITH TIME ZONE;

-- Add sender_name column if it doesn't exist (for easier querying)
ALTER TABLE messages ADD COLUMN IF NOT EXISTS sender_name TEXT;

-- Add content column as alias for message column (for consistency with new models)
-- We'll use message as the source but alias it in queries

-- Create message reactions table
CREATE TABLE IF NOT EXISTS message_reactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    message_id UUID NOT NULL REFERENCES messages(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES user_details(id) ON DELETE CASCADE,
    user_name TEXT NOT NULL,
    emoji TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(message_id, user_id, emoji)
);

-- Create message read status table
CREATE TABLE IF NOT EXISTS message_read_status (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    message_id UUID NOT NULL REFERENCES messages(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES user_details(id) ON DELETE CASCADE,
    read_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(message_id, user_id)
);

-- Create typing indicators table  
CREATE TABLE IF NOT EXISTS typing_indicators (
    chat_id TEXT NOT NULL REFERENCES chats(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES user_details(id) ON DELETE CASCADE,
    user_name TEXT NOT NULL,
    start_time TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    PRIMARY KEY(chat_id, user_id)
);

-- Add enhanced fields to chats table
ALTER TABLE chats ADD COLUMN IF NOT EXISTS photo TEXT;
ALTER TABLE chats ADD COLUMN IF NOT EXISTS settings JSONB;
ALTER TABLE chats ADD COLUMN IF NOT EXISTS is_pinned BOOLEAN DEFAULT false;
ALTER TABLE chats ADD COLUMN IF NOT EXISTS is_muted BOOLEAN DEFAULT false;
ALTER TABLE chats ADD COLUMN IF NOT EXISTS is_archived BOOLEAN DEFAULT false;

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_messages_type ON messages(type);
CREATE INDEX IF NOT EXISTS idx_messages_status ON messages(status);
CREATE INDEX IF NOT EXISTS idx_messages_reply_to ON messages(reply_to_message_id);
CREATE INDEX IF NOT EXISTS idx_messages_is_deleted ON messages(is_deleted);
CREATE INDEX IF NOT EXISTS idx_message_reactions_message_id ON message_reactions(message_id);
CREATE INDEX IF NOT EXISTS idx_message_reactions_user_id ON message_reactions(user_id);
CREATE INDEX IF NOT EXISTS idx_message_read_status_message_id ON message_read_status(message_id);
CREATE INDEX IF NOT EXISTS idx_message_read_status_user_id ON message_read_status(user_id);
CREATE INDEX IF NOT EXISTS idx_typing_indicators_chat_id ON typing_indicators(chat_id);
CREATE INDEX IF NOT EXISTS idx_typing_indicators_start_time ON typing_indicators(start_time);

-- Update RLS policies for new tables

-- Message reactions policies
ALTER TABLE message_reactions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view all message reactions" ON message_reactions
    FOR SELECT USING (true);

CREATE POLICY "Users can add their own reactions" ON message_reactions
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete their own reactions" ON message_reactions
    FOR DELETE USING (auth.uid() = user_id);

-- Message read status policies
ALTER TABLE message_read_status ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view all read status" ON message_read_status
    FOR SELECT USING (true);

CREATE POLICY "Users can mark messages as read" ON message_read_status
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own read status" ON message_read_status
    FOR UPDATE USING (auth.uid() = user_id);

-- Typing indicators policies
ALTER TABLE typing_indicators ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view typing indicators in their chats" ON typing_indicators
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM chat_participants cp 
            WHERE cp.chat_id = typing_indicators.chat_id 
            AND cp.user_id = auth.uid()
        )
    );

CREATE POLICY "Users can manage their own typing indicators" ON typing_indicators
    FOR ALL USING (auth.uid() = user_id);

-- Auto-cleanup function for old typing indicators
CREATE OR REPLACE FUNCTION cleanup_old_typing_indicators()
RETURNS void AS $$
BEGIN
    DELETE FROM typing_indicators 
    WHERE start_time < NOW() - INTERVAL '10 seconds';
END;
$$ LANGUAGE plpgsql;

-- Create a function to automatically set typing indicators cleanup
CREATE OR REPLACE FUNCTION trigger_cleanup_typing_indicators()
RETURNS trigger AS $$
BEGIN
    PERFORM cleanup_old_typing_indicators();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger to auto-cleanup typing indicators
DROP TRIGGER IF EXISTS cleanup_typing_trigger ON typing_indicators;
CREATE TRIGGER cleanup_typing_trigger
    AFTER INSERT OR UPDATE ON typing_indicators
    EXECUTE FUNCTION trigger_cleanup_typing_indicators();

-- Function to get enhanced message with reactions and reply info
CREATE OR REPLACE FUNCTION get_enhanced_messages(chat_id_param TEXT)
RETURNS TABLE (
    id UUID,
    chat_id TEXT,
    sender_id UUID,
    sender_name TEXT,
    sender_photo TEXT,
    content TEXT,
    type TEXT,
    status TEXT,
    message_timestamp TIMESTAMP WITH TIME ZONE,
    edited_at TIMESTAMP WITH TIME ZONE,
    reply_to_message_id UUID,
    metadata JSONB,
    is_deleted BOOLEAN,
    deleted_reason TEXT,
    reactions JSONB,
    reply_to_message JSONB
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        m.id,
        m.chat_id,
        m.sender_id,
        COALESCE(m.sender_name, ud.display_name, 'Unknown User') as sender_name,
        ud.avatar_url as sender_photo,
        m.message as content, -- Use existing 'message' column
        COALESCE(m.type, 'text') as type,
        COALESCE(m.status, 'sent') as status,
        m.created_at as message_timestamp, -- Use existing 'created_at' column
        m.edited_at,
        m.reply_to_message_id,
        m.metadata,
        COALESCE(m.is_deleted, false) as is_deleted,
        m.deleted_reason,
        COALESCE(
            (
                SELECT jsonb_agg(
                    jsonb_build_object(
                        'emoji', mr.emoji,
                        'user_id', mr.user_id,
                        'user_name', mr.user_name,
                        'created_at', mr.created_at
                    )
                )
                FROM message_reactions mr 
                WHERE mr.message_id = m.id
            ), 
            '[]'::jsonb
        ) as reactions,
        CASE 
            WHEN m.reply_to_message_id IS NOT NULL THEN
                (
                    SELECT jsonb_build_object(
                        'id', rm.id,
                        'sender_name', COALESCE(rm.sender_name, rud.display_name, 'Unknown User'),
                        'content', rm.message,
                        'type', COALESCE(rm.type, 'text'),
                        'created_at', rm.created_at
                    )
                    FROM messages rm 
                    LEFT JOIN user_details rud ON rm.sender_id = rud.id
                    WHERE rm.id = m.reply_to_message_id
                )
            ELSE NULL
        END as reply_to_message
    FROM messages m
    LEFT JOIN user_details ud ON m.sender_id = ud.id
    WHERE m.chat_id = chat_id_param
    AND (m.is_deleted IS NULL OR m.is_deleted = false OR m.sender_id = auth.uid())
    ORDER BY m.created_at ASC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Grant necessary permissions
GRANT EXECUTE ON FUNCTION get_enhanced_messages(TEXT) TO authenticated;

-- Comments for documentation
COMMENT ON TABLE message_reactions IS 'Stores emoji reactions to messages';
COMMENT ON TABLE message_read_status IS 'Tracks which users have read which messages';
COMMENT ON TABLE typing_indicators IS 'Real-time typing indicators for chat participants';
COMMENT ON FUNCTION get_enhanced_messages(TEXT) IS 'Returns messages with reactions, replies, and user info';
COMMENT ON FUNCTION cleanup_old_typing_indicators() IS 'Removes typing indicators older than 10 seconds';

-- Sample message types for reference:
-- 'text', 'image', 'voice', 'video', 'location', 'file', 'system'

-- Sample message statuses for reference:
-- 'sending', 'sent', 'delivered', 'read', 'failed'

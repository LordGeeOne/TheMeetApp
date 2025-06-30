-- Functions and Triggers for TheMeetApp

-- Drop existing triggers first
DROP TRIGGER IF EXISTS update_meets_updated_at ON meets;
DROP TRIGGER IF EXISTS update_safewalk_logs_updated_at ON safewalk_logs;
DROP TRIGGER IF EXISTS update_chat_read_status_updated_at ON chat_read_status;
DROP TRIGGER IF EXISTS create_chat_on_meet_creation ON meets;

-- Drop existing functions
DROP FUNCTION IF EXISTS update_updated_at_column CASCADE;
DROP FUNCTION IF EXISTS create_meet_chat CASCADE;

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
DECLARE
    new_chat_id TEXT;
BEGIN
    -- Generate a unique chat ID
    new_chat_id := 'chat_' || NEW.id || '_' || EXTRACT(EPOCH FROM NOW());
    
    -- Insert the chat record
    INSERT INTO chats (id, meet_id, type, name, participant_ids, created_by)
    VALUES (
        new_chat_id,
        NEW.id,
        'meet',
        NEW.title || ' Chat',
        NEW.participant_ids,
        NEW.creator_id
    );
    
    -- Update the meet with the chat_id
    UPDATE meets SET chat_id = new_chat_id WHERE id = NEW.id;
    
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Create trigger for automatic chat creation - now runs AFTER INSERT
CREATE TRIGGER create_chat_on_meet_creation
    AFTER INSERT ON meets
    FOR EACH ROW
    EXECUTE FUNCTION create_meet_chat();

-- Create alerts table for TheMeetApp patrol officer portal
-- This table stores security alerts that can be managed by patrol officers
-- Run this in your Supabase SQL Editor

-- Enable UUID extension if not already enabled
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Create alerts table
CREATE TABLE IF NOT EXISTS alerts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    title TEXT NOT NULL,
    description TEXT NOT NULL,
    location TEXT NOT NULL,
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),
    severity TEXT NOT NULL DEFAULT 'medium', -- 'low', 'medium', 'high', 'critical'
    status TEXT NOT NULL DEFAULT 'open', -- 'open', 'in_progress', 'resolved', 'closed'
    alert_type TEXT NOT NULL DEFAULT 'general', -- 'general', 'security', 'emergency', 'maintenance'
    reported_by UUID REFERENCES auth.users(id),
    reporter_name TEXT,
    reporter_contact TEXT,
    assigned_to UUID REFERENCES auth.users(id),
    resolved BOOLEAN DEFAULT FALSE,
    resolved_at TIMESTAMP WITH TIME ZONE,
    resolved_by UUID REFERENCES auth.users(id),
    priority INTEGER DEFAULT 3, -- 1 (highest) to 5 (lowest)
    tags TEXT[] DEFAULT ARRAY[]::TEXT[],
    metadata JSONB DEFAULT '{}'::JSONB,
    images TEXT[] DEFAULT ARRAY[]::TEXT[],
    timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_alerts_status ON alerts(status);
CREATE INDEX IF NOT EXISTS idx_alerts_severity ON alerts(severity);
CREATE INDEX IF NOT EXISTS idx_alerts_timestamp ON alerts(timestamp);
CREATE INDEX IF NOT EXISTS idx_alerts_resolved ON alerts(resolved);
CREATE INDEX IF NOT EXISTS idx_alerts_location ON alerts(location);

-- Create updated_at trigger
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_alerts_updated_at
    BEFORE UPDATE ON alerts
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Enable Row Level Security
ALTER TABLE alerts ENABLE ROW LEVEL SECURITY;

-- Create RLS policies

-- Anyone can view alerts (for patrol officers and security)
CREATE POLICY "Anyone can view alerts" ON alerts
    FOR SELECT USING (true);

-- Authenticated users can create alerts
CREATE POLICY "Authenticated users can create alerts" ON alerts
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

-- Users can update alerts they created or if they're assigned
CREATE POLICY "Users can update their alerts or assigned alerts" ON alerts
    FOR UPDATE USING (
        reported_by = auth.uid() OR 
        assigned_to = auth.uid() OR
        auth.role() = 'service_role'
    );

-- Only creators or assigned users can delete alerts
CREATE POLICY "Users can delete their alerts" ON alerts
    FOR DELETE USING (
        reported_by = auth.uid() OR 
        assigned_to = auth.uid() OR
        auth.role() = 'service_role'
    );

-- Insert some sample data for testing
INSERT INTO alerts (
    title,
    description,
    location,
    latitude,
    longitude,
    severity,
    alert_type,
    reporter_name,
    reporter_contact
) VALUES 
(
    'Broken Campus Light',
    'Street light near Engineering Building is not working, creating a dark area that poses safety concerns for students walking at night.',
    'Engineering Building, SPU Campus',
    -26.2041,
    28.0473,
    'medium',
    'maintenance',
    'Student Safety Committee',
    'safety@spu.ac.za'
),
(
    'Suspicious Activity Reported',
    'Multiple students reported seeing unknown individuals loitering near the library entrance after hours.',
    'Library Main Entrance',
    -26.2045,
    28.0470,
    'high',
    'security',
    'Library Security',
    'library@spu.ac.za'
),
(
    'Emergency Exit Blocked',
    'Fire exit in Science Building blocked by maintenance equipment. Immediate attention required.',
    'Science Building Exit B',
    -26.2038,
    28.0475,
    'high',
    'emergency',
    'Fire Safety Inspector',
    'fire.safety@spu.ac.za'
),
(
    'Campus WiFi Outage',
    'Students unable to access campus WiFi in Student Center area. Affecting study groups and online classes.',
    'Student Center',
    -26.2042,
    28.0472,
    'low',
    'general',
    'IT Help Desk',
    'it.support@spu.ac.za'
),
(
    'Parking Lot Security Concern',
    'Inadequate lighting in Parking Lot C making it unsafe for evening/night use. Several theft incidents reported.',
    'Parking Lot C',
    -26.2048,
    28.0468,
    'medium',
    'security',
    'Campus Security',
    'security@spu.ac.za'
);

-- Grant permissions
GRANT ALL ON alerts TO authenticated;
GRANT SELECT ON alerts TO anon;

-- Success message
SELECT 'Alerts table created successfully with sample data!' as status;
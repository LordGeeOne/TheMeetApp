-- Emergency Alerts Table RLS Policies
-- Run these commands in your Supabase SQL Editor

-- First, ensure RLS is enabled on the emergency_alerts table
ALTER TABLE emergency_alerts ENABLE ROW LEVEL SECURITY;

-- Policy 1: Allow authenticated users to read all emergency alerts
CREATE POLICY "Enable read access for authenticated users" ON emergency_alerts
    FOR SELECT USING (auth.role() = 'authenticated');

-- Policy 2: Allow authenticated users to insert emergency alerts
CREATE POLICY "Enable insert access for authenticated users" ON emergency_alerts
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

-- Policy 3: Allow users to update their own emergency alerts or patrol officers to update any
CREATE POLICY "Enable update for own alerts or patrol officers" ON emergency_alerts
    FOR UPDATE USING (
        auth.uid() = user_id::uuid OR 
        auth.email() = 'wackskuby1t@gmail.com'
    );

-- Policy 4: Allow users to delete their own emergency alerts or patrol officers to delete any
CREATE POLICY "Enable delete for own alerts or patrol officers" ON emergency_alerts
    FOR DELETE USING (
        auth.uid() = user_id::uuid OR 
        auth.email() = 'wackskuby1t@gmail.com'
    );

-- Alternative: If you want to give patrol officers full access to all operations
-- You can replace policies 2-4 with these more permissive ones:

/*
-- Policy 2 Alternative: Special access for patrol officers
CREATE POLICY "Enable insert for authenticated users and patrol officers" ON emergency_alerts
    FOR INSERT WITH CHECK (
        auth.role() = 'authenticated' AND (
            auth.uid() = user_id::uuid OR 
            auth.email() = 'wackskuby1t@gmail.com'
        )
    );

-- Policy 3 Alternative: Full update access for patrol officers
CREATE POLICY "Enable update for patrol officers" ON emergency_alerts
    FOR UPDATE USING (
        auth.role() = 'authenticated' AND (
            auth.uid() = user_id::uuid OR 
            auth.email() = 'wackskuby1t@gmail.com'
        )
    );

-- Policy 4 Alternative: Full delete access for patrol officers
CREATE POLICY "Enable delete for patrol officers" ON emergency_alerts
    FOR DELETE USING (
        auth.role() = 'authenticated' AND (
            auth.uid() = user_id::uuid OR 
            auth.email() = 'wackskuby1t@gmail.com'
        )
    );
*/

-- Check current policies (run this to see what policies exist)
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual, with_check
FROM pg_policies 
WHERE tablename = 'emergency_alerts';

-- Check if RLS is enabled
SELECT schemaname, tablename, rowsecurity
FROM pg_tables 
WHERE tablename = 'emergency_alerts';
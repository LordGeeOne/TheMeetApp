-- Enable Row Level Security on meets table
ALTER TABLE public.meets ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if they exist (to avoid conflicts)
DROP POLICY IF EXISTS "Users can view all meets" ON public.meets;
DROP POLICY IF EXISTS "Users can insert meets" ON public.meets;
DROP POLICY IF EXISTS "Users can update their own meets" ON public.meets;
DROP POLICY IF EXISTS "Users can delete their own meets" ON public.meets;
DROP POLICY IF EXISTS "Users can trigger emergency on any meet" ON public.meets;

-- Policy 1: Allow all authenticated users to SELECT (view) meets
CREATE POLICY "Users can view all meets" ON public.meets
    FOR SELECT
    TO authenticated
    USING (true);

-- Policy 2: Allow authenticated users to INSERT meets (they become the creator)
CREATE POLICY "Users can insert meets" ON public.meets
    FOR INSERT
    TO authenticated
    WITH CHECK (auth.uid() = creator_id);

-- Policy 3: Allow users to UPDATE meets they created OR any user can trigger emergency
CREATE POLICY "Users can update their own meets" ON public.meets
    FOR UPDATE
    TO authenticated
    USING (auth.uid() = creator_id OR true)
    WITH CHECK (auth.uid() = creator_id OR true);

-- Policy 4: Allow users to DELETE meets they created
CREATE POLICY "Users can delete their own meets" ON public.meets
    FOR DELETE
    TO authenticated
    USING (auth.uid() = creator_id);
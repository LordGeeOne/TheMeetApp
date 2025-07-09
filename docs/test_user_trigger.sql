-- Test script to verify user creation trigger is working
-- Run this in Supabase SQL Editor after applying the trigger fix

-- 1. Check if the trigger exists
SELECT 
    trigger_name, 
    event_manipulation, 
    action_timing,
    action_statement
FROM information_schema.triggers 
WHERE trigger_name = 'on_auth_user_created';

-- 2. Check if the function exists
SELECT 
    routine_name, 
    routine_type,
    security_type
FROM information_schema.routines 
WHERE routine_name = 'handle_new_user_details';

-- 3. Check current user_details count
SELECT 
    'Current user_details count: ' || COUNT(*) as status
FROM public.user_details;

-- 4. Check recent user_details entries (to see if trigger is working)
SELECT 
    id,
    display_name,
    preferences->>'user_type' as user_type,
    preferences->>'is_verified' as is_verified,
    created_at
FROM public.user_details 
ORDER BY created_at DESC 
LIMIT 5;

-- 5. Check if there are any auth.users without corresponding user_details
SELECT 
    au.id,
    au.email,
    au.created_at as auth_created,
    CASE 
        WHEN ud.id IS NOT NULL THEN 'Has user_details'
        ELSE 'Missing user_details'
    END as status
FROM auth.users au
LEFT JOIN public.user_details ud ON au.id = ud.id
ORDER BY au.created_at DESC;

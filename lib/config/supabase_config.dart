class SupabaseConfig {
  // Replace these with your actual Supabase project values
  static const String supabaseUrl = 'https://gmzqjsqzrhoimtdloaft.supabase.co';
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImdtenFqc3F6cmhvaW10ZGxvYWZ0Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTA5Nzk0MzIsImV4cCI6MjA2NjU1NTQzMn0.ueI24BdU-QpvJsbd75g2xCWbWQV7OjBHSlB2bNIsNTc';

  // Optional: Add other Supabase-related configuration
  static const String bucketName = 'profile-avatars'; // For file storage
  static const Duration authTimeout = Duration(seconds: 60);
}

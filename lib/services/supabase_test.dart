import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseTest {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Test basic connection
  static Future<bool> testConnection() async {
    try {
      print('Testing Supabase connection...');
      
      // Try to access a simple table (should exist after running the SQL)
      final response = await _supabase
          .from('meets')
          .select('count(*)')
          .limit(1);
      
      print('✅ Supabase connection successful!');
      print('Response: $response');
      return true;
    } catch (e) {
      print('❌ Supabase connection failed: $e');
      return false;
    }
  }

  // Test table existence
  static Future<void> testTables() async {
    final tables = ['meets', 'chats', 'messages', 'safewalk_logs', 'emergency_alerts', 'chat_read_status'];
    
    for (String table in tables) {
      try {
        await _supabase.from(table).select('count(*)').limit(1);
        print('✅ Table "$table" exists');
      } catch (e) {
        print('❌ Table "$table" missing or error: $e');
      }
    }
  }

  // Test creating a sample meet
  static Future<void> testMeetCreation() async {
    try {
      print('Testing meet creation...');
      
      final sampleMeet = {
        'title': 'Test Meet',
        'description': 'This is a test meet',
        'type': 'social',
        'location': 'Test Location',
        'latitude': 37.7749,
        'longitude': -122.4194,
        'time': DateTime.now().add(const Duration(hours: 1)).toIso8601String(),
        'creator_id': '00000000-0000-0000-0000-000000000000', // Sample UUID
        'participant_ids': [],
      };
      
      final response = await _supabase
          .from('meets')
          .insert(sampleMeet)
          .select();
      
      print('✅ Test meet created successfully!');
      print('Response: $response');
      
      // Delete the test meet
      if (response.isNotEmpty) {
        await _supabase
            .from('meets')
            .delete()
            .eq('id', response.first['id']);
        print('✅ Test meet deleted successfully!');
      }
      
    } catch (e) {
      print('❌ Meet creation test failed: $e');
    }
  }

  // Run all tests
  static Future<void> runAllTests() async {
    print('🧪 Starting Supabase Tests...\n');
    
    await testConnection();
    print('');
    
    await testTables();
    print('');
    
    await testMeetCreation();
    print('\n🏁 Tests completed!');
  }
}

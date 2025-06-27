import 'package:supabase_flutter/supabase_flutter.dart';

class SupabasePermissionHelper {
  static final SupabaseClient _supabase = Supabase.instance.client;
  
  static User? get user => _supabase.auth.currentUser;
  
  static Map<String, dynamic> getAuthDiagnostics() {
    final currentUser = user;
    return {
      'isLoggedIn': currentUser != null,
      'userId': currentUser?.id ?? 'null',
      'email': currentUser?.email ?? 'null',
      'isEmailVerified': currentUser?.emailConfirmedAt != null,
      'lastSignInTime': currentUser?.lastSignInAt?.toString() ?? 'null'
    };
  }

  static Future<void> logUserAction(String action, Map<String, dynamic> data) async {
    try {
      final currentUser = user;
      if (currentUser == null) return;

      await _supabase.from('user_actions').insert({
        'user_id': currentUser.id,
        'action': action,
        'data': data,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('Error logging user action: $e');
    }
  }

  static Future<void> updateUserActivity() async {
    try {
      final currentUser = user;
      if (currentUser == null) return;

      await _supabase
          .from('users')
          .update({
            'last_active': DateTime.now().toIso8601String()
          })
          .eq('id', currentUser.id);
    } catch (e) {
      print('Error updating user activity: $e');
    }
  }
}
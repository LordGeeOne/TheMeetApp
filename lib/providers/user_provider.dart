import 'package:flutter/foundation.dart';
import 'package:the_meet_app/models/user_model.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';

class UserProvider with ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  UserModel? _currentUser;
  bool _isLoading = false;
  bool _isLoaded = false;
  List<Meet> _createdMeets = [];
  List<Meet> _participatingMeets = [];
  bool _isInitializing = false;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isLoaded => _isLoaded;
  List<Meet> get createdMeets => _createdMeets;
  List<Meet> get participatingMeets => _participatingMeets;

  // Initialize the provider when explicitly called, not automatically
  Future<void> initialize() async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser != null) {
      await loadUserData(currentUser.id);
    }
  }

  // Load user data from Supabase
  Future<void> loadUserData(String userId) async {
    // Guard against concurrent loading operations
    if (_isLoading || _isInitializing) return;
    
    _isInitializing = true;
    _isLoading = true;
    // Notify on next frame to avoid blocking UI
    Future.microtask(() => notifyListeners());
    
    try {
      final response = await _supabase
          .from('user_details')
          .select()
          .eq('id', userId)
          .single();
      
      _currentUser = UserModel.fromMap(response, userId);
      _isLoaded = true;
    } catch (e) {
      print('Error loading user data: $e');
    } finally {
      _isLoading = false;
      _isInitializing = false;
      notifyListeners();
      
      // Preload user meets in the background after user data is loaded
      // This avoids blocking the UI thread
      if (_currentUser != null) {
        Future.microtask(() => loadUserMeets());
      }
    }
  }

  // Load user's created and participating meets
  Future<void> loadUserMeets() async {
    if (_currentUser == null || _isLoading) return;
    
    _isLoading = true;
    notifyListeners();
    
    try {
      // Load created meets
      final createdMeetsResponse = await _supabase
          .from('meets')
          .select()
          .eq('creator_id', _currentUser!.uid);
      
      _createdMeets = [];
      for (final data in createdMeetsResponse) {
        try {
          final meet = Meet.fromMap(data, data['id']);
          _createdMeets.add(meet);
        } catch (e) {
          print('Error parsing created meet ${data['id']}: $e');
          // Skip this meet but continue with others
        }
      }
      
      // Load participating meets using meet_participants table
      final participatingMeetsResponse = await _supabase
          .from('meets')
          .select('''
            *,
            meet_participants!inner (
              user_id,
              status
            )
          ''')
          .eq('meet_participants.user_id', _currentUser!.uid)
          .eq('meet_participants.status', 'active')
          .neq('creator_id', _currentUser!.uid); // Exclude created meets
      
      _participatingMeets = [];
      for (final data in participatingMeetsResponse) {
        try {
          final meet = Meet.fromMap(data, data['id']);
          _participatingMeets.add(meet);
        } catch (e) {
          print('Error parsing participating meet ${data['id']}: $e');
          // Skip this meet but continue with others
        }
      }
    } catch (e) {
      print('Error loading user meets: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  // Update user data in memory and Supabase
  Future<bool> updateUserData(UserModel updatedUser) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      await _supabase
          .from('user_details')
          .update(updatedUser.toMap())
          .eq('id', updatedUser.uid);
      
      _currentUser = updatedUser;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      print('Error updating user data: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
  
  // Clear user data on logout
  void clearUserData() {
    _currentUser = null;
    _createdMeets = [];
    _participatingMeets = [];
    _isLoaded = false;
    notifyListeners();
  }
}
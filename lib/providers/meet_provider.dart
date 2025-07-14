import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/providers/config_provider.dart';
import 'package:the_meet_app/services/database_service.dart';
import 'package:the_meet_app/services/service_locator.dart';

class MeetProvider with ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  final ConfigProvider _configProvider;
  late final DatabaseService _databaseService;
  
  MeetProvider({required ConfigProvider configProvider}) 
    : _configProvider = configProvider {
    _databaseService = DatabaseService(configProvider);
    _init();
  }

  Future<void> _init() async {
    try {
      // Force an immediate check for overdue meets when the provider initializes
      await _databaseService.getAllMeets();  // This will trigger overdue check
      startOverdueCheck();  // Start periodic checks for overdue meets
    } catch (e) {
      print('Error during MeetProvider initialization: $e');
    }
  }
  
  List<Meet> _upcomingMeets = [];
  List<Meet> _nearbyMeets = [];
  List<Meet> _allMeets = [];
  List<Meet> _allMeetsFromDatabase = []; // All meets including past ones for explore
  bool _isLoading = false;
  bool _isLoadingAllMeets = false; // Loading state for all meets fetch
  
  // Map to track meet availability notifications
  final Map<String, List<String>> _notificationRequests = {};
  
  // Getters
  List<Meet> get upcomingMeets => _upcomingMeets;
  List<Meet> get nearbyMeets => _nearbyMeets;
  List<Meet> get allMeets => _allMeets;
  List<Meet> get allMeetsFromDatabase => _allMeetsFromDatabase;
  bool get isLoading => _isLoading;
  bool get isLoadingAllMeets => _isLoadingAllMeets;
  
  // Get all meets, both upcoming and past
  Future<void> refreshMeets() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final userId = authService.currentUser?.id;
      
      if (userId == null) {
        throw Exception('User not authenticated');
      }
      
      // Get all meets
      _allMeets = await _databaseService.getAvailableMeets();
      
      // Filter upcoming meets (today and future)
      final now = DateTime.now();
      _upcomingMeets = _allMeets
          .where((meet) => meet.time.isAfter(now))
          .toList();
      
      // Sort upcoming meets by date (soonest first)
      _upcomingMeets.sort((a, b) => a.time.compareTo(b.time));
      
      // Get nearby meets (within 10 miles)
      _nearbyMeets = _upcomingMeets.toList();
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }
  
  // Register a user for notifications when a meet has available spots
  Future<bool> registerForAvailabilityNotification(String meetId, String userId) async {
    try {
      // Add to local tracking
      if (!_notificationRequests.containsKey(meetId)) {
        _notificationRequests[meetId] = [];
      }
      _notificationRequests[meetId]!.add(userId);
      
      // Add to Supabase
      await _supabase
          .from('meets')
          .update({
            'notification_requests': _notificationRequests[meetId]
          })
          .eq('id', meetId);
      
      return true;
    } catch (e) {
      print('Error registering for notification: $e');
      return false;
    }
  }
  
  // Unregister a user from notifications
  Future<bool> unregisterFromAvailabilityNotification(String meetId, String userId) async {
    try {
      // Remove from local tracking
      if (_notificationRequests.containsKey(meetId)) {
        _notificationRequests[meetId]!.remove(userId);
        if (_notificationRequests[meetId]!.isEmpty) {
          _notificationRequests.remove(meetId);
        }
      }
      
      // Update Supabase
      await _supabase
          .from('meets')
          .update({
            'notification_requests': _notificationRequests[meetId] ?? []
          })
          .eq('id', meetId);
      
      return true;
    } catch (e) {
      print('Error unregistering from notification: $e');
      return false;
    }
  }
  
  // Fetch a single meet by ID
  Future<Meet?> fetchMeetById(String meetId) async {
    try {
      return await _databaseService.getMeetById(meetId);
    } catch (e) {
      print('Error fetching meet by ID: $e');
      return null;
    }
  }
  
  // Create a new meet
  Future<String?> createMeet(Meet meet) async {
    try {
      final String? meetId = await _databaseService.createMeet(meet);
      
      if (meetId != null) {
        final newMeet = meet.copyWith(id: meetId);
        
        if (meet.time.isAfter(DateTime.now())) {
          _upcomingMeets.add(newMeet);
          _upcomingMeets.sort((a, b) => a.time.compareTo(b.time));
        }
        
        notifyListeners();
      }
      
      return meetId;
    } catch (e) {
      print('Error creating meet: $e');
      return null;
    }
  }
  
  // Update an existing meet
  Future<bool> updateMeet(Meet meet) async {
    try {
      final success = await _databaseService.updateMeet(meet);
      
      if (success) {
        // Update local lists
        final upcomingIndex = _upcomingMeets.indexWhere((m) => m.id == meet.id);
        if (upcomingIndex >= 0) {
          _upcomingMeets[upcomingIndex] = meet;
          _upcomingMeets.sort((a, b) => a.time.compareTo(b.time));
        }
        
        final nearbyIndex = _nearbyMeets.indexWhere((m) => m.id == meet.id);
        if (nearbyIndex >= 0) {
          _nearbyMeets[nearbyIndex] = meet;
        }
        
        notifyListeners();
      }
      
      return success;
    } catch (e) {
      print('Error updating meet: $e');
      return false;
    }
  }
  
  // Update the chatId for a meet
  Future<bool> updateMeetChatId(String meetId, String chatId) async {
    try {
      // Update the meet document in Supabase with the chat ID
      await _supabase
          .from('meets')
          .update({
            'chatId': chatId,
          })
          .eq('id', meetId);
      
      // Update local lists
      final upcomingIndex = _upcomingMeets.indexWhere((m) => m.id == meetId);
      if (upcomingIndex >= 0) {
        _upcomingMeets[upcomingIndex] = _upcomingMeets[upcomingIndex].copyWith(
          chatId: chatId,
        );
      }
      
      final nearbyIndex = _nearbyMeets.indexWhere((m) => m.id == meetId);
      if (nearbyIndex >= 0) {
        _nearbyMeets[nearbyIndex] = _nearbyMeets[nearbyIndex].copyWith(
          chatId: chatId,
        );
      }
      
      final allIndex = _allMeets.indexWhere((m) => m.id == meetId);
      if (allIndex >= 0) {
        _allMeets[allIndex] = _allMeets[allIndex].copyWith(
          chatId: chatId,
        );
      }
      
      notifyListeners();
      return true;
    } catch (e) {
      print('Error updating meet chatId: $e');
      return false;
    }
  }
  
  // Delete a meet
  Future<bool> deleteMeet(String meetId) async {
    try {
      // Delete meet document
      await _supabase.from('meets').delete().eq('id', meetId);
      
      // Delete meet chat and messages
      await _supabase.from('meet_chats').delete().eq('meet_id', meetId);
      await _supabase.from('chat_messages').delete().eq('chat_id', meetId);
      
      // Update local lists
      _upcomingMeets.removeWhere((meet) => meet.id == meetId);
      _nearbyMeets.removeWhere((meet) => meet.id == meetId);
      notifyListeners();
      
      return true;
    } catch (e) {
      print('Error deleting meet: $e');
      return false;
    }
  }
  
  // Join a meet
  Future<bool> joinMeet(String meetId, String userId) async {
    try {
      final success = await _databaseService.joinMeet(meetId, userId);

      if (success) {
        // Update local lists
        await refreshMeets();
        notifyListeners();
      }
      
      return success;
    } catch (e) {
      print('Error joining meet: $e');
      return false;
    }
  }
  
  // Add user to left field
  Future<bool> addUserToLeftField(String meetId, String userId) async {
    try {
      // Get current left users
      final response = await _supabase
          .from('meets')
          .select('left_users')
          .eq('id', meetId)
          .single();
      
      List<String> leftUsers = List<String>.from(response['left_users'] ?? []);
      if (!leftUsers.contains(userId)) {
        leftUsers.add(userId);
      }
      
      await _supabase
          .from('meets')
          .update({'left_users': leftUsers})
          .eq('id', meetId);
      
      return true;
    } catch (e) {
      print('Error adding user to leftUsers: $e');
      return false;
    }
  }
  
  // Leave a meet
  Future<bool> leaveMeet(String meetId, String userId) async {
    try {
      final success = await _databaseService.leaveMeet(meetId, userId);

      if (success) {
        // Update local lists
        await refreshMeets();
        notifyListeners();
      }
      
      return success;
    } catch (e) {
      print('Error leaving meet: $e');
      return false;
    }
  }

  // Get all meets from database (including past ones) for explore functionality
  Future<void> fetchAllMeetsFromDatabase() async {
    _isLoadingAllMeets = true;
    notifyListeners();
    
    try {
      // Get all meets from database without time filter
      _allMeetsFromDatabase = await _databaseService.getAllMeets();
      _isLoadingAllMeets = false;
      notifyListeners();
    } catch (e) {
      print('Error fetching all meets: $e');
      _allMeetsFromDatabase = [];
      _isLoadingAllMeets = false;
      notifyListeners();
    }
  }

  Timer? _overdueCheckTimer;

  @override
  void dispose() {
    _overdueCheckTimer?.cancel();
    super.dispose();
  }

  // Start checking for overdue meets periodically
  void startOverdueCheck() {
    // Cancel any existing timer
    _overdueCheckTimer?.cancel();
    
    // Check every 5 minutes
    _overdueCheckTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      refreshMeets();  // This will trigger the overdue check in DatabaseService
    });
  }
}
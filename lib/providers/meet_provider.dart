import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/providers/config_provider.dart';
import 'package:the_meet_app/services/service_locator.dart';

class MeetProvider with ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  final ConfigProvider _configProvider;
  
  MeetProvider({required ConfigProvider configProvider}) : _configProvider = configProvider;
  
  List<Meet> _upcomingMeets = [];
  List<Meet> _nearbyMeets = [];
  List<Meet> _allMeets = [];
  bool _isLoading = false;
  
  // Map to track meet availability notifications
  final Map<String, List<String>> _notificationRequests = {};
  
  // Getters
  List<Meet> get upcomingMeets => _upcomingMeets;
  List<Meet> get nearbyMeets => _nearbyMeets;
  List<Meet> get allMeets => _allMeets;
  bool get isLoading => _isLoading;
  
  // Get all meets, both upcoming and past
  Future<void> refreshMeets() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final userId = authService.currentUser?.id;
      
      if (userId == null) {
        throw Exception('User not authenticated');
      }
      
      // Get all meets from Supabase
      final response = await _supabase
          .from('meets')
          .select()
          .gt('time', DateTime.now().toIso8601String())
          .order('time');
      
      final List<Meet> fetchedMeets = [];
      for (final data in response) {
        try {
          final meet = Meet.fromMap(data, data['id']);
          fetchedMeets.add(meet);
        } catch (e) {
          print('Error parsing meet ${data['id']}: $e');
          // Skip this meet but continue with others
        }
      }
      
      // Process all meets
      _allMeets = fetchedMeets;
      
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
      final response = await _supabase
          .from('meets')
          .select()
          .eq('id', meetId)
          .single();
      
      try {
        return Meet.fromMap(response, response['id']);
      } catch (parseError) {
        print('Error parsing meet $meetId: $parseError');
        return null;
      }
    } catch (e) {
      print('Error fetching meet by ID: $e');
      return null;
    }
  }
  
  // Create a new meet
  Future<String?> createMeet(Meet meet) async {
    try {
      // Initialize with empty arrays for left users and notification requests
      final meetMap = meet.toMap();
      meetMap['leftUsers'] = [];
      meetMap['notificationRequests'] = [];
      
      final response = await _supabase
          .from('meets')
          .insert(meetMap)
          .select('id')
          .single();
      
      final newMeet = meet.copyWith(id: response['id']);
      
      if (meet.time.isAfter(DateTime.now())) {
        _upcomingMeets.add(newMeet);
        _upcomingMeets.sort((a, b) => a.time.compareTo(b.time));
      }
      
      notifyListeners();
      return response['id'];
    } catch (e) {
      print('Error creating meet: $e');
      return null;
    }
  }
  
  // Update an existing meet
  Future<bool> updateMeet(Meet meet) async {
    try {
      await _supabase
          .from('meets')
          .update(meet.toMap())
          .eq('id', meet.id);
      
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
      return true;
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
      // Get current meet data
      final response = await _supabase
          .from('meets')
          .select('participant_ids, left_users')
          .eq('id', meetId)
          .single();
      
      List<String> participantIds = List<String>.from(response['participant_ids'] ?? []);
      List<String> leftUsers = List<String>.from(response['left_users'] ?? []);
      
      // Remove from left users if present and add to participants
      leftUsers.remove(userId);
      if (!participantIds.contains(userId)) {
        participantIds.add(userId);
      }
      
      await _supabase
          .from('meets')
          .update({
            'left_users': leftUsers,
            'participant_ids': participantIds,
          })
          .eq('id', meetId);
      
      // Update local lists
      final upcomingIndex = _upcomingMeets.indexWhere((m) => m.id == meetId);
      if (upcomingIndex >= 0) {
        final updatedMeet = _upcomingMeets[upcomingIndex].copyWith(
          participantIds: participantIds,
        );
        _upcomingMeets[upcomingIndex] = updatedMeet;
      }
      
      final nearbyIndex = _nearbyMeets.indexWhere((m) => m.id == meetId);
      if (nearbyIndex >= 0) {
        final updatedMeet = _nearbyMeets[nearbyIndex].copyWith(
          participantIds: participantIds,
        );
        _nearbyMeets[nearbyIndex] = updatedMeet;
      }
      
      notifyListeners();
      return true;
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
      // Get the current meet to check if the user is the creator
      final meetResponse = await _supabase
          .from('meets')
          .select('creator_id')
          .eq('id', meetId)
          .single();
      
      if (meetResponse['creator_id'] == userId) {
        // If the user is the creator, delete the meet
        return await deleteMeet(meetId);
      } else {
        // If not the creator, just remove from participants
        final response = await _supabase
            .from('meets')
            .select('participant_ids')
            .eq('id', meetId)
            .single();
        
        List<String> participantIds = List<String>.from(response['participant_ids'] ?? []);
        participantIds.remove(userId);
        
        await _supabase
            .from('meets')
            .update({'participant_ids': participantIds})
            .eq('id', meetId);
        
        // Update local lists
        final upcomingIndex = _upcomingMeets.indexWhere((m) => m.id == meetId);
        if (upcomingIndex >= 0) {
          final updatedMeet = _upcomingMeets[upcomingIndex].copyWith(
            participantIds: participantIds,
          );
          _upcomingMeets[upcomingIndex] = updatedMeet;
        }
        
        final nearbyIndex = _nearbyMeets.indexWhere((m) => m.id == meetId);
        if (nearbyIndex >= 0) {
          final updatedMeet = _nearbyMeets[nearbyIndex].copyWith(
            participantIds: participantIds,
          );
          _nearbyMeets[nearbyIndex] = updatedMeet;
        }
        
        notifyListeners();
        return true;
      }
    } catch (e) {
      print('Error leaving meet: $e');
      return false;
    }
  }
}
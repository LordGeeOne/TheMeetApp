import 'package:supabase_flutter/supabase_flutter.dart'; // Replace Firebase imports
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/providers/config_provider.dart';

class DatabaseService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final ConfigProvider _configProvider;
  
  DatabaseService(this._configProvider);

  // Get all available meets
  Future<List<Meet>> getAvailableMeets() async {
    if (_configProvider.isDemo) {
      return [];
    } else {
      try {
        final response = await _supabase
            .from('meets')
            .select()
            .gt('time', DateTime.now().toIso8601String())
            .order('time')
            .limit(20);
            
        return response.map((data) => Meet.fromMap(data, data['id'])).toList();
      } catch (e) {
        print('Error fetching available meets: $e');
        return [];
      }
    }
  }

  // Create a new meet
  Future<String?> createMeet({
    required String type,
    required String title,
    required String description,
    required DateTime meetTime,
    required Map<String, dynamic> location,
    required int maxParticipants,
    required Map<String, dynamic> requirements,
    Map<String, dynamic>? additionalDetails,
    required String creatorId,
  }) async {
    if (_configProvider.isDemo) {
      return 'demo-meet-${DateTime.now().millisecondsSinceEpoch}';
    } else {
      try {
        // Check if user is authenticated
        final user = _supabase.auth.currentUser;
        if (user == null) {
          print('User not authenticated. Cannot create meet.');
          return null;
        }
        
        // Extract location details
        final String address = location['address'] ?? '';
        final double latitude = location['latitude'] ?? 0.0;
        final double longitude = location['longitude'] ?? 0.0;
        
        // Create meet data
        final meetData = {
          'title': title,
          'description': description,
          'location': address,
          'latitude': latitude,
          'longitude': longitude,
          'time': meetTime.toIso8601String(),
          'type': type,
          'max_participants': maxParticipants,
          'creator_id': user.id,
          'participant_ids': [user.id], // Creator is automatically a participant
          'image_url': additionalDetails?['imageUrl'] ?? '',
          'created_at': DateTime.now().toIso8601String(),
        };
        
        final response = await _supabase
            .from('meets')
            .insert(meetData)
            .select()
            .single();
        
        print('Meet created successfully with ID: ${response['id']}');
        return response['id'];
      } catch (e) {
        print('Error creating meet: $e');
        return null;
      }
    }
  }

  // Join a meet
  Future<bool> joinMeet(String meetId, String userId) async {
    if (_configProvider.isDemo) {
      return true;
    } else {
      try {
        // First get the current meet to access participant_ids
        final response = await _supabase
            .from('meets')
            .select('participant_ids')
            .eq('id', meetId)
            .single();
            
        List<String> participantIds = List<String>.from(response['participant_ids'] ?? []);
        
        if (!participantIds.contains(userId)) {
          participantIds.add(userId);
          
          await _supabase
              .from('meets')
              .update({'participant_ids': participantIds})
              .eq('id', meetId);
        }
        
        return true;
      } catch (e) {
        print('Error joining meet: $e');
        return false;
      }
    }
  }

  // Leave a meet
  Future<bool> leaveMeet(String meetId, String userId) async {
    if (_configProvider.isDemo) {
      return true;
    } else {
      try {
        // First get the current meet to access participant_ids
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
            
        return true;
      } catch (e) {
        print('Error leaving meet: $e');
        return false;
      }
    }
  }

  // Get user's created and participating meets
  Future<Map<String, List<Meet>>> getUserMeetsObjects(String userId) async {
    if (_configProvider.isDemo) {
      return {'created': [], 'participating': []};
    } else {
      try {
        final createdResponse = await _supabase
            .from('meets')
            .select()
            .eq('creator_id', userId)
            .gt('time', DateTime.now().toIso8601String())
            .order('time');
            
        final participatingResponse = await _supabase
            .from('meets')
            .select()
            .contains('participant_ids', [userId])
            .neq('creator_id', userId) // Exclude meets the user created
            .gt('time', DateTime.now().toIso8601String())
            .order('time');
            
        final created = createdResponse.map((data) => Meet.fromMap(data, data['id'])).toList();
        final participating = participatingResponse.map((data) => Meet.fromMap(data, data['id'])).toList();
        
        return {'created': created, 'participating': participating};
      } catch (e) {
        print('Error fetching user meets: $e');
        return {'created': [], 'participating': []};
      }
    }
  }
  
  // Helper method to check if a collection exists
  Future<bool> _collectionExists(String collectionPath) async {
    final query = await _supabase
        .from(collectionPath)
        .select()
        .limit(1);
    return query.isNotEmpty;
  }

  Future<void> updateMeetImage(String meetId, String imageUrl) async {
    await _supabase
        .from('meets')
        .update({'image_url': imageUrl})
        .eq('id', meetId);
  }

  // Get a single meet by ID
  Future<Meet?> getMeetById(String meetId) async {
    if (_configProvider.isDemo) {
      return null; // Demo mode returns null
    } else {
      try {
        final response = await _supabase
            .from('meets')
            .select()
            .eq('id', meetId)
            .single();
            
        return Meet.fromMap(response, response['id']);
      } catch (e) {
        print('Error fetching meet by ID: $e');
        return null;
      }
    }
  }
}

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
        
        final List<Meet> meets = [];
        for (final data in response) {
          try {
            final meet = Meet.fromMap(data, data['id']);
            meets.add(meet);
          } catch (e) {
            print('Error parsing meet ${data['id']}: $e');
            // Skip this meet but continue with others
          }
        }
        return meets;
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
    required String creatorId,
    String? coverImageUrl,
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
        
        print('Creating meet with data:');
        print('Type: $type');
        print('Title: $title');
        print('Time: ${meetTime.toUtc().toIso8601String()}');
        print('Creator: ${user.id}');
        print('Participant IDs: [${user.id}]');
        
        // Extract location details
        final String address = location['address'] ?? '';
        final double latitude = location['latitude'] ?? 0.0;
        final double longitude = location['longitude'] ?? 0.0;
        
        // Create meet data with proper JSON formatting
        final meetData = <String, dynamic>{
          'title': title,
          'description': description,
          'type': type,
          'location': address,
          'latitude': latitude,
          'longitude': longitude,
          'time': meetTime.toUtc().toIso8601String(),
          'max_participants': maxParticipants,
          'creator_id': user.id,
          'participant_ids': <String>[user.id], // Ensure this is a proper List<String>
          'status': 'active',
          'created_at': DateTime.now().toUtc().toIso8601String(),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        };

        // Add image URL if provided
        if (coverImageUrl != null) {
          meetData['image_url'] = coverImageUrl;
        }

        print('Inserting meet into database...');
        final response = await _supabase
            .from('meets')
            .insert(meetData)
            .select('id')
            .single();
            
        final meetId = response['id'] as String;
        print('Meet created with ID: $meetId');

        // Verify the meet exists with retries
        print('Verifying meet creation...');
        bool meetExists = false;
        int retries = 0;
        const maxRetries = 3;
        
        while (!meetExists && retries < maxRetries) {
          try {
            await _supabase
                .from('meets')
                .select()
                .eq('id', meetId)
                .single();
                
            meetExists = true;
            print('Meet verified successfully');
                    } catch (e) {
            print('Retry $retries: Meet not found yet, waiting...');
            await Future.delayed(const Duration(milliseconds: 500));
            retries++;
          }
        }
        
        if (!meetExists) {
          print('Failed to verify meet creation after $maxRetries attempts');
          throw Exception('Failed to verify meet creation');
        }
        
        return meetId;
      } catch (e) {
        print('Error creating meet: $e');
        throw Exception('Failed to create meet: $e');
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
            
        // Ensure participant_ids is properly parsed as List<String>
        final dynamic participantIdsData = response['participant_ids'];
        List<String> participantIds = [];
        
        if (participantIdsData is List) {
          participantIds = participantIdsData.cast<String>();
        } else if (participantIdsData != null) {
          print('Warning: participant_ids is not a list: $participantIdsData');
        }
        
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
            
        // Ensure participant_ids is properly parsed as List<String>
        final dynamic participantIdsData = response['participant_ids'];
        List<String> participantIds = [];
        
        if (participantIdsData is List) {
          participantIds = participantIdsData.cast<String>();
        } else if (participantIdsData != null) {
          print('Warning: participant_ids is not a list: $participantIdsData');
        }
        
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
            
        final List<Meet> created = [];
        for (final data in createdResponse) {
          try {
            final meet = Meet.fromMap(data, data['id']);
            created.add(meet);
          } catch (e) {
            print('Error parsing created meet ${data['id']}: $e');
          }
        }
        
        final List<Meet> participating = [];
        for (final data in participatingResponse) {
          try {
            final meet = Meet.fromMap(data, data['id']);
            participating.add(meet);
          } catch (e) {
            print('Error parsing participating meet ${data['id']}: $e');
          }
        }
        
        return {'created': created, 'participating': participating};
      } catch (e) {
        print('Error fetching user meets: $e');
        return {'created': [], 'participating': []};
      }
    }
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
  }

  // Get SafeWalk meets specifically
  Future<List<Meet>> getSafeWalkMeets() async {
    if (_configProvider.isDemo) {
      return [];
    } else {
      try {
        final response = await _supabase
            .from('meets')
            .select()
            .eq('type', 'SafeWalk')
            .gt('time', DateTime.now().toIso8601String())
            .order('time')
            .limit(10);
        
        final List<Meet> meets = [];
        for (final data in response) {
          try {
            final meet = Meet.fromMap(data, data['id']);
            meets.add(meet);
          } catch (e) {
            print('Error parsing SafeWalk meet ${data['id']}: $e');
          }
        }
        return meets;
      } catch (e) {
        print('Error fetching SafeWalk meets: $e');
        return [];
      }
    }
  }

  // Get active SafeWalks (happening now or soon)
  Future<List<Meet>> getActiveSafeWalks() async {
    if (_configProvider.isDemo) {
      return [];
    } else {
      try {
        final now = DateTime.now();
        final oneHourFromNow = now.add(const Duration(hours: 1));
        
        final response = await _supabase
            .from('meets')
            .select()
            .eq('type', 'SafeWalk')
            .gte('time', now.toIso8601String())
            .lte('time', oneHourFromNow.toIso8601String())
            .order('time');
        
        final List<Meet> meets = [];
        for (final data in response) {
          try {
            final meet = Meet.fromMap(data, data['id']);
            meets.add(meet);
          } catch (e) {
            print('Error parsing active SafeWalk meet ${data['id']}: $e');
          }
        }
        return meets;
      } catch (e) {
        print('Error fetching active SafeWalks: $e');
        return [];
      }
    }
  }

  // Update meet status (for SafeWalk monitoring)
  Future<bool> updateMeetStatus(String meetId, String status) async {
    if (_configProvider.isDemo) {
      return true;
    } else {
      try {
        await _supabase
            .from('meets')
            .update({
              'status': status,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', meetId);
        
        // Also update SafeWalk logs if it's a SafeWalk
        final meet = await getMeetById(meetId);
        if (meet?.type == 'SafeWalk') {
          await _supabase
              .from('safewalk_logs')
              .update({
                'status': status,
                'updated_at': DateTime.now().toIso8601String(),
              })
              .eq('meet_id', meetId);
        }
        
        return true;
      } catch (e) {
        print('Error updating meet status: $e');
        return false;
      }
    }
  }

  // Get user's SafeWalk history
  Future<List<Meet>> getUserSafeWalkHistory(String userId) async {
    if (_configProvider.isDemo) {
      return [];
    } else {
      try {
        final response = await _supabase
            .from('meets')
            .select()
            .eq('type', 'SafeWalk')
            .or('creator_id.eq.$userId,participant_ids.cs.["$userId"]')
            .order('time', ascending: false)
            .limit(20);
        
        final List<Meet> meets = [];
        for (final data in response) {
          try {
            final meet = Meet.fromMap(data, data['id']);
            meets.add(meet);
          } catch (e) {
            print('Error parsing SafeWalk history meet ${data['id']}: $e');
          }
        }
        return meets;
      } catch (e) {
        print('Error fetching SafeWalk history: $e');
        return [];
      }
    }
  }

  // Emergency: Update SafeWalk with panic alert
  Future<bool> triggerSafeWalkEmergency(String meetId, String userId) async {
    if (_configProvider.isDemo) {
      return true;
    } else {
      try {
        // Update meet status
        await _supabase
            .from('meets')
            .update({
              'status': 'emergency',
              'emergency_triggered_by': userId,
              'emergency_time': DateTime.now().toIso8601String(),
            })
            .eq('id', meetId);
        
        // Log emergency in SafeWalk logs
        await _supabase
            .from('safewalk_logs')
            .update({
              'status': 'emergency',
              'emergency_triggered': true,
              'emergency_time': DateTime.now().toIso8601String(),
              'emergency_user': userId,
            })
            .eq('meet_id', meetId);
        
        // Create emergency alert record
        await _supabase.from('emergency_alerts').insert(<String, dynamic>{
          'meet_id': meetId,
          'user_id': userId,
          'alert_type': 'panic_button',
          'location_data': <String, dynamic>{}, // Empty map for location data
          'timestamp': DateTime.now().toIso8601String(),
          'status': 'active',
        });
        
        return true;
      } catch (e) {
        print('Error triggering SafeWalk emergency: $e');
        return false;
      }
    }
  }
}

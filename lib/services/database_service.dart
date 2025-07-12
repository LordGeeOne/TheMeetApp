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
            .gt('meet_time', DateTime.now().toIso8601String())
            .order('meet_time')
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
    }

    try {
      // Validate user authentication
      final user = _supabase.auth.currentUser;
      if (user == null) {
        throw Exception('User must be authenticated to create a meet');
      }

      // Extract and validate location details
      final Map<String, dynamic> meetData = {
        'type': type,
        'title': title,
        'description': description,
        'meet_time': meetTime.toUtc().toIso8601String(),
        'max_participants': maxParticipants,
        'creator_id': user.id,
        'status': 'active',
        'location': location['address'] ?? '',
        'latitude': location['latitude'] ?? 0.0,
        'longitude': location['longitude'] ?? 0.0,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String()
      };

      // Add optional fields if provided
      if (coverImageUrl != null) {
        meetData['image_url'] = coverImageUrl;
      }

      // Begin a transaction
      // Insert meet into database
      final response = await _supabase
          .from('meets')
          .insert(meetData)
          .select()
          .single();

      final meetId = response['id'] as String;

      // Add creator as first participant
      await _supabase
          .from('meet_participants')
          .insert({
            'meet_id': meetId,
            'user_id': user.id,
            'status': 'active',
            'joined_at': DateTime.now().toUtc().toIso8601String()
          });

      // For SafeWalk type, create additional safewalk_logs entry
      if (type.toLowerCase() == 'safewalk') {
        await _supabase.from('safewalk_logs').insert({
          'meet_id': meetId,
          'route': location['address'] ?? '',
          'start_location': location['startLocation'] ?? '',
          'end_location': location['endLocation'] ?? '',
          'scheduled_time': meetTime.toUtc().toIso8601String(),
          'creator_id': user.id,
          'security_notified': false,
          'emergency_enabled': true,
          'max_participants': maxParticipants,
          'status': 'scheduled'
        });
      }

      return meetId;
    } catch (e) {
      print('Error creating meet: $e');
      throw Exception('Failed to create meet: $e');
    }
  }

  // Join a meet
  Future<bool> joinMeet(String meetId, String userId) async {
    if (_configProvider.isDemo) {
      return true;
    } else {
      try {
        // Check if user is already in the meet
        final existing = await _supabase
            .from('meet_participants')
            .select()
            .eq('meet_id', meetId)
            .eq('user_id', userId)
            .maybeSingle();

        if (existing != null) {
          if (existing['status'] == 'left') {
            await _supabase
                .from('meet_participants')
                .update({'status': 'active', 'joined_at': DateTime.now().toUtc().toIso8601String()})
                .eq('meet_id', meetId)
                .eq('user_id', userId);
          }
        } else {
          // Add new participant
          await _supabase
              .from('meet_participants')
              .insert({
                'meet_id': meetId,
                'user_id': userId,
                'status': 'active',
                'joined_at': DateTime.now().toUtc().toIso8601String()
              });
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
        // Check if user is the creator
        final meetResponse = await _supabase
            .from('meets')
            .select('creator_id')
            .eq('id', meetId)
            .single();

        if (meetResponse['creator_id'] == userId) {
          // If creator leaves, delete the meet
          // This should be handled by a separate delete method
          return false; // For now, don't allow creator to leave
        }

        // Update participant status to 'left'
        await _supabase
            .from('meet_participants')
            .update({'status': 'left'})
            .eq('meet_id', meetId)
            .eq('user_id', userId);
            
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
        // Get created meets
        final createdResponse = await _supabase
            .from('meets')
            .select()
            .eq('creator_id', userId)
            .gt('meet_time', DateTime.now().toIso8601String())
            .order('meet_time');
            
        // Get participating meets using meet_participants table
        final participatingResponse = await _supabase
            .from('meets')
            .select('''
              *,
              meet_participants!inner (
                user_id,
                status
              )
            ''')
            .eq('meet_participants.user_id', userId)
            .eq('meet_participants.status', 'active')
            .neq('creator_id', userId) // Exclude meets the user created
            .gt('meet_time', DateTime.now().toIso8601String())
            .order('meet_time');
            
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
            .gt('meet_time', DateTime.now().toIso8601String())
            .order('meet_time')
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
            .gte('meet_time', now.toIso8601String())
            .lte('meet_time', oneHourFromNow.toIso8601String())
            .order('meet_time');
        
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
        // Get SafeWalks where user is creator
        final createdResponse = await _supabase
            .from('meets')
            .select()
            .eq('type', 'SafeWalk')
            .eq('creator_id', userId)
            .order('meet_time', ascending: false);
            
        // Get SafeWalks where user is participant
        final participatingResponse = await _supabase
            .from('meets')
            .select('''
              *,
              meet_participants!inner (
                user_id,
                status
              )
            ''')
            .eq('type', 'SafeWalk')
            .eq('meet_participants.user_id', userId)
            .neq('creator_id', userId)
            .order('meet_time', ascending: false);
        
        final List<Meet> meets = [];
        
        // Add created SafeWalks
        for (final data in createdResponse) {
          try {
            final meet = Meet.fromMap(data, data['id']);
            meets.add(meet);
          } catch (e) {
            print('Error parsing created SafeWalk ${data['id']}: $e');
          }
        }
        
        // Add participating SafeWalks
        for (final data in participatingResponse) {
          try {
            final meet = Meet.fromMap(data, data['id']);
            meets.add(meet);
          } catch (e) {
            print('Error parsing participating SafeWalk ${data['id']}: $e');
          }
        }
        
        // Sort by time (most recent first) and limit
        meets.sort((a, b) => b.time.compareTo(a.time));
        return meets.take(20).toList();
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

import 'package:supabase_flutter/supabase_flutter.dart'; // Replace Firebase imports
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/providers/config_provider.dart';

class DatabaseService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final ConfigProvider _configProvider;
  
  DatabaseService(this._configProvider);

  // Common helper for meet queries with participants
  String get _meetWithParticipantsQuery => '''
    *,
    meet_participants!inner (
      user_id,
      status
    )
  ''';

  // Common helper to process meet data with participants
  Map<String, dynamic> _processMeetParticipants(Map<String, dynamic> data) {
    final List<Map<String, dynamic>> participants = 
        List<Map<String, dynamic>>.from(data['meet_participants'] ?? []);
    
    // Ensure creator is included in participants
    if (!participants.any((p) => p['user_id'] == data['creator_id'])) {
      participants.add({
        'user_id': data['creator_id'],
        'status': 'active'
      });
    }
    
    data['meet_participants'] = participants;
    return data;
  }

  // Common helper to parse meet data
  Meet? _parseMeetData(Map<String, dynamic> data) {
    try {
      final processedData = _processMeetParticipants(data);
      return Meet.fromMap(processedData, processedData['id']);
    } catch (e) {
      print('Error parsing meet ${data['id']}: $e');
      return null;
    }
  }

  // Common helper to process multiple meets
  List<Meet> _processMeetList(List<Map<String, dynamic>> response) {
    return response
        .map(_parseMeetData)
        .where((meet) => meet != null)
        .cast<Meet>()
        .toList();
  }

  // Get all available meets
  Future<List<Meet>> getAvailableMeets() async {
    if (_configProvider.isDemo) {
      return [];
    } else {
      try {
        print('Fetching available meets...'); // Debug print
        
        // Check and update any overdue meets
        await _checkAndUpdateOverdueMeets();
        
        // Now get only active and upcoming meets
        final activeResponse = await _supabase
            .from('meets')
            .select(_meetWithParticipantsQuery)
            .eq('status', 'active')  // Only get active meets
            .eq('meet_participants.status', 'active')  // Only get active participants
            .gt('meet_time', DateTime.now().toIso8601String())  // Only future meets
            .order('meet_time');
            
        return _processMeetList(activeResponse);
      } catch (e) {
        print('Error fetching available meets: $e');
        return [];
      }
    }
  }

  // Get all meets without a time filter
  Future<List<Meet>> getAllMeets() async {
    if (_configProvider.isDemo) {
      return [];
    } else {
      try {
        print('Fetching all meets...'); // Debug print
        
        // Check and update any overdue meets
        await _checkAndUpdateOverdueMeets();
        
        // Now get only active meets
        final activeResponse = await _supabase
            .from('meets')
            .select(_meetWithParticipantsQuery)
            .eq('status', 'active')  // Only get active meets
            .eq('meet_participants.status', 'active')  // Only get active participants
            .order('meet_time', ascending: false); // Show newest first
            
        return _processMeetList(activeResponse);
      } catch (e) {
        print('Error fetching all meets: $e');
        return [];
      }
    }
  }

  // Create a new meet
  Future<String?> createMeet(Meet meet) async {
    if (_configProvider.isDemo) {
      return 'demo-meet-${DateTime.now().millisecondsSinceEpoch}';
    }

    try {
      // Validate user authentication
      final user = _supabase.auth.currentUser;
      if (user == null) {
        throw Exception('User must be authenticated to create a meet');
      }

      // Extract meet data
      final Map<String, dynamic> meetData = meet.toMap();
      
      // Add/update required fields
      meetData['creator_id'] = user.id;
      meetData['status'] = 'active';
      meetData['created_at'] = DateTime.now().toUtc().toIso8601String();
      meetData['updated_at'] = DateTime.now().toUtc().toIso8601String();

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
      if (meet.type.toLowerCase() == 'safewalk') {
        await _supabase.from('safewalk_logs').insert({
          'meet_id': meetId,
          'route': meet.location,
          'start_location': meet.location, // Using location as start for now
          'end_location': '', // No end location in current model
          'scheduled_time': meet.time.toUtc().toIso8601String(),
          'creator_id': user.id,
          'security_notified': false,
          'emergency_enabled': true,
          'max_participants': meet.maxParticipants,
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
            .select('creator_id, chat_id')
            .eq('id', meetId)
            .single();

        final isCreator = meetResponse['creator_id'] == userId;
        final chatId = meetResponse['chat_id'];

        if (isCreator) {
          // If creator leaves, add system message and mark meet as creator-left
          await _addSystemMessage(
            chatId, 
            'Host left the meet',
            'system_host_left'
          );
          
          // Mark the meet as inactive since creator left
          await _supabase
              .from('meets')
              .update({
                'status': 'inactive',
                'updated_at': DateTime.now().toUtc().toIso8601String()
              })
              .eq('id', meetId);
              
          return true;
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

  // Helper method to add system messages
  Future<void> _addSystemMessage(String chatId, String content, String messageType) async {
    if (chatId.isEmpty) return;
    
    try {
      await _supabase.from('messages').insert({
        'chat_id': chatId,
        'sender_id': '00000000-0000-0000-0000-000000000000', // System user ID
        'sender_name': 'System',
        'message': content,
        'type': messageType,
        'status': 'sent',
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (e) {
      print('Error adding system message: $e');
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
      try {            // Check and update any overdue meets first
            await _checkAndUpdateOverdueMeets();
            
            // Then get the meet details
            final response = await _supabase
                .from('meets')
                .select('''
                  *,
                  meet_participants (
                    user_id,
                    status
                  )
                ''')
                .eq('id', meetId)
                .single();
        
        try {
          final meet = Meet.fromMap(response, response['id']);
          return meet;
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

  // Update an existing meet
  Future<bool> updateMeet(Meet meet) async {
    if (_configProvider.isDemo) {
      return true;
    } else {
      try {
        // Update the meet data
        await _supabase
            .from('meets')
            .update(meet.toMap())
            .eq('id', meet.id);

        return true;
      } catch (e) {
        print('Error updating meet: $e');
        return false;
      }
    }
  }



  // Check and update overdue meets
  Future<void> _checkAndUpdateOverdueMeets() async {
    if (_configProvider.isDemo) return;

    try {
      // Get all active meets that are overdue by more than 31 minutes
      final cutoffTime = DateTime.now().toUtc().subtract(const Duration(minutes: 31));
      final overdueMeets = await _supabase
          .from('meets')
          .select('id')
          .eq('status', 'active')
          .lt('meet_time', cutoffTime.toIso8601String());

      if (overdueMeets.isNotEmpty) {
        try {
          final result = await _supabase
              .rpc('mark_overdue_meets_inactive')
              .single();
          
          final updatedCount = result['rows_updated'] as int;
          if (updatedCount > 0) {
            print('Marked $updatedCount overdue meets as inactive');
          }
        } catch (e) {
          print('Failed to update overdue meets: $e');
          rethrow;
        }
      }
    } catch (e) {
      print('Error checking overdue meets: $e');
      rethrow;
    }
  }
}

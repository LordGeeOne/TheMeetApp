import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/providers/config_provider.dart';

class MeetService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final ConfigProvider _configProvider;
  
  MeetService(this._configProvider);

  Future<List<Meet>> getMeets() async {
    if (_configProvider.isDemo) {
      return [];
    }
    try {
      final response = await _supabase
          .from('meets')
          .select('''
            *,
            meet_participants!inner (
              user_id,
              status
            )
          ''')
          .eq('meet_participants.status', 'active')
          .order('meet_time');

      return response.map<Meet>((data) => Meet.fromMap(data, data['id'])).toList();
    } catch (e) {
      print('Error fetching meets: $e');
      return [];
    }
  }

  Future<List<Meet>> getSafeWalkMeets() async {
    if (_configProvider.isDemo) {
      return [];
    }
    try {
      final response = await _supabase
          .from('meets')
          .select('''
            *,
            meet_participants!inner (
              user_id,
              status
            )
          ''')
          .eq('type', 'SafeWalk')
          .eq('meet_participants.status', 'active')
          .order('meet_time');

      return response.map<Meet>((data) => Meet.fromMap(data, data['id'])).toList();
    } catch (e) {
      print('Error fetching SafeWalk meets: $e');
      return [];
    }
  }

  Future<Meet?> getMeet(String meetId) async {
    if (_configProvider.isDemo) {
      return null;
    }
    try {
      final response = await _supabase
          .from('meets')
          .select('''
            *,
            meet_participants!inner (
              user_id,
              status
            )
          ''')
          .eq('id', meetId)
          .single();

      return Meet.fromMap(response, response['id']);
    } catch (e) {
      print('Error fetching meet: $e');
      return null;
    }
  }

  Future<bool> joinMeet(String meetId, String userId) async {
    if (_configProvider.isDemo) {
      return true;
    }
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

  Future<bool> leaveMeet(String meetId, String userId) async {
    if (_configProvider.isDemo) {
      return true;
    }
    try {
      // Check if user is the creator
      final meet = await _supabase
          .from('meets')
          .select('creator_id')
          .eq('id', meetId)
          .single();

      if (meet['creator_id'] == userId) {
        // If creator leaves, delete the meet
        return await deleteMeet(meetId);
      }

      // Otherwise, update participant status to 'left'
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

  Future<String?> createMeet(Map<String, dynamic> meetData) async {
    if (_configProvider.isDemo) {
      return 'demo-meet-${DateTime.now().millisecondsSinceEpoch}';
    }
    
    try {
      final response = await _supabase
          .from('meets')
          .insert(meetData)
          .select()
          .single();

      final meetId = response['id'];

      // Add creator as first participant
      await _supabase
          .from('meet_participants')
          .insert({
            'meet_id': meetId,
            'user_id': meetData['creator_id'],
            'status': 'active',
            'joined_at': DateTime.now().toUtc().toIso8601String()
          });

      return meetId;
    } catch (e) {
      print('Error creating meet: $e');
      return null;
    }
  }

  Future<bool> deleteMeet(String meetId) async {
    if (_configProvider.isDemo) {
      return true;
    }
    
    try {
      await _supabase.rpc('set_session_replica');
      
      await Future.wait([
        _supabase.from('meet_participants').delete().eq('meet_id', meetId),
        _supabase.from('safewalk_logs').delete().eq('meet_id', meetId),
        _supabase.from('chats').delete().eq('meet_id', meetId),
        _supabase.from('meets').delete().eq('id', meetId),
      ]);
      
      await _supabase.rpc('set_session_origin');
      return true;
    } catch (e) {
      await _supabase.rpc('set_session_origin');
      print('Error deleting meet: $e');
      return false;
    }
  }
}
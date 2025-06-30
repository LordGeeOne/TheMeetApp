import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/chat.dart';
import '../models/meet.dart';
import 'package:the_meet_app/providers/config_provider.dart';

class ChatService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final ConfigProvider _configProvider;

  ChatService(this._configProvider);

  // Create a chat for a meet
  Future<String?> createMeetChat(Meet meet) async {
    if (_configProvider.isDemo) {
      return 'demo-meet-chat-${meet.id}-${DateTime.now().millisecondsSinceEpoch}';
    }
    
    try {
      print('Creating chat for meet: ${meet.id}');
      
      // First verify the meet exists and get its chat_id
      print('Verifying meet exists...');
      bool chatCreated = false;
      String? chatId;
      int retries = 0;
      const maxRetries = 3;
      
      while (!chatCreated && retries < maxRetries) {
        try {
          final meetData = await _supabase
              .from('meets')
              .select('chat_id')
              .eq('id', meet.id)
              .single();
              
          if (meetData != null && meetData['chat_id'] != null) {
            chatId = meetData['chat_id'];
            print('Found existing chat: $chatId');
            chatCreated = true;
            break;
          }
          
          print('Retry $retries: Chat not found yet, waiting...');
          await Future.delayed(const Duration(milliseconds: 500));
          retries++;
        } catch (e) {
          print('Error checking for chat: $e');
          await Future.delayed(const Duration(milliseconds: 500));
          retries++;
          
          if (retries >= maxRetries) {
            throw Exception('Failed to verify chat creation after $maxRetries attempts');
          }
        }
      }
      
      return chatId;
    } catch (e) {
      print('Error creating chat: $e');
      throw Exception('Failed to create chat: $e');
    }
  }

  // Create a group chat
  Future<String?> createGroupChat({
    required Meet meet,
    required String creatorId,
  }) async {
    if (_configProvider.isDemo) {
      return 'demo-chat-${DateTime.now().millisecondsSinceEpoch}';
    }
    
    try {
      final chatId = 'group_${meet.id}_${DateTime.now().millisecondsSinceEpoch}';
      
      await _supabase.from('chats').insert({
        'id': chatId,
        'meet_id': meet.id,
        'type': 'group',
        'name': '${meet.title} Group',
        'participant_ids': meet.participantIds,
        'created_by': creatorId,
        'created_at': DateTime.now().toIso8601String(),
      });
      
      return chatId;
    } catch (e) {
      print('Error creating group chat: $e');
      return null;
    }
  }

  // Get or create a direct chat between two users
  Future<String?> getOrCreateDirectChat({
    required String userId1,
    required String userId2,
  }) async {
    if (_configProvider.isDemo) {
      return 'demo-direct-chat-${DateTime.now().millisecondsSinceEpoch}';
    }
    
    try {
      // First check if a direct chat already exists
      final existingChats = await _supabase
          .from('chats')
          .select()
          .eq('type', 'direct')
          .contains('participant_ids', [userId1])
          .contains('participant_ids', [userId2])
          .limit(1);
      
      if (existingChats.isNotEmpty) {
        return existingChats.first['id'] as String;
      }
      
      // Create new direct chat
      final chatId = 'direct_${userId1}_${userId2}_${DateTime.now().millisecondsSinceEpoch}';
      
      await _supabase.from('chats').insert({
        'id': chatId,
        'type': 'direct',
        'name': 'Direct Chat',
        'participant_ids': [userId1, userId2],
        'created_by': userId1,
        'created_at': DateTime.now().toIso8601String(),
      });
      
      return chatId;
    } catch (e) {
      print('Error creating direct chat: $e');
      return null;
    }
  }

  // Get all chats for a user (from meets they participate in)
  Future<List<Chat>> getMeetChats(String userId) async {
    if (_configProvider.isDemo) {
      return [];
    }
    
    try {
      await _supabase
          .from('chats')
          .select()
          .contains('participant_ids', [userId])
          .eq('type', 'meet')
          .order('created_at', ascending: false);
      
      // For now, return empty list. TODO: Implement Chat.fromMap when model is available
      return [];
    } catch (e) {
      print('Error fetching meet chats: $e');
      return [];
    }
  }

  // Get messages for a chat as a stream for real-time updates
  Stream<List<Message>> getChatMessages(String chatId) {
    if (_configProvider.isDemo) {
      return Stream.value([]);
    }
    
    try {
      return _supabase
          .from('messages')
          .stream(primaryKey: ['id'])
          .eq('chat_id', chatId)
          .order('created_at', ascending: true)
          .map((data) => data.map((item) => Message.fromSupabase(item)).toList());
    } catch (e) {
      print('Error streaming chat messages: $e');
      return Stream.value([]);
    }
  }

  // Get direct messages for a user
  Future<List<DirectMessage>> getDirectMessages(String userId) async {
    if (_configProvider.isDemo) {
      return [];
    }
    
    try {
      final response = await _supabase
          .from('chats')
          .select('*, messages(*)')
          .eq('type', 'direct')
          .contains('participant_ids', [userId])
          .order('last_message_time', ascending: false);
      
      return response.map((item) => DirectMessage.fromSupabase(item)).toList();
    } catch (e) {
      print('Error fetching direct messages: $e');
      return [];
    }
  }

  // Get direct chat messages as a stream
  Stream<List<Message>> getDirectChatMessages(String chatId) {
    if (_configProvider.isDemo) {
      return Stream.value([]);
    }
    
    try {
      return _supabase
          .from('messages')
          .stream(primaryKey: ['id'])
          .eq('chat_id', chatId)
          .order('created_at', ascending: true)
          .map((data) => data.map((item) => Message.fromSupabase(item)).toList());
    } catch (e) {
      print('Error streaming direct chat messages: $e');
      return Stream.value([]);
    }
  }

  // Send a message to a chat
  Future<bool> sendMessage({
    required String chatId,
    required String senderId,
    required String message,
    String? messageType,
  }) async {
    if (_configProvider.isDemo) {
      return true;
    }
    
    try {
      await _supabase.from('messages').insert({
        'chat_id': chatId,
        'sender_id': senderId,
        'message': message,
        'message_type': messageType ?? 'text',
        'created_at': DateTime.now().toIso8601String(),
      });
      
      // Update the chat's last message
      await _supabase.from('chats').update({
        'last_message': message,
        'last_message_time': DateTime.now().toIso8601String(),
      }).eq('id', chatId);
      
      return true;
    } catch (e) {
      print('Error sending message: $e');
      return false;
    }
  }

  // Send a direct message
  Future<bool> sendDirectMessage(String chatId, dynamic userModel, String recipientId, String message) async {
    if (_configProvider.isDemo) {
      return true;
    }
    
    try {
      // Extract sender ID from userModel (assuming it has an id property)
      final senderId = userModel?.id ?? userModel?.userId ?? '';
      
      await _supabase.from('messages').insert({
        'chat_id': chatId,
        'sender_id': senderId,
        'message': message,
        'message_type': 'text',
        'recipient_id': recipientId,
        'created_at': DateTime.now().toIso8601String(),
      });
      
      // Update the chat's last message
      await _supabase.from('chats').update({
        'last_message': message,
        'last_message_time': DateTime.now().toIso8601String(),
      }).eq('id', chatId);
      
      return true;
    } catch (e) {
      print('Error sending direct message: $e');
      return false;
    }
  }

  // Send a chat message
  Future<bool> sendChatMessage(String chatId, dynamic userModel, String message) async {
    if (_configProvider.isDemo) {
      return true;
    }
    
    try {
      // Extract sender ID from userModel (assuming it has an id property)
      final senderId = userModel?.id ?? userModel?.userId ?? '';
      
      await _supabase.from('messages').insert({
        'chat_id': chatId,
        'sender_id': senderId,
        'message': message,
        'message_type': 'text',
        'created_at': DateTime.now().toIso8601String(),
      });
      
      // Update the chat's last message
      await _supabase.from('chats').update({
        'last_message': message,
        'last_message_time': DateTime.now().toIso8601String(),
      }).eq('id', chatId);
      
      return true;
    } catch (e) {
      print('Error sending chat message: $e');
      return false;
    }
  }

  // Add a user to a chat (when they join a meet)
  Future<bool> addUserToChat(String chatId, String userId) async {
    if (_configProvider.isDemo) {
      return true;
    }
    
    try {
      // Get current participants
      final chat = await _supabase
          .from('chats')
          .select('participant_ids')
          .eq('id', chatId)
          .single();
      
      List<String> participantIds = List<String>.from(chat['participant_ids'] ?? []);
      
      if (!participantIds.contains(userId)) {
        participantIds.add(userId);
        
        await _supabase.from('chats').update({
          'participant_ids': participantIds
        }).eq('id', chatId);
      }
      
      return true;
    } catch (e) {
      print('Error adding user to chat: $e');
      return false;
    }
  }

  // Remove a user from a chat (when they leave a meet)
  Future<bool> removeUserFromChat(String chatId, String userId) async {
    if (_configProvider.isDemo) {
      return true;
    }
    
    try {
      // Get current participants
      final chat = await _supabase
          .from('chats')
          .select('participant_ids')
          .eq('id', chatId)
          .single();
      
      List<String> participantIds = List<String>.from(chat['participant_ids'] ?? []);
      participantIds.remove(userId);
      
      await _supabase.from('chats').update({
        'participant_ids': participantIds
      }).eq('id', chatId);
      
      return true;
    } catch (e) {
      print('Error removing user from chat: $e');
      return false;
    }
  }

  // Override getChatMessages to return a stream for real-time updates
  Stream<List<Message>> getChatMessagesStream(String chatId) {
    if (_configProvider.isDemo) {
      return Stream.value([]);
    }
    
    try {
      return _supabase
          .from('messages')
          .stream(primaryKey: ['id'])
          .eq('chat_id', chatId)
          .order('created_at', ascending: true)
          .map((data) => data.map((item) => Message.fromSupabase(item)).toList());
    } catch (e) {
      print('Error getting chat messages stream: $e');
      return Stream.value([]);
    }
  }

  // Mark direct chat as read
  Future<bool> markDirectChatAsRead(String chatId, String userId) async {
    if (_configProvider.isDemo) {
      return true;
    }
    
    try {
      // Update or insert read status
      await _supabase.from('chat_read_status').upsert({
        'chat_id': chatId,
        'user_id': userId,
        'last_read_at': DateTime.now().toIso8601String(),
      });
      
      return true;
    } catch (e) {
      print('Error marking direct chat as read: $e');
      return false;
    }
  }

  // Mark chat as read
  Future<bool> markChatAsRead(String chatId, String userId) async {
    if (_configProvider.isDemo) {
      return true;
    }
    
    try {
      // Update or insert read status
      await _supabase.from('chat_read_status').upsert({
        'chat_id': chatId,
        'user_id': userId,
        'last_read_at': DateTime.now().toIso8601String(),
      });
      
      return true;
    } catch (e) {
      print('Error marking chat as read: $e');
      return false;
    }
  }
}
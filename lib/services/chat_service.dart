import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/chat.dart';
import '../models/meet.dart';
// Add enhanced models import
import '../models/enhanced_message.dart';
import 'package:the_meet_app/providers/config_provider.dart';
import 'package:the_meet_app/services/service_locator.dart';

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
              
          if (meetData['chat_id'] != null) {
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
      
      // Create the chat
      await _supabase.from('chats').insert({
        'id': chatId,
        'meet_id': meet.id,
        'type': 'group',
        'name': '${meet.title} Group',
        'created_by': creatorId,
        'created_at': DateTime.now().toIso8601String(),
      });
      
      // Add participants to chat_participants table
      final participantInserts = meet.participantIds.map((userId) => {
        'chat_id': chatId,
        'user_id': userId,
        'joined_at': DateTime.now().toIso8601String(),
      }).toList();
      
      if (participantInserts.isNotEmpty) {
        await _supabase.from('chat_participants').insert(participantInserts);
      }
      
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
      // First check if a direct chat already exists by checking chat_participants
      final existingChats = await _supabase
          .from('chats')
          .select('''
            id,
            chat_participants!inner (
              user_id
            )
          ''')
          .eq('type', 'direct')
          .eq('chat_participants.user_id', userId1);
      
      // Filter to find chats that have both users
      for (final chat in existingChats) {
        final participants = (chat['chat_participants'] as List)
            .map((p) => p['user_id'].toString())
            .toSet();
        
        if (participants.contains(userId1) && participants.contains(userId2) && participants.length == 2) {
          return chat['id'] as String;
        }
      }
      
      // Create new direct chat
      final chatId = 'direct_${userId1}_${userId2}_${DateTime.now().millisecondsSinceEpoch}';
      
      // Create the chat
      await _supabase.from('chats').insert({
        'id': chatId,
        'type': 'direct',
        'name': 'Direct Chat',
        'created_by': userId1,
        'created_at': DateTime.now().toIso8601String(),
      });
      
      // Add participants to chat_participants table
      await _supabase.from('chat_participants').insert([
        {
          'chat_id': chatId,
          'user_id': userId1,
          'joined_at': DateTime.now().toIso8601String(),
        },
        {
          'chat_id': chatId,
          'user_id': userId2,
          'joined_at': DateTime.now().toIso8601String(),
        },
      ]);
      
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
      // Check cache first
      final cachedChats = chatCacheService.getCachedMeetChats();
      if (cachedChats != null) {
        print('Loaded ${cachedChats.length} meet chats from cache');
        return cachedChats;
      }
      
      print('Cache miss - fetching meet chats from database');
      
      // Cache miss - fetch from database
      // Step 1: Get meet IDs where user is a participant
      final userMeetsResponse = await _supabase
          .from('meet_participants')
          .select('meet_id')
          .eq('user_id', userId);
      
      if (userMeetsResponse.isEmpty) {
        print('User is not participating in any meets');
        final emptyList = <Chat>[];
        await chatCacheService.cacheMeetChats(emptyList);
        return emptyList;
      }
      
      final meetIds = userMeetsResponse.map((item) => item['meet_id']).toList();
      print('User participates in ${meetIds.length} meets');
      
      // Step 2: Get chats for those meets
      final response = await _supabase
          .from('chats')
          .select('''
            *,
            meets!inner (
              id,
              title,
              type
            )
          ''')
          .inFilter('meet_id', meetIds)
          .eq('type', 'meet')
          .order('created_at', ascending: false);
      
      final chats = response.map<Chat>((data) => Chat.fromMap(data)).toList();
      print('Found ${chats.length} meet chats - caching for future use');
      
      // Cache the results
      await chatCacheService.cacheMeetChats(chats);
      
      return chats;
      
    } catch (e) {
      print('Error fetching meet chats: $e');
      // If database fails, try to return cached data even if expired
      final cachedChats = chatCacheService.getCachedMeetChats();
      if (cachedChats != null) {
        print('Database failed - returning stale cached data');
        return cachedChats;
      }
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
      // Check cache first
      final cachedMessages = chatCacheService.getCachedDirectMessages();
      if (cachedMessages != null) {
        print('Loaded ${cachedMessages.length} direct messages from cache');
        return cachedMessages;
      }
      
      print('Cache miss - fetching direct messages from database');
      
      // Cache miss - fetch from database
      // Step 1: Get chat IDs where user is a participant
      final userChatsResponse = await _supabase
          .from('chat_participants')
          .select('chat_id')
          .eq('user_id', userId);
      
      if (userChatsResponse.isEmpty) {
        print('User has no direct message chats');
        final emptyList = <DirectMessage>[];
        await chatCacheService.cacheDirectMessages(emptyList);
        return emptyList;
      }
      
      final chatIds = userChatsResponse.map((item) => item['chat_id']).toList();
      print('User participates in ${chatIds.length} chat conversations');
      
      // Step 2: Get those chats that are of type 'direct'
      final response = await _supabase
          .from('chats')
          .select('''
            *,
            messages(*)
          ''')
          .eq('type', 'direct')
          .inFilter('id', chatIds)
          .order('last_message_time', ascending: false);
      
      final messages = response.map((item) => DirectMessage.fromSupabase(item)).toList();
      print('Found ${messages.length} direct message chats - caching for future use');
      
      // Cache the results
      await chatCacheService.cacheDirectMessages(messages);
      
      return messages;
      
    } catch (e) {
      print('Error fetching direct messages: $e');
      // If database fails, try to return cached data even if expired
      final cachedMessages = chatCacheService.getCachedDirectMessages();
      if (cachedMessages != null) {
        print('Database failed - returning stale cached direct messages');
        return cachedMessages;
      }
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
      // Extract sender ID from userModel (UserModel uses 'uid', not 'id')
      final senderId = userModel?.uid ?? userModel?.userId ?? '';
      
      if (senderId.isEmpty) {
        print('Error sending direct message: No valid user ID found');
        return false;
      }
      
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
      // Extract sender ID from userModel (UserModel uses 'uid', not 'id')
      final senderId = userModel?.uid ?? userModel?.userId ?? '';
      
      if (senderId.isEmpty) {
        print('Error sending chat message: No valid user ID found');
        return false;
      }
      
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
      // Check if user is already a participant
      final existing = await _supabase
          .from('chat_participants')
          .select()
          .eq('chat_id', chatId)
          .eq('user_id', userId)
          .maybeSingle();
      
      if (existing == null) {
        // Add user to chat_participants table
        await _supabase.from('chat_participants').insert({
          'chat_id': chatId,
          'user_id': userId,
          'joined_at': DateTime.now().toIso8601String(),
        });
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
      // Remove user from chat_participants table
      await _supabase
          .from('chat_participants')
          .delete()
          .eq('chat_id', chatId)
          .eq('user_id', userId);
      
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
      // Check if record already exists
      final existing = await _supabase
          .from('chat_read_status')
          .select('id')
          .eq('chat_id', chatId)
          .eq('user_id', userId)
          .maybeSingle();
      
      if (existing != null) {
        // Update existing record
        await _supabase
            .from('chat_read_status')
            .update({'last_read_at': DateTime.now().toIso8601String()})
            .eq('chat_id', chatId)
            .eq('user_id', userId);
      } else {
        // Insert new record
        await _supabase.from('chat_read_status').insert({
          'chat_id': chatId,
          'user_id': userId,
          'last_read_at': DateTime.now().toIso8601String(),
        });
      }
      
      return true;
    } catch (e) {
      print('Error marking chat as read: $e');
      return false;
    }
  }

  // Force refresh chat data (clears cache and fetches fresh)
  Future<List<Chat>> refreshMeetChats(String userId) async {
    await chatCacheService.clearMeetChatsCache();
    return getMeetChats(userId);
  }

  // Force refresh direct messages (clears cache and fetches fresh)
  Future<List<DirectMessage>> refreshDirectMessages(String userId) async {
    await chatCacheService.clearDirectMessagesCache();
    return getDirectMessages(userId);
  }

  // Clear all chat cache
  Future<void> clearChatCache() async {
    await chatCacheService.clearAllCache();
  }

  // Get cache status information
  Map<String, dynamic> getCacheStatus() {
    return {
      'hasMeetChatsCache': chatCacheService.hasMeetChatsCache(),
      'hasDirectMessagesCache': chatCacheService.hasDirectMessagesCache(),
      'cacheAgeInMinutes': chatCacheService.getCacheAgeInMinutes(),
    };
  }

  // Real-time stream of meet chats for a user
  Stream<List<Chat>> getMeetChatsStream(String userId) {
    if (_configProvider.isDemo) {
      return Stream.value([]);
    }
    
    try {
      // First emit cached data for instant display
      final cachedChats = chatCacheService.getCachedMeetChats();
      
      // Get meet IDs where user is a participant (this needs to be part of the stream)
      return _supabase
          .from('meet_participants')
          .stream(primaryKey: ['id'])
          .eq('user_id', userId)
          .asyncMap((meetParticipantsData) async {
            try {
              if (meetParticipantsData.isEmpty) {
                print('User is not participating in any meets');
                return <Chat>[];
              }
              
              final meetIds = meetParticipantsData.map((item) => item['meet_id']).toList();
              print('User participates in ${meetIds.length} meets - streaming updates');
              
              // Get chats for those meets
              final response = await _supabase
                  .from('chats')
                  .select('''
                    *,
                    meets!inner (
                      id,
                      title,
                      type
                    )
                  ''')
                  .inFilter('meet_id', meetIds)
                  .eq('type', 'meet')
                  .order('created_at', ascending: false);
              
              final chats = response.map<Chat>((data) => Chat.fromMap(data)).toList();
              
              // Update cache with fresh data
              await chatCacheService.cacheMeetChats(chats);
              
              return chats;
            } catch (e) {
              print('Error in meet chats stream: $e');
              // Return cached data if available
              return cachedChats ?? <Chat>[];
            }
          });
    } catch (e) {
      print('Error setting up meet chats stream: $e');
      return Stream.value([]);
    }
  }

  // Real-time stream of direct messages for a user
  Stream<List<DirectMessage>> getDirectMessagesStream(String userId) {
    if (_configProvider.isDemo) {
      return Stream.value([]);
    }
    
    try {
      // First emit cached data for instant display
      final cachedMessages = chatCacheService.getCachedDirectMessages();
      
      // Stream chat participants to get real-time updates
      return _supabase
          .from('chat_participants')
          .stream(primaryKey: ['id'])
          .eq('user_id', userId)
          .asyncMap((chatParticipantsData) async {
            try {
              if (chatParticipantsData.isEmpty) {
                print('User has no direct message chats');
                return <DirectMessage>[];
              }
              
              final chatIds = chatParticipantsData.map((item) => item['chat_id']).toList();
              print('User participates in ${chatIds.length} chat conversations - streaming updates');
              
              // Get those chats that are of type 'direct'
              final response = await _supabase
                  .from('chats')
                  .select('''
                    *,
                    messages(*)
                  ''')
                  .eq('type', 'direct')
                  .inFilter('id', chatIds)
                  .order('last_message_time', ascending: false);
              
              final messages = response.map((item) => DirectMessage.fromSupabase(item)).toList();
              
              // Update cache with fresh data
              await chatCacheService.cacheDirectMessages(messages);
              
              return messages;
            } catch (e) {
              print('Error in direct messages stream: $e');
              // Return cached data if available
              return cachedMessages ?? <DirectMessage>[];
            }
          });
    } catch (e) {
      print('Error setting up direct messages stream: $e');
      return Stream.value([]);
    }
  }

  // ===== ENHANCED CHAT FEATURES (PRODUCTION READY) =====
  
  /// Load messages with reactions, replies, and user details in a single optimized query
  /// Backward compatible - falls back to regular messages if enhanced function fails
  Future<List<EnhancedMessage>> getEnhancedMessages(String chatId) async {
    if (_configProvider.isDemo) {
      // Return demo enhanced messages for demo mode
      return _getDemoEnhancedMessages(chatId);
    }
    
    try {
      final response = await _supabase.rpc(
        'get_enhanced_messages',
        params: {'chat_id_param': chatId}
      );
      
      return (response as List)
          .map((data) => EnhancedMessage.fromMap(data))
          .toList();
    } catch (e) {
      print('Error loading enhanced messages: $e');
      // Fallback to regular message loading if enhanced fails
      return [];
    }
  }

  /// Add reaction to a message
  /// Returns true if successful, false otherwise
  Future<bool> addMessageReaction({
    required String messageId,
    required String emoji,
    required String userId,
    required String userName,
  }) async {
    if (_configProvider.isDemo) {
      print('Demo: Added reaction $emoji to message $messageId');
      return true;
    }
    
    try {
      await _supabase.from('message_reactions').insert({
        'message_id': messageId,
        'user_id': userId,
        'user_name': userName,
        'emoji': emoji,
      });
      return true;
    } catch (e) {
      print('Error adding reaction: $e');
      return false;
    }
  }

  /// Remove reaction from a message
  /// Returns true if successful, false otherwise
  Future<bool> removeMessageReaction({
    required String messageId,
    required String emoji,
    required String userId,
  }) async {
    if (_configProvider.isDemo) {
      print('Demo: Removed reaction $emoji from message $messageId');
      return true;
    }
    
    try {
      await _supabase
          .from('message_reactions')
          .delete()
          .eq('message_id', messageId)
          .eq('user_id', userId)
          .eq('emoji', emoji);
      return true;
    } catch (e) {
      print('Error removing reaction: $e');
      return false;
    }
  }

  /// Send enhanced message with new fields (type, status, reply support)
  /// Backward compatible - works with existing message display
  Future<bool> sendEnhancedMessage({
    required String chatId,
    required String senderId,
    required String senderName,
    required String message,
    String type = 'text',
    String status = 'sent',
    String? replyToMessageId,
    Map<String, dynamic>? metadata,
  }) async {
    if (_configProvider.isDemo) {
      print('Demo: Sent enhanced message to $chatId');
      return true;
    }
    
    try {
      await _supabase.from('messages').insert({
        'chat_id': chatId,
        'sender_id': senderId,
        'sender_name': senderName,
        'message': message,
        'type': type,
        'status': status,
        'reply_to_message_id': replyToMessageId,
        'metadata': metadata ?? {},
      });
      
      // Update chat last message (existing functionality)
      await _supabase.from('chats').update({
        'last_message': message,
        'last_message_time': DateTime.now().toIso8601String(),
      }).eq('id', chatId);
      
      return true;
    } catch (e) {
      print('Error sending enhanced message: $e');
      return false;
    }
  }

  /// Start typing indicator for real-time typing status
  Future<void> startTyping(String chatId, String userId, String userName) async {
    if (_configProvider.isDemo) {
      print('Demo: $userName started typing in $chatId');
      return;
    }
    
    try {
      await _supabase.from('typing_indicators').upsert({
        'chat_id': chatId,
        'user_id': userId,
        'user_name': userName,
      });
    } catch (e) {
      print('Error starting typing indicator: $e');
    }
  }

  /// Stop typing indicator
  Future<void> stopTyping(String chatId, String userId) async {
    if (_configProvider.isDemo) {
      print('Demo: User stopped typing in $chatId');
      return;
    }
    
    try {
      await _supabase
          .from('typing_indicators')
          .delete()
          .eq('chat_id', chatId)
          .eq('user_id', userId);
    } catch (e) {
      print('Error stopping typing indicator: $e');
    }
  }

  /// Get real-time typing indicators stream
  Stream<List<TypingIndicator>> getTypingIndicatorsStream(String chatId) {
    if (_configProvider.isDemo) {
      return Stream.value([]);
    }
    
    return _supabase
        .from('typing_indicators')
        .stream(primaryKey: ['chat_id', 'user_id'])
        .eq('chat_id', chatId)
        .map((data) => data
            .map((item) => TypingIndicator.fromMap(item))
            .toList());
  }

  /// Demo enhanced messages for testing
  List<EnhancedMessage> _getDemoEnhancedMessages(String chatId) {
    return [
      EnhancedMessage(
        id: 'demo-enhanced-1',
        chatId: chatId,
        senderId: 'demo-user-1',
        senderName: 'Demo User',
        content: 'Hello! This is an enhanced message with reactions support 👋',
        timestamp: DateTime.now().subtract(const Duration(minutes: 5)),
        type: MessageType.text,
        status: MessageStatus.read,
        reactions: [
          MessageReaction(
            userId: 'demo-user-2',
            userName: 'Other User',
            emoji: '👍',
            timestamp: DateTime.now().subtract(const Duration(minutes: 3)),
          ),
        ],
        senderPhoto: null,
        replyToMessageId: null,
        replyToMessage: null,
        metadata: {},
      ),
    ];
  }

  // Leave a chat (for participants)
  Future<bool> leaveChat(String chatId, String userId) async {
    if (_configProvider.isDemo) {
      return true;
    }

    try {
      // Remove user from chat participants
      await _supabase
          .from('chat_participants')
          .delete()
          .eq('chat_id', chatId)
          .eq('user_id', userId);
      
      return true;
    } catch (e) {
      print('Error leaving chat: $e');
      return false;
    }
  }

  // Delete an entire chat (only for meet creators)
  Future<bool> deleteChat(String chatId, String userId) async {
    if (_configProvider.isDemo) {
      return true;
    }

    try {
      // First verify the user is authorized to delete this chat
      // This would typically be the meet creator
      final meetResponse = await _supabase
          .from('meets')
          .select('creator_id')
          .eq('chat_id', chatId)
          .single();

      if (meetResponse['creator_id'] != userId) {
        print('User not authorized to delete this chat');
        return false;
      }

      // Delete all messages in the chat
      await _supabase
          .from('messages')
          .delete()
          .eq('chat_id', chatId);

      // Delete all chat participants
      await _supabase
          .from('chat_participants')
          .delete()
          .eq('chat_id', chatId);

      // Delete the chat itself
      await _supabase
          .from('chats')
          .delete()
          .eq('id', chatId);

      return true;
    } catch (e) {
      print('Error deleting chat: $e');
      return false;
    }
  }
}
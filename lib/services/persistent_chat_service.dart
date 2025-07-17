import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';
import '../models/chat.dart';
import 'local_chat_database.dart';
import 'package:the_meet_app/providers/config_provider.dart';

/// Optimized Chat Service with persistent local storage
/// Works like WhatsApp/Instagram/Telegram - chats stay permanently on device
/// with real-time sync from server
class PersistentChatService with ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  final ConfigProvider _configProvider;
  final LocalChatDatabase _localDb = LocalChatDatabase();

  // Stream controllers for real-time updates
  final Map<String, StreamController<List<Message>>> _messageStreams = {};
  
  PersistentChatService(this._configProvider);

  // ===== HYBRID APPROACH: LOCAL FIRST, SYNC WITH SERVER =====

  /// Get meet chats - Local first, then sync with server
  /// This ensures instant loading like WhatsApp while staying up-to-date
  Future<List<Chat>> getMeetChats(String userId) async {
    // 1. Load from local database immediately (instant like WhatsApp)
    final localChats = await _localDb.getStoredMeetChats();
    
    // 2. Sync with server in background (if not in demo mode)
    if (!_configProvider.isDemo) {
      _syncMeetChatsFromServer(userId);
    }
    
    // 3. Return local data immediately for instant UI
    return localChats;
  }

  /// Background sync with server for meet chats
  Future<void> _syncMeetChatsFromServer(String userId) async {
    try {
      // Get current local chats first (these should persist like WhatsApp)
      final localChats = await _localDb.getStoredMeetChats();
      
      // Get meet IDs where user is a participant
      final userMeetIds = await _getUserMeetIds(userId);
      
      // Get new chats from server that user is currently participating in
      final response = await _supabase
          .from('chats')
          .select('''
            *,
            meets!inner(
              id,
              title,
              type,
              creator_id
            ),
            messages(*)
          ''')
          .eq('type', 'meet')
          .inFilter('meet_id', userMeetIds)
          .order('last_message_time', ascending: false);

      final serverChats = response.map((item) => Chat.fromSupabase(item)).toList();
      
      // Merge strategy: Add new chats from server, but keep existing local chats
      final Map<String, Chat> mergedChats = {};
      
      // First, add all existing local chats (they persist like WhatsApp)
      for (final localChat in localChats) {
        mergedChats[localChat.id] = localChat;
      }
      
      // Then, add or update with server chats (this adds new chats and updates existing ones)
      for (final serverChat in serverChats) {
        mergedChats[serverChat.id] = serverChat;
      }
      
      final finalChats = mergedChats.values.toList();
      
      // Store merged data locally
      await _localDb.storeMeetChats(finalChats);
      
      // Notify UI of updates
      notifyListeners();
      
    } catch (e) {
      print('Server sync failed, using local data: $e');
    }
  }

  /// Get direct messages - Local first approach
  Future<List<DirectMessage>> getDirectMessages(String userId) async {
    // Load from local database immediately
    final localMessages = await _localDb.getStoredDirectMessages();
    
    // Sync with server in background
    if (!_configProvider.isDemo) {
      _syncDirectMessagesFromServer(userId);
    }
    
    return localMessages;
  }

  /// Background sync for direct messages
  Future<void> _syncDirectMessagesFromServer(String userId) async {
    try {
      // Get user's direct message chat IDs
      final userChatIds = await _getUserChatIds(userId);
      
      final response = await _supabase
          .from('chats')
          .select('''
            *,
            messages(*)
          ''')
          .eq('type', 'direct')
          .inFilter('id', userChatIds)
          .order('last_message_time', ascending: false);

      final serverMessages = response.map((item) => DirectMessage.fromSupabase(item)).toList();
      
      // Store server data locally
      await _localDb.storeDirectMessages(serverMessages);
      
      // Notify UI
      notifyListeners();
      
    } catch (e) {
      print('Direct messages sync failed: $e');
    }
  }

  // ===== MESSAGE OPERATIONS (PERSISTENT LIKE WHATSAPP) =====

  /// Get messages for a chat - Load from local first, then sync
  Stream<List<Message>> getChatMessages(String chatId) {
    // Create stream if doesn't exist
    if (!_messageStreams.containsKey(chatId)) {
      _messageStreams[chatId] = StreamController<List<Message>>.broadcast();
      _loadMessagesForChat(chatId);
    }
    
    return _messageStreams[chatId]!.stream;
  }

  /// Load messages - Local first, then server sync
  Future<void> _loadMessagesForChat(String chatId) async {
    try {
      // 1. Load local messages immediately
      final localMessages = await _localDb.getStoredMessages(chatId);
      _messageStreams[chatId]?.add(localMessages);
      
      // 2. Sync with server if not demo
      if (!_configProvider.isDemo) {
        await _syncMessagesFromServer(chatId);
      }
      
    } catch (e) {
      print('Error loading messages for chat $chatId: $e');
      _messageStreams[chatId]?.add([]);
    }
  }

  /// Sync messages from server
  Future<void> _syncMessagesFromServer(String chatId) async {
    try {
      final response = await _supabase
          .from('messages')
          .select('*')
          .eq('chat_id', chatId)
          .order('created_at', ascending: true);

      final serverMessages = response.map((data) => Message.fromSupabase(data)).toList();
      
      // Store messages locally
      await _localDb.storeMessages(chatId, serverMessages);
      
      // Update stream
      _messageStreams[chatId]?.add(serverMessages);
      
    } catch (e) {
      print('Message sync failed for chat $chatId: $e');
    }
  }

  /// Send message - Store locally immediately, then sync to server
  Future<bool> sendChatMessage(String chatId, dynamic userModel, String message) async {
    try {
      // 1. Create message object
      final newMessage = Message(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        chatId: chatId,
        senderId: userModel.uid ?? userModel.id,
        senderName: userModel.displayName ?? userModel.name ?? 'Unknown',
        senderPhoto: userModel.photoURL ?? userModel.photo ?? '',
        text: message,
        timestamp: DateTime.now(),
        isRead: true,
      );

      // 2. Store locally immediately (like WhatsApp)
      await _localDb.storeMessages(chatId, [newMessage]);
      
      // 3. Update local stream immediately
      final localMessages = await _localDb.getStoredMessages(chatId);
      _messageStreams[chatId]?.add(localMessages);
      
      // 4. Send to server in background (if not demo)
      if (!_configProvider.isDemo) {
        _sendMessageToServer(chatId, userModel, message);
      }
      
      return true;
    } catch (e) {
      print('Error sending message: $e');
      return false;
    }
  }

  /// Send message to server in background
  Future<void> _sendMessageToServer(String chatId, dynamic userModel, String message) async {
    try {
      await _supabase.from('messages').insert({
        'chat_id': chatId,
        'sender_id': userModel.uid ?? userModel.id,
        'sender_name': userModel.displayName ?? userModel.name ?? 'Unknown',
        'sender_photo': userModel.photoURL ?? userModel.photo ?? '',
        'message': message,
        'created_at': DateTime.now().toIso8601String(),
      });
      
      // Update chat's last message
      await _supabase.from('chats').update({
        'last_message': message,
        'last_message_time': DateTime.now().toIso8601String(),
      }).eq('id', chatId);
      
    } catch (e) {
      print('Failed to sync message to server: $e');
      // Message is still saved locally, will retry on next sync
    }
  }

  // ===== ENHANCED FEATURES =====

  /// Add reaction - Store locally, sync to server
  Future<bool> addMessageReaction({
    required String messageId,
    required String emoji,
    required String userId,
    required String userName,
  }) async {
    try {
      // Store locally first
      // (You'd add this to LocalChatDatabase)
      
      // Sync to server
      if (!_configProvider.isDemo) {
        await _supabase.from('message_reactions').insert({
          'message_id': messageId,
          'user_id': userId,
          'user_name': userName,
          'emoji': emoji,
        });
      }
      
      return true;
    } catch (e) {
      print('Error adding reaction: $e');
      return false;
    }
  }

  // ===== UTILITY METHODS =====

  /// Mark chat as read - Update locally and server
  Future<void> markChatAsRead(String chatId, String userId, {bool isDirectMessage = false}) async {
    // Update locally immediately
    await _localDb.markChatAsRead(chatId, isDirectMessage: isDirectMessage);
    
    // Update server in background
    if (!_configProvider.isDemo) {
      try {
        await _supabase.from('chats').update({
          'unread_count': 0,
        }).eq('id', chatId);
      } catch (e) {
        print('Failed to sync read status to server: $e');
      }
    }
  }

  /// Get total unread count from local database
  Future<int> getTotalUnreadCount() async {
    return await _localDb.getTotalUnreadCount();
  }

  /// Force refresh from server (like pull to refresh)
  Future<void> forceRefreshFromServer(String userId) async {
    if (_configProvider.isDemo) return;
    
    try {
      await _syncMeetChatsFromServer(userId);
      await _syncDirectMessagesFromServer(userId);
      notifyListeners();
    } catch (e) {
      print('Force refresh failed: $e');
    }
  }

  /// Delete chat permanently (local and server)
  Future<bool> deleteChat(String chatId, {bool isDirectMessage = false}) async {
    try {
      // Delete locally
      await _localDb.deleteChat(chatId, isDirectMessage: isDirectMessage);
      
      // Delete from server
      if (!_configProvider.isDemo) {
        await _supabase.from('chats').delete().eq('id', chatId);
      }
      
      // Clean up stream
      _messageStreams[chatId]?.close();
      _messageStreams.remove(chatId);
      
      notifyListeners();
      return true;
    } catch (e) {
      print('Error deleting chat: $e');
      return false;
    }
  }

  /// Clear all local data (for logout/reset)
  Future<void> clearAllLocalData() async {
    await _localDb.clearAllData();
    
    // Close all streams
    for (final stream in _messageStreams.values) {
      stream.close();
    }
    _messageStreams.clear();
    
    notifyListeners();
  }

  /// Get local database size (for settings/storage info)
  Future<double> getLocalDatabaseSize() async {
    return await _localDb.getDatabaseSize();
  }

  /// Update chat with current participant information
  /// Used to sync chat data with meet changes
  Future<void> updateMeetChatParticipants(String chatId, Chat updatedChat) async {
    try {
      await _localDb.updateMeetChat(updatedChat);
      print('Updated chat $chatId with current participant data');
      notifyListeners();
    } catch (e) {
      print('Error updating chat participants: $e');
      rethrow;
    }
  }

  /// Remove a chat when user leaves the meet
  /// This is the only way chats should be removed (like WhatsApp when you leave a group)
  Future<void> removeChatForUser(String chatId, String userId) async {
    try {
      // Remove the chat from local storage
      await _localDb.deleteChat(chatId, isDirectMessage: false);
      print('Removed chat $chatId for user $userId (user left meet)');
      notifyListeners();
    } catch (e) {
      print('Error removing chat: $e');
      rethrow;
    }
  }

  /// Refresh participant data for a chat by fetching latest meet info
  /// Call this when you know meet participants have changed
  Future<void> refreshChatParticipants(String chatId, String meetId) async {
    try {
      if (_configProvider.isDemo) return;
      
      // Get latest participant data from server using meet_participants table
      final participantsResponse = await _supabase
          .from('meet_participants')
          .select('user_id')
          .eq('meet_id', meetId)
          .eq('status', 'active');
      
      final latestParticipantIds = participantsResponse
          .map<String>((participant) => participant['user_id'] as String)
          .toList();
      
      // Get current chat from local storage
      final localChats = await _localDb.getStoredMeetChats();
      final chatIndex = localChats.indexWhere((chat) => chat.id == chatId);
      
      if (chatIndex != -1) {
        // Update the chat with latest participant data
        final currentChat = localChats[chatIndex];
        final updatedChat = Chat(
          id: currentChat.id,
          meetId: currentChat.meetId,
          meetTitle: currentChat.meetTitle,
          meetType: currentChat.meetType,
          participantIds: latestParticipantIds, // Use latest data
          lastMessage: currentChat.lastMessage,
          lastMessageTime: currentChat.lastMessageTime,
          unreadCount: currentChat.unreadCount,
        );
        
        await _localDb.updateMeetChat(updatedChat);
        print('Refreshed participant data for chat $chatId - now has ${latestParticipantIds.length} participants');
        notifyListeners();
      }
    } catch (e) {
      print('Error refreshing chat participants: $e');
      // Don't rethrow - this is a background optimization
    }
  }

  // Helper method to get meet IDs where user is a participant
  Future<List<String>> _getUserMeetIds(String userId) async {
    final response = await _supabase
        .from('meet_participants')
        .select('meet_id')
        .eq('user_id', userId)
        .eq('status', 'active');
    
    return response.map<String>((participant) => participant['meet_id'] as String).toList();
  }

  // Helper method to get chat IDs where user is a participant  
  Future<List<String>> _getUserChatIds(String userId) async {
    final response = await _supabase
        .from('chat_participants')
        .select('chat_id')
        .eq('user_id', userId);
    
    return response.map<String>((participant) => participant['chat_id'] as String).toList();
  }

  @override
  void dispose() {
    // Close all streams
    for (final stream in _messageStreams.values) {
      stream.close();
    }
    _messageStreams.clear();
    
    // Close database
    _localDb.close();
    
    super.dispose();
  }
}

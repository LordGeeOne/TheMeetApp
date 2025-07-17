import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:the_meet_app/models/chat.dart';
import 'package:the_meet_app/services/service_locator.dart';

/// Manages chat message notifications
class ChatNotificationManager {
  static final ChatNotificationManager _instance = ChatNotificationManager._internal();
  factory ChatNotificationManager() => _instance;
  ChatNotificationManager._internal();

  final Map<String, StreamSubscription> _chatSubscriptions = {};
  final Map<String, List<Message>> _pendingMessages = {};
  final Map<String, Timer> _notificationTimers = {};
  
  bool _isInitialized = false;
  String? _currentChatId;
  
  /// Initialize the notification manager
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    try {
      // Ensure notification service is initialized
      await notificationService.initialize();
      _isInitialized = true;
      debugPrint('✅ ChatNotificationManager initialized');
    } catch (e) {
      debugPrint('❌ Failed to initialize ChatNotificationManager: $e');
    }
  }

  /// Set the currently active chat (to avoid notifications)
  void setCurrentChat(String? chatId) {
    _currentChatId = chatId;
    
    // Cancel any pending notifications for the current chat
    if (chatId != null) {
      _cancelPendingNotification(chatId);
    }
  }

  /// Start monitoring a chat for new messages
  Future<void> startMonitoringChat(String chatId, bool isDirectMessage) async {
    if (!_isInitialized) {
      await initialize();
    }
    
    // Don't monitor if already monitoring
    if (_chatSubscriptions.containsKey(chatId)) {
      return;
    }
    
    try {
      late Stream<List<Message>> messageStream;
      
      if (isDirectMessage) {
        messageStream = chatService.getDirectChatMessages(chatId);
      } else {
        messageStream = chatService.getChatMessages(chatId);
      }
      
      _chatSubscriptions[chatId] = messageStream.listen(
        (messages) => _handleNewMessages(chatId, messages, isDirectMessage),
        onError: (error) => debugPrint('❌ Error monitoring chat $chatId: $error'),
      );
      
      debugPrint('📱 Started monitoring chat: $chatId');
    } catch (e) {
      debugPrint('❌ Failed to start monitoring chat $chatId: $e');
    }
  }

  /// Stop monitoring a chat
  void stopMonitoringChat(String chatId) {
    _chatSubscriptions[chatId]?.cancel();
    _chatSubscriptions.remove(chatId);
    _cancelPendingNotification(chatId);
    _pendingMessages.remove(chatId);
    debugPrint('📱 Stopped monitoring chat: $chatId');
  }

  /// Stop monitoring all chats
  void stopMonitoringAll() {
    for (final subscription in _chatSubscriptions.values) {
      subscription.cancel();
    }
    _chatSubscriptions.clear();
    
    for (final timer in _notificationTimers.values) {
      timer.cancel();
    }
    _notificationTimers.clear();
    
    _pendingMessages.clear();
    debugPrint('📱 Stopped monitoring all chats');
  }

  /// Handle new messages from a chat stream
  void _handleNewMessages(String chatId, List<Message> messages, bool isDirectMessage) {
    // Skip if this is the currently active chat
    if (_currentChatId == chatId) {
      return;
    }
    
    // Find new messages (messages not in our pending list)
    final previousMessages = _pendingMessages[chatId] ?? [];
    final newMessages = messages.where((msg) => 
        !previousMessages.any((prev) => prev.id == msg.id)).toList();
    
    if (newMessages.isEmpty) {
      return;
    }
    
    // Update pending messages
    _pendingMessages[chatId] = messages;
    
    // Schedule notification with delay to group multiple messages
    _scheduleNotification(chatId, newMessages, isDirectMessage);
  }

  /// Schedule a notification with a small delay to group messages
  void _scheduleNotification(String chatId, List<Message> newMessages, bool isDirectMessage) {
    // Cancel any existing timer for this chat
    _cancelPendingNotification(chatId);
    
    // Schedule new notification
    _notificationTimers[chatId] = Timer(const Duration(seconds: 2), () async {
      await _showNotificationForMessages(chatId, newMessages, isDirectMessage);
      _notificationTimers.remove(chatId);
    });
  }

  /// Cancel pending notification for a chat
  void _cancelPendingNotification(String chatId) {
    _notificationTimers[chatId]?.cancel();
    _notificationTimers.remove(chatId);
  }

  /// Show notification for new messages
  Future<void> _showNotificationForMessages(String chatId, List<Message> messages, bool isDirectMessage) async {
    if (messages.isEmpty) return;
    
    try {
      // Get chat info if available
      Chat? chat;
      if (!isDirectMessage) {
        try {
          final user = authService.currentUser;
          if (user?.id != null) {
            final chats = await chatService.getMeetChats(user!.id);
            chat = chats.firstWhere((c) => c.id == chatId);
          }
        } catch (e) {
          debugPrint('⚠️ Could not get chat info for $chatId: $e');
        }
      }
      
      // Check if notifications are enabled
      final notificationsEnabled = await notificationService.areNotificationsEnabled();
      if (!notificationsEnabled) {
        debugPrint('🔕 Notifications are disabled');
        return;
      }
      
      // Show notification
      if (messages.length == 1) {
        await notificationService.showNewMessageNotification(
          message: messages.first,
          chat: chat,
          isDirectMessage: isDirectMessage,
        );
      } else {
        await notificationService.showGroupedMessageNotification(
          messages: messages,
          chat: chat,
          isDirectMessage: isDirectMessage,
          chatId: chatId,
        );
      }
    } catch (e) {
      debugPrint('❌ Failed to show notification for chat $chatId: $e');
    }
  }

  /// Start monitoring all active chats
  Future<void> startMonitoringAllChats() async {
    if (!_isInitialized) {
      await initialize();
    }
    
    try {
      final user = authService.currentUser;
      if (user?.id == null) {
        debugPrint('⚠️ Cannot monitor chats - no authenticated user');
        return;
      }
      
      // Monitor regular chats
      final chats = await chatService.getMeetChats(user!.id);
      for (final chat in chats) {
        await startMonitoringChat(chat.id, false);
      }
      
      // Monitor direct messages
      final directMessages = await chatService.getDirectMessages(user.id);
      for (final dm in directMessages) {
        await startMonitoringChat(dm.id, true);
      }
      
      debugPrint('📱 Started monitoring ${chats.length} chats and ${directMessages.length} direct messages');
    } catch (e) {
      debugPrint('❌ Failed to start monitoring all chats: $e');
    }
  }

  /// Clear all notifications for a chat
  Future<void> clearNotificationsForChat(String chatId, bool isDirectMessage) async {
    await notificationService.cancelChatNotification(chatId, isDirectMessage);
  }

  /// Clear all notifications
  Future<void> clearAllNotifications() async {
    await notificationService.cancelAllNotifications();
  }
}

/// Global instance
final chatNotificationManager = ChatNotificationManager();

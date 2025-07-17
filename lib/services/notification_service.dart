import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart' hide Message;
import 'package:the_meet_app/models/chat.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  late FlutterLocalNotificationsPlugin _notificationsPlugin;
  bool _notificationsInitialized = false;

  /// Initialize the notification service
  Future<void> initialize() async {
    if (_notificationsInitialized) return;
    
    try {
      _notificationsPlugin = FlutterLocalNotificationsPlugin();
      
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );
      
      await _notificationsPlugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );
      
      // Request permissions for iOS
      await _notificationsPlugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );
      
      _notificationsInitialized = true;
      debugPrint('✅ Chat notification system initialized');
    } catch (e) {
      debugPrint('❌ Failed to initialize chat notifications: $e');
    }
  }

  /// Handle notification tap
  void _onNotificationTapped(NotificationResponse response) {
    debugPrint('Notification tapped: ${response.payload}');
    // TODO: Navigate to specific chat based on payload
  }

  /// Show notification for new message
  Future<void> showNewMessageNotification({
    required Message message,
    required Chat? chat,
    required bool isDirectMessage,
  }) async {
    if (!_notificationsInitialized) {
      await initialize();
    }
    
    try {
      final channelId = isDirectMessage ? 'direct_messages' : 'meet_chats';
      final channelName = isDirectMessage ? 'Direct Messages' : 'Meet Chats';
      
      final title = isDirectMessage 
          ? message.senderName
          : '${message.senderName} • ${chat?.meetTitle ?? 'Meet Chat'}';
      
      final body = message.text;
      
      final androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: isDirectMessage 
            ? 'Notifications for direct messages'
            : 'Notifications for meet chat messages',
        importance: Importance.high,
        priority: Priority.high,
        ticker: 'New message',
        icon: '@mipmap/ic_launcher',
        color: const Color(0xFF3f51b5),
        enableVibration: true,
        playSound: true,
        styleInformation: BigTextStyleInformation(
          body,
          contentTitle: title,
          summaryText: isDirectMessage ? 'Direct Message' : 'Meet Chat',
        ),
      );
      
      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );
      
      final details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );
      
      await _notificationsPlugin.show(
        message.id.hashCode, // Use message ID hash as notification ID
        title,
        body,
        details,
        payload: '${isDirectMessage ? 'direct' : 'meet'}_${message.chatId}',
      );
      
      debugPrint('📩 Notification shown for message: ${message.text}');
    } catch (e) {
      debugPrint('❌ Failed to show message notification: $e');
    }
  }

  /// Show notification for multiple messages (grouped)
  Future<void> showGroupedMessageNotification({
    required List<Message> messages,
    required Chat? chat,
    required bool isDirectMessage,
    required String chatId,
  }) async {
    if (!_notificationsInitialized) {
      await initialize();
    }
    
    if (messages.isEmpty) return;
    
    try {
      final channelId = isDirectMessage ? 'direct_messages' : 'meet_chats';
      final channelName = isDirectMessage ? 'Direct Messages' : 'Meet Chats';
      
      final title = isDirectMessage 
          ? messages.first.senderName
          : chat?.meetTitle ?? 'Meet Chat';
      
      final messageCount = messages.length;
      final body = messageCount == 1 
          ? messages.first.text
          : '$messageCount new messages';
      
      // Create inbox style for multiple messages
      final inboxLines = messages.take(5).map((msg) => 
          '${msg.senderName}: ${msg.text}').toList();
      
      final androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: isDirectMessage 
            ? 'Notifications for direct messages'
            : 'Notifications for meet chat messages',
        importance: Importance.high,
        priority: Priority.high,
        ticker: 'New messages',
        icon: '@mipmap/ic_launcher',
        color: const Color(0xFF3f51b5),
        enableVibration: true,
        playSound: true,
        styleInformation: InboxStyleInformation(
          inboxLines,
          contentTitle: title,
          summaryText: messageCount > 1 ? '$messageCount new messages' : null,
        ),
      );
      
      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );
      
      final details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );
      
      await _notificationsPlugin.show(
        chatId.hashCode, // Use chat ID hash as notification ID
        title,
        body,
        details,
        payload: '${isDirectMessage ? 'direct' : 'meet'}_$chatId',
      );
      
      debugPrint('📩 Grouped notification shown for $messageCount messages');
    } catch (e) {
      debugPrint('❌ Failed to show grouped message notification: $e');
    }
  }

  /// Cancel notification for a specific chat
  Future<void> cancelChatNotification(String chatId, bool isDirectMessage) async {
    if (!_notificationsInitialized) return;
    
    try {
      await _notificationsPlugin.cancel(chatId.hashCode);
      debugPrint('🔕 Cancelled notification for chat: $chatId');
    } catch (e) {
      debugPrint('❌ Failed to cancel notification: $e');
    }
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    if (!_notificationsInitialized) return;
    
    try {
      await _notificationsPlugin.cancelAll();
      debugPrint('🔕 All notifications cancelled');
    } catch (e) {
      debugPrint('❌ Failed to cancel all notifications: $e');
    }
  }

  /// Check if notifications are enabled
  Future<bool> areNotificationsEnabled() async {
    if (!_notificationsInitialized) {
      await initialize();
    }
    
    try {
      final androidImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      
      if (androidImplementation != null) {
        return await androidImplementation.areNotificationsEnabled() ?? false;
      }
      
      return true; // Assume enabled for iOS
    } catch (e) {
      debugPrint('❌ Failed to check notification permissions: $e');
      return false;
    }
  }
}

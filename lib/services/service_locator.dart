library service_locator;

import 'package:the_meet_app/services/auth_service.dart';
import 'package:the_meet_app/services/database_service.dart';
import 'package:the_meet_app/services/chat_service.dart';
import 'package:the_meet_app/services/security_service.dart';
import 'package:the_meet_app/services/chat_cache_service.dart';
import 'package:the_meet_app/services/persistent_chat_service.dart';
import 'package:the_meet_app/services/notification_service.dart';
import 'package:the_meet_app/providers/config_provider.dart';

// Global accessors as getters
AuthService get authService => ServiceLocator.authService;
DatabaseService get databaseService => ServiceLocator.databaseService;
ChatService get chatService => ServiceLocator.chatService;
SecurityService get securityService => ServiceLocator.securityService;
PersistentChatStorage get chatCacheService => ServiceLocator.persistentChatStorage; // Backward compatibility
PersistentChatStorage get persistentChatStorage => ServiceLocator.persistentChatStorage;
PersistentChatService get persistentChatService => ServiceLocator.persistentChatService;
NotificationService get notificationService => ServiceLocator.notificationService;

/// Service Locator pattern implementation to manage and provide access to services
class ServiceLocator {
  static late AuthService authService;
  static late DatabaseService databaseService;
  static late ChatService chatService;
  static late SecurityService securityService;
  static late PersistentChatStorage persistentChatStorage;
  static late PersistentChatService persistentChatService;
  static late NotificationService notificationService;
  
  // Track initialization state
  static bool _isInitialized = false;
  
  /// Initialize all services with the provided config
  static Future<void> setup(ConfigProvider configProvider) async {
    try {
      print('ServiceLocator: Starting initialization...');
      
      // Initialize services in order of dependencies
      authService = AuthService(configProvider);
      print('ServiceLocator: AuthService initialized');
      
      databaseService = DatabaseService(configProvider);
      print('ServiceLocator: DatabaseService initialized');
      
      chatService = ChatService(configProvider);
      print('ServiceLocator: ChatService initialized');
      
      securityService = SecurityService(configProvider);
      print('ServiceLocator: SecurityService initialized');
      
      // Initialize persistent chat services (WhatsApp-style storage)
      persistentChatStorage = PersistentChatStorage();
      print('ServiceLocator: PersistentChatStorage created');
      
      await persistentChatStorage.initialize(); // Ensure database is ready
      print('ServiceLocator: PersistentChatStorage initialized successfully');
      
      persistentChatService = PersistentChatService(configProvider);
      print('ServiceLocator: PersistentChatService initialized');
      
      // Initialize notification service
      notificationService = NotificationService();
      await notificationService.initialize();
      print('ServiceLocator: NotificationService initialized');
      
      // Mark as initialized
      _isInitialized = true;
      
      print('ServiceLocator: All services initialized successfully with persistent storage');
    } catch (e) {
      print('ServiceLocator: Error during initialization: $e');
      _isInitialized = false;
      rethrow;
    }
  }

  /// Get a service by type
  static T get<T>() {
    try {
      if (T == AuthService) return authService as T;
      if (T == DatabaseService) return databaseService as T;
      if (T == ChatService) return chatService as T;
      if (T == SecurityService) return securityService as T;
      if (T == PersistentChatStorage) return persistentChatStorage as T;
      if (T == PersistentChatService) return persistentChatService as T;
      if (T == NotificationService) return notificationService as T;
      throw Exception('Service of type $T not found');
    } catch (e) {
      print('ServiceLocator: Error getting service $T: $e');
      if (e.toString().contains('LateInitializationError')) {
        throw Exception('ServiceLocator not initialized. Call ServiceLocator.setup() first.');
      }
      rethrow;
    }
  }

  /// Check if services are initialized
  static bool get isInitialized {
    return _isInitialized;
  }
  
  /// Reset initialization state (for testing)
  static void reset() {
    _isInitialized = false;
    print('ServiceLocator: Reset called');
  }
}

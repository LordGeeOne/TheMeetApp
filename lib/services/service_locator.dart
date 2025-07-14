library service_locator;

import 'package:the_meet_app/services/auth_service.dart';
import 'package:the_meet_app/services/database_service.dart';
import 'package:the_meet_app/services/chat_service.dart';
import 'package:the_meet_app/services/security_service.dart';
import 'package:the_meet_app/services/chat_cache_service.dart';
import 'package:the_meet_app/providers/config_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Global accessors as getters
AuthService get authService => ServiceLocator.authService;
DatabaseService get databaseService => ServiceLocator.databaseService;
ChatService get chatService => ServiceLocator.chatService;
SecurityService get securityService => ServiceLocator.securityService;
ChatCacheService get chatCacheService => ServiceLocator.chatCacheService;

/// Service Locator pattern implementation to manage and provide access to services
class ServiceLocator {
  static late AuthService authService;
  static late DatabaseService databaseService;
  static late ChatService chatService;
  static late SecurityService securityService;
  static late ChatCacheService chatCacheService;
  
  /// Initialize all services with the provided config
  static Future<void> setup(ConfigProvider configProvider) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Initialize services in order of dependencies
      authService = AuthService(configProvider);
      databaseService = DatabaseService(configProvider);
      chatService = ChatService(configProvider);
      securityService = SecurityService(configProvider);
      chatCacheService = ChatCacheService(prefs);
      
      print('ServiceLocator: All services initialized successfully');
    } catch (e) {
      print('ServiceLocator: Error during initialization: $e');
      rethrow;
    }
  }

  /// Get a service by type
  static T get<T>() {
    if (T == AuthService) return authService as T;
    if (T == DatabaseService) return databaseService as T;
    if (T == ChatService) return chatService as T;
    if (T == SecurityService) return securityService as T;
    if (T == ChatCacheService) return chatCacheService as T;
    throw Exception('Service of type $T not found');
  }
}

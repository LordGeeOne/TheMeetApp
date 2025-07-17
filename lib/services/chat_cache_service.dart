import 'package:the_meet_app/models/chat.dart';
import 'local_chat_database.dart';

/// Persistent Chat Storage Service (like WhatsApp/Instagram/Telegram)
/// Chats stay permanently on device with intelligent background sync
/// 
/// This replaces the old temporary cache with permanent local storage
/// using SQLite database for instant loading and offline access
class PersistentChatStorage {
  final LocalChatDatabase _localDb = LocalChatDatabase();
  bool _isInitialized = false;

  /// Initialize the storage (must be called before using)
  Future<void> initialize() async {
    if (_isInitialized) {
      print('PersistentChatStorage: Already initialized, skipping');
      return;
    }
    
    try {
      print('PersistentChatStorage: Starting initialization...');
      // Ensure database is ready
      await _localDb.database;
      print('PersistentChatStorage: Database connection established');
      _isInitialized = true;
      print('PersistentChatStorage: Initialized successfully');
    } catch (e) {
      print('PersistentChatStorage: Initialization error: $e');
      _isInitialized = false;
      rethrow;
    }
  }

  /// Ensure initialization before any operation
  Future<void> _ensureInitialized() async {
    if (!_isInitialized) {
      await initialize();
    }
  }

  // ===== PERMANENT STORAGE (LIKE WHATSAPP) =====

  /// Store meet chats permanently on device
  Future<void> storeMeetChats(List<Chat> chats) async {
    await _ensureInitialized();
    await _localDb.storeMeetChats(chats);
  }

  /// Store direct messages permanently on device  
  Future<void> storeDirectMessages(List<DirectMessage> messages) async {
    await _ensureInitialized();
    await _localDb.storeDirectMessages(messages);
  }

  /// Get stored meet chats (always available, even offline)
  Future<List<Chat>> getStoredMeetChats() async {
    await _ensureInitialized();
    return await _localDb.getStoredMeetChats();
  }

  /// Get stored direct messages (always available, even offline)
  Future<List<DirectMessage>> getStoredDirectMessages() async {
    await _ensureInitialized();
    return await _localDb.getStoredDirectMessages();
  }

  /// Update a specific chat (for real-time updates)
  Future<void> updateMeetChat(Chat chat) async {
    await _ensureInitialized();
    await _localDb.updateMeetChat(chat);
  }

  // ===== UTILITY METHODS =====

  /// Mark chat as read
  Future<void> markChatAsRead(String chatId, {bool isDirectMessage = false}) async {
    await _ensureInitialized();
    await _localDb.markChatAsRead(chatId, isDirectMessage: isDirectMessage);
  }

  /// Get total unread count across all chats
  Future<int> getTotalUnreadCount() async {
    await _ensureInitialized();
    return await _localDb.getTotalUnreadCount();
  }

  /// Delete a chat permanently
  Future<void> deleteChat(String chatId, {bool isDirectMessage = false}) async {
    await _ensureInitialized();
    await _localDb.deleteChat(chatId, isDirectMessage: isDirectMessage);
  }

  /// Clear all stored data (use for logout/reset)
  Future<void> clearAllData() async {
    await _ensureInitialized();
    await _localDb.clearAllData();
  }

  /// Get storage size in MB (for settings display)
  Future<double> getStorageSize() async {
    await _ensureInitialized();
    return await _localDb.getDatabaseSize();
  }

  /// Check if we have any stored chats (for initial setup)
  Future<bool> hasStoredData() async {
    await _ensureInitialized();
    final meetChats = await getStoredMeetChats();
    final directMessages = await getStoredDirectMessages();
    return meetChats.isNotEmpty || directMessages.isNotEmpty;
  }

  /// Force close database connection
  Future<void> close() async {
    await _ensureInitialized();
    await _localDb.close();
  }

  // ===== MIGRATION HELPERS (for compatibility) =====

  /// Legacy method names for backward compatibility
  @Deprecated('Use storeMeetChats instead - chats are now permanent')
  Future<void> cacheMeetChats(List<Chat> chats) async {
    await storeMeetChats(chats);
  }

  @Deprecated('Use storeDirectMessages instead - messages are now permanent')
  Future<void> cacheDirectMessages(List<DirectMessage> messages) async {
    await storeDirectMessages(messages);
  }

  @Deprecated('Use getStoredMeetChats instead - no more cache expiration')
  Future<List<Chat>?> getCachedMeetChats() async {
    return await getStoredMeetChats();
  }

  @Deprecated('Use getStoredDirectMessages instead - no more cache expiration')
  Future<List<DirectMessage>?> getCachedDirectMessages() async {
    return await getStoredDirectMessages();
  }

  @Deprecated('No longer needed - data is permanent')
  bool hasMeetChatsCache() {
    return true; // Always true since data is permanent
  }

  @Deprecated('No longer needed - data is permanent')
  bool hasDirectMessagesCache() {
    return true; // Always true since data is permanent  
  }

  @Deprecated('Use clearAllData instead')
  Future<void> clearMeetChatsCache() async {
    // Clear specific data if needed, or use clearAllData()
  }

  @Deprecated('Use clearAllData instead')
  Future<void> clearDirectMessagesCache() async {
    // Clear specific data if needed, or use clearAllData()
  }

  @Deprecated('Use clearAllData instead')
  Future<void> clearAllCache() async {
    await clearAllData();
  }

  @Deprecated('Use hasStoredData instead - no more cache expiration')
  Future<void> forceRefresh() async {
    // No-op since data is permanent and refreshed via sync
  }

  @Deprecated('No longer relevant - data is permanent')
  int getCacheAgeInMinutes() {
    return -1; // Not applicable for permanent storage
  }
}

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_meet_app/models/chat.dart';

class ChatCacheService {
  static const String _meetChatsCacheKey = 'cached_meet_chats';
  static const String _directMessagesCacheKey = 'cached_direct_messages';
  static const String _lastUpdateKey = 'chat_cache_last_update';
  
  // Cache duration - 5 minutes
  static const Duration cacheDuration = Duration(minutes: 5);
  
  final SharedPreferences _prefs;

  ChatCacheService(this._prefs);

  // Cache meet chats
  Future<void> cacheMeetChats(List<Chat> chats) async {
    final chatJsonList = chats.map((chat) => chat.toMap()).toList();
    await _prefs.setString(_meetChatsCacheKey, jsonEncode(chatJsonList));
    await _updateLastCacheTime();
  }

  // Cache direct messages
  Future<void> cacheDirectMessages(List<DirectMessage> messages) async {
    final messageJsonList = messages.map((dm) => dm.toMap()).toList();
    await _prefs.setString(_directMessagesCacheKey, jsonEncode(messageJsonList));
    await _updateLastCacheTime();
  }

  // Get cached meet chats
  List<Chat>? getCachedMeetChats() {
    if (!_isCacheValid()) return null;
    
    final cachedJson = _prefs.getString(_meetChatsCacheKey);
    if (cachedJson == null) return null;

    try {
      final List<dynamic> chatList = jsonDecode(cachedJson);
      return chatList.map((json) => Chat.fromMap(json)).toList();
    } catch (e) {
      print('Error reading cached meet chats: $e');
      clearMeetChatsCache();
      return null;
    }
  }

  // Get cached direct messages
  List<DirectMessage>? getCachedDirectMessages() {
    if (!_isCacheValid()) return null;
    
    final cachedJson = _prefs.getString(_directMessagesCacheKey);
    if (cachedJson == null) return null;

    try {
      final List<dynamic> messageList = jsonDecode(cachedJson);
      return messageList.map((json) => DirectMessage.fromSupabase(json)).toList();
    } catch (e) {
      print('Error reading cached direct messages: $e');
      clearDirectMessagesCache();
      return null;
    }
  }

  // Check if cache is valid (not expired)
  bool _isCacheValid() {
    final lastUpdate = _prefs.getInt(_lastUpdateKey);
    if (lastUpdate == null) return false;
    
    final lastUpdateTime = DateTime.fromMillisecondsSinceEpoch(lastUpdate);
    final now = DateTime.now();
    
    return now.difference(lastUpdateTime) < cacheDuration;
  }

  // Update the last cache time
  Future<void> _updateLastCacheTime() async {
    await _prefs.setInt(_lastUpdateKey, DateTime.now().millisecondsSinceEpoch);
  }

  // Check if meet chats cache exists and is valid
  bool hasMeetChatsCache() {
    return _isCacheValid() && _prefs.containsKey(_meetChatsCacheKey);
  }

  // Check if direct messages cache exists and is valid
  bool hasDirectMessagesCache() {
    return _isCacheValid() && _prefs.containsKey(_directMessagesCacheKey);
  }

  // Clear meet chats cache
  Future<void> clearMeetChatsCache() async {
    await _prefs.remove(_meetChatsCacheKey);
  }

  // Clear direct messages cache
  Future<void> clearDirectMessagesCache() async {
    await _prefs.remove(_directMessagesCacheKey);
  }

  // Clear all chat cache
  Future<void> clearAllCache() async {
    await _prefs.remove(_meetChatsCacheKey);
    await _prefs.remove(_directMessagesCacheKey);
    await _prefs.remove(_lastUpdateKey);
  }

  // Force refresh cache (clears cache to trigger fresh fetch)
  Future<void> forceRefresh() async {
    await clearAllCache();
  }

  // Get cache age in minutes
  int getCacheAgeInMinutes() {
    final lastUpdate = _prefs.getInt(_lastUpdateKey);
    if (lastUpdate == null) return -1;
    
    final lastUpdateTime = DateTime.fromMillisecondsSinceEpoch(lastUpdate);
    final now = DateTime.now();
    
    return now.difference(lastUpdateTime).inMinutes;
  }
}

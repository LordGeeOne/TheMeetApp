import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String content;
  final DateTime timestamp;
  final String? imageUrl;
  final bool isRead;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.timestamp,
    this.imageUrl,
    this.isRead = false,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> map, String id) {
    return ChatMessage(
      id: id,
      senderId: map['sender_id'] ?? '',
      senderName: map['sender_name'] ?? '',
      content: map['content'] ?? '',
      timestamp: DateTime.parse(map['timestamp'] ?? DateTime.now().toIso8601String()),
      imageUrl: map['image_url'],
      isRead: map['is_read'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sender_id': senderId,
      'sender_name': senderName,
      'content': content,
      'timestamp': timestamp.toIso8601String(),
      'image_url': imageUrl,
      'is_read': isRead,
    };
  }
}

class ChatProvider with ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  
  List<ChatMessage> _messages = [];
  final bool _isLoading = false;
  String? _currentChatId;

  List<ChatMessage> get messages => _messages;
  bool get isLoading => _isLoading;
  String? get currentChatId => _currentChatId;
  
  // Get current user ID
  String? get currentUserId => _supabase.auth.currentUser?.id;
  
  // Get or create a chat room between two users
  Future<String?> getChatRoomId(String otherUserId) async {
    if (currentUserId == null) return null;
    
    try {
      // Sort user IDs to ensure consistent chat room IDs
      final List<String> userIds = [currentUserId!, otherUserId];
      userIds.sort();
      
      // Check if chat room already exists
      final response = await _supabase
          .from('chat_rooms')
          .select()
          .contains('participants', userIds);
      
      if (response.isNotEmpty) {
        return response.first['id'];
      }
      
      // Create new chat room if none exists
      final newChatRoom = await _supabase
          .from('chat_rooms')
          .insert({
            'participants': userIds,
            'created_at': DateTime.now().toIso8601String(),
            'last_message': '',
            'last_message_timestamp': DateTime.now().toIso8601String(),
          })
          .select()
          .single();
      
      return newChatRoom['id'];
    } catch (e) {
      print('Error creating/getting chat room: $e');
      return null;
    }
  }
  
  // Clear current chat data when leaving a chat
  void clearCurrentChat() {
    _currentChatId = null;
    _messages = [];
    notifyListeners();
  }
}
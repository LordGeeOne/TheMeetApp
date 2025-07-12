// Chat models for the app - converted from Firebase to work without it

class Chat {
  final String id;
  final String meetId;
  final String meetTitle;
  final String meetType;
  final String lastMessage;
  final DateTime lastMessageTime;
  final int unreadCount;
  final List<String> participantIds;
  
  Chat({
    required this.id,
    required this.meetId,
    required this.meetTitle,
    required this.meetType,
    required this.lastMessage,
    required this.lastMessageTime,
    required this.unreadCount,
    required this.participantIds,
  });
  
  factory Chat.fromSupabase(Map<String, dynamic> data) {
    // Extract participant IDs from chat_participants join data if available
    List<String> participantIds = [];
    if (data['chat_participants'] is List) {
      participantIds = (data['chat_participants'] as List)
          .map((participant) => participant['user_id'].toString())
          .toList();
    } else if (data['participant_ids'] is List) {
      // Fallback for legacy data
      participantIds = List<String>.from(data['participant_ids']);
    }

    // Extract meet information from the meets join data if available
    String meetTitle = data['name'] ?? data['meet_title'] ?? '';
    String meetType = data['type'] ?? data['meet_type'] ?? '';
    
    if (data['meets'] is Map<String, dynamic>) {
      final meetData = data['meets'] as Map<String, dynamic>;
      meetTitle = meetData['title'] ?? meetTitle;
      meetType = meetData['type'] ?? meetType;
    }

    return Chat(
      id: data['id'] ?? '',
      meetId: data['meet_id'] ?? '',
      meetTitle: meetTitle,
      meetType: meetType,
      lastMessage: data['last_message'] ?? '',
      lastMessageTime: DateTime.parse(data['last_message_time'] ?? DateTime.now().toIso8601String()),
      unreadCount: data['unread_count'] ?? 0,
      participantIds: participantIds,
    );
  }

  // Add fromMap as alias for consistency
  factory Chat.fromMap(Map<String, dynamic> data) => Chat.fromSupabase(data);
  
  Map<String, dynamic> toMap() {
    return {
      'meet_id': meetId,
      'meet_title': meetTitle,
      'meet_type': meetType,
      'last_message': lastMessage,
      'last_message_time': lastMessageTime.toIso8601String(),
      'unread_count': unreadCount,
      'participant_ids': participantIds,
    };
  }
}

class DirectMessage {
  final String id;
  final String userId;
  final String userName;
  final String userPhoto;
  final String lastMessage;
  final DateTime lastMessageTime;
  final int unreadCount;
  final bool online;
  
  DirectMessage({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userPhoto,
    required this.lastMessage,
    required this.lastMessageTime,
    required this.unreadCount,
    required this.online,
  });
  
  factory DirectMessage.fromSupabase(Map<String, dynamic> data) {
    return DirectMessage(
      id: data['id'] ?? '',
      userId: data['user_id'] ?? '',
      userName: data['user_name'] ?? '',
      userPhoto: data['user_photo'] ?? '',
      lastMessage: data['last_message'] ?? '',
      lastMessageTime: DateTime.parse(data['last_message_time'] ?? DateTime.now().toIso8601String()),
      unreadCount: data['unread_count'] ?? 0,
      online: data['online'] ?? false,
    );
  }
  
  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'user_name': userName,
      'user_photo': userPhoto,
      'last_message': lastMessage,
      'last_message_time': lastMessageTime.toIso8601String(),
      'unread_count': unreadCount,
      'online': online,
    };
  }
}

class Message {
  final String id;
  final String chatId;
  final String senderId;
  final String senderName;
  final String senderPhoto;
  final String text;
  final DateTime timestamp;
  final bool isRead;
  
  Message({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.senderName,
    required this.senderPhoto,
    required this.text,
    required this.timestamp,
    required this.isRead,
  });
  
  factory Message.fromSupabase(Map<String, dynamic> data) {
    return Message(
      id: data['id'] ?? '',
      chatId: data['chat_id'] ?? '',
      senderId: data['sender_id'] ?? '',
      senderName: data['sender_name'] ?? '',
      senderPhoto: data['sender_photo'] ?? '',
      text: data['message'] ?? '', // Using 'message' field from database
      timestamp: DateTime.parse(data['created_at'] ?? DateTime.now().toIso8601String()), // Using 'created_at' field
      isRead: data['is_read'] ?? false,
    );
  }
  
  Map<String, dynamic> toMap() {
    return {
      'chat_id': chatId,
      'sender_id': senderId,
      'sender_name': senderName,
      'sender_photo': senderPhoto,
      'text': text,
      'timestamp': timestamp.toIso8601String(),
      'is_read': isRead,
    };
  }
}
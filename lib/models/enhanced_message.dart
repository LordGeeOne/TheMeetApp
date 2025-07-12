// Enhanced message model for modern chat features

enum MessageType {
  text,
  image,
  voice,
  video,
  location,
  file,
  system, // For notifications like "User joined", etc.
}

enum MessageStatus {
  sending,
  sent,
  delivered,
  read,
  failed,
}

class MessageReaction {
  final String emoji;
  final String userId;
  final String userName;
  final DateTime timestamp;

  MessageReaction({
    required this.emoji,
    required this.userId,
    required this.userName,
    required this.timestamp,
  });

  factory MessageReaction.fromMap(Map<String, dynamic> data) {
    return MessageReaction(
      emoji: data['emoji'] ?? '',
      userId: data['user_id'] ?? '',
      userName: data['user_name'] ?? '',
      timestamp: DateTime.parse(data['created_at'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'emoji': emoji,
      'user_id': userId,
      'user_name': userName,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}

class EnhancedMessage {
  final String id;
  final String chatId;
  final String senderId;
  final String senderName;
  final String? senderPhoto;
  final String content;
  final MessageType type;
  final MessageStatus status;
  final DateTime timestamp;
  final DateTime? editedAt;
  final String? replyToMessageId;
  final EnhancedMessage? replyToMessage;
  final List<MessageReaction> reactions;
  final Map<String, dynamic>? metadata; // For storing media URLs, file info, etc.
  final bool isDeleted;
  final String? deletedReason;

  EnhancedMessage({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.senderName,
    this.senderPhoto,
    required this.content,
    required this.type,
    required this.status,
    required this.timestamp,
    this.editedAt,
    this.replyToMessageId,
    this.replyToMessage,
    this.reactions = const [],
    this.metadata,
    this.isDeleted = false,
    this.deletedReason,
  });

  factory EnhancedMessage.fromMap(Map<String, dynamic> data) {
    // Parse reactions
    List<MessageReaction> reactions = [];
    if (data['reactions'] is List) {
      reactions = (data['reactions'] as List)
          .map((r) => MessageReaction.fromMap(r))
          .toList();
    }

    // Parse reply message if exists
    EnhancedMessage? replyToMessage;
    if (data['reply_to_message'] is Map<String, dynamic>) {
      replyToMessage = EnhancedMessage.fromMap(data['reply_to_message']);
    }

    return EnhancedMessage(
      id: data['id'] ?? '',
      chatId: data['chat_id'] ?? '',
      senderId: data['sender_id'] ?? '',
      senderName: data['sender_name'] ?? '',
      senderPhoto: data['sender_photo'],
      content: data['content'] ?? '',
      type: MessageType.values.firstWhere(
        (e) => e.name == (data['type'] ?? 'text'),
        orElse: () => MessageType.text,
      ),
      status: MessageStatus.values.firstWhere(
        (e) => e.name == (data['status'] ?? 'sent'),
        orElse: () => MessageStatus.sent,
      ),
      timestamp: DateTime.parse(data['message_timestamp'] ?? DateTime.now().toIso8601String()),
      editedAt: data['edited_at'] != null ? DateTime.parse(data['edited_at']) : null,
      replyToMessageId: data['reply_to_message_id'],
      replyToMessage: replyToMessage,
      reactions: reactions,
      metadata: data['metadata'],
      isDeleted: data['is_deleted'] ?? false,
      deletedReason: data['deleted_reason'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'chat_id': chatId,
      'sender_id': senderId,
      'sender_name': senderName,
      'sender_photo': senderPhoto,
      'content': content,
      'type': type.name,
      'status': status.name,
      'timestamp': timestamp.toIso8601String(),
      'edited_at': editedAt?.toIso8601String(),
      'reply_to_message_id': replyToMessageId,
      'reactions': reactions.map((r) => r.toMap()).toList(),
      'metadata': metadata,
      'is_deleted': isDeleted,
      'deleted_reason': deletedReason,
    };
  }

  // Helper methods
  bool get hasReactions => reactions.isNotEmpty;
  bool get isReply => replyToMessageId != null;
  bool get isEdited => editedAt != null;
  bool get canEdit => type == MessageType.text && !isDeleted;
  
  // Get reaction count for a specific emoji
  int getReactionCount(String emoji) {
    return reactions.where((r) => r.emoji == emoji).length;
  }
  
  // Check if current user has reacted with specific emoji
  bool hasUserReacted(String userId, String emoji) {
    return reactions.any((r) => r.userId == userId && r.emoji == emoji);
  }

  // Create a copy with updated fields
  EnhancedMessage copyWith({
    String? id,
    String? chatId,
    String? senderId,
    String? senderName,
    String? senderPhoto,
    String? content,
    MessageType? type,
    MessageStatus? status,
    DateTime? timestamp,
    DateTime? editedAt,
    String? replyToMessageId,
    EnhancedMessage? replyToMessage,
    List<MessageReaction>? reactions,
    Map<String, dynamic>? metadata,
    bool? isDeleted,
    String? deletedReason,
  }) {
    return EnhancedMessage(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      senderPhoto: senderPhoto ?? this.senderPhoto,
      content: content ?? this.content,
      type: type ?? this.type,
      status: status ?? this.status,
      timestamp: timestamp ?? this.timestamp,
      editedAt: editedAt ?? this.editedAt,
      replyToMessageId: replyToMessageId ?? this.replyToMessageId,
      replyToMessage: replyToMessage ?? this.replyToMessage,
      reactions: reactions ?? this.reactions,
      metadata: metadata ?? this.metadata,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedReason: deletedReason ?? this.deletedReason,
    );
  }
}

// Chat typing indicator model
class TypingIndicator {
  final String userId;
  final String userName;
  final String chatId;
  final DateTime startTime;

  TypingIndicator({
    required this.userId,
    required this.userName,
    required this.chatId,
    required this.startTime,
  });

  factory TypingIndicator.fromMap(Map<String, dynamic> data) {
    return TypingIndicator(
      userId: data['user_id'] ?? '',
      userName: data['user_name'] ?? '',
      chatId: data['chat_id'] ?? '',
      startTime: DateTime.parse(data['start_time'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'user_name': userName,
      'chat_id': chatId,
      'start_time': startTime.toIso8601String(),
    };
  }

  // Check if typing indicator is still valid (last 5 seconds)
  bool get isValid {
    return DateTime.now().difference(startTime).inSeconds < 5;
  }
}

// Enhanced chat model with modern features
class EnhancedChat {
  final String id;
  final String? meetId;
  final String title;
  final String? subtitle;
  final String? type;
  final String? photo;
  final EnhancedMessage? lastMessage;
  final DateTime lastActivity;
  final int unreadCount;
  final List<String> participantIds;
  final Map<String, dynamic>? settings;
  final bool isPinned;
  final bool isMuted;
  final bool isArchived;

  EnhancedChat({
    required this.id,
    this.meetId,
    required this.title,
    this.subtitle,
    this.type,
    this.photo,
    this.lastMessage,
    required this.lastActivity,
    this.unreadCount = 0,
    this.participantIds = const [],
    this.settings,
    this.isPinned = false,
    this.isMuted = false,
    this.isArchived = false,
  });

  factory EnhancedChat.fromMap(Map<String, dynamic> data) {
    // Parse last message if exists
    EnhancedMessage? lastMessage;
    if (data['last_message'] is Map<String, dynamic>) {
      lastMessage = EnhancedMessage.fromMap(data['last_message']);
    }

    // Parse participant IDs
    List<String> participantIds = [];
    if (data['participant_ids'] is List) {
      participantIds = List<String>.from(data['participant_ids']);
    }

    return EnhancedChat(
      id: data['id'] ?? '',
      meetId: data['meet_id'],
      title: data['title'] ?? '',
      subtitle: data['subtitle'],
      type: data['type'],
      photo: data['photo'],
      lastMessage: lastMessage,
      lastActivity: DateTime.parse(data['last_activity'] ?? DateTime.now().toIso8601String()),
      unreadCount: data['unread_count'] ?? 0,
      participantIds: participantIds,
      settings: data['settings'],
      isPinned: data['is_pinned'] ?? false,
      isMuted: data['is_muted'] ?? false,
      isArchived: data['is_archived'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'meet_id': meetId,
      'title': title,
      'subtitle': subtitle,
      'type': type,
      'photo': photo,
      'last_message': lastMessage?.toMap(),
      'last_activity': lastActivity.toIso8601String(),
      'unread_count': unreadCount,
      'participant_ids': participantIds,
      'settings': settings,
      'is_pinned': isPinned,
      'is_muted': isMuted,
      'is_archived': isArchived,
    };
  }

  // Helper methods
  bool get isDirectMessage => meetId == null;
  bool get isGroupChat => meetId != null;
  bool get hasUnreadMessages => unreadCount > 0;
  
  String get displayTitle {
    if (title.isNotEmpty) return title;
    if (isDirectMessage && participantIds.isNotEmpty) {
      return 'Direct Message';
    }
    return 'Chat';
  }

  String get displaySubtitle {
    if (subtitle?.isNotEmpty == true) return subtitle!;
    if (isGroupChat) {
      return '${participantIds.length} participants';
    }
    return 'Direct Message';
  }
}

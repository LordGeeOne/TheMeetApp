import 'package:flutter/material.dart';
import '../models/enhanced_message.dart';
import '../services/chat_service.dart';
import '../providers/auth_provider.dart';
import 'package:provider/provider.dart';

/// Production-ready enhanced message bubble that can replace your existing message bubble
/// Backward compatible - works with existing messages
class ProductionMessageBubble extends StatelessWidget {
  final EnhancedMessage message;
  final bool isCurrentUser;
  final ChatService chatService;
  final String chatId;
  final VoidCallback? onReactionTap;

  const ProductionMessageBubble({
    super.key,
    required this.message,
    required this.isCurrentUser,
    required this.chatService,
    required this.chatId,
    this.onReactionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
      child: Column(
        crossAxisAlignment:
            isCurrentUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          // Reply indicator if this is a reply
          if (message.replyToMessage != null) _buildReplyIndicator(context),
          
          // Main message bubble
          Row(
            mainAxisAlignment:
                isCurrentUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // User avatar for other users
              if (!isCurrentUser) _buildUserAvatar(),
              
              // Message bubble
              Flexible(
                child: GestureDetector(
                  onLongPress: () => _showMessageOptions(context),
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75,
                    ),
                    decoration: BoxDecoration(
                      color: isCurrentUser
                          ? Theme.of(context).primaryColor
                          : Colors.grey[300],
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Sender name for group chats (if not current user)
                        if (!isCurrentUser) _buildSenderName(),
                        
                        // Message content
                        _buildMessageContent(),
                        
                        // Message info (time, status)
                        _buildMessageInfo(context),
                      ],
                    ),
                  ),
                ),
              ),
              
              // Small spacing
              const SizedBox(width: 8),
            ],
          ),
          
          // Reactions display
          if (message.reactions.isNotEmpty) _buildReactions(context),
        ],
      ),
    );
  }

  Widget _buildReplyIndicator(BuildContext context) {
    final replyMessage = message.replyToMessage!;
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(
            color: Theme.of(context).primaryColor,
            width: 3,
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.reply,
            size: 16,
            color: Colors.grey[600],
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              '${replyMessage.senderName}: ${replyMessage.content}',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserAvatar() {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: CircleAvatar(
        radius: 16,
        backgroundColor: Colors.grey[400],
        backgroundImage: message.senderPhoto != null
            ? NetworkImage(message.senderPhoto!)
            : null,
        child: message.senderPhoto == null
            ? Text(
                message.senderName.isNotEmpty
                    ? message.senderName[0].toUpperCase()
                    : '?',
                style: const TextStyle(fontSize: 12, color: Colors.white),
              )
            : null,
      ),
    );
  }

  Widget _buildSenderName() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        message.senderName,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: isCurrentUser ? Colors.white70 : Colors.grey[700],
        ),
      ),
    );
  }

  Widget _buildMessageContent() {
    return Text(
      message.content,
      style: TextStyle(
        color: isCurrentUser ? Colors.white : Colors.black87,
        fontSize: 16,
      ),
    );
  }

  Widget _buildMessageInfo(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Message time
          Text(
            _formatTime(message.timestamp),
            style: TextStyle(
              fontSize: 11,
              color: isCurrentUser ? Colors.white70 : Colors.grey[600],
            ),
          ),
          
          // Message status for current user
          if (isCurrentUser) ...[
            const SizedBox(width: 4),
            _buildMessageStatus(context),
          ],
        ],
      ),
    );
  }

  Widget _buildMessageStatus(BuildContext context) {
    IconData icon;
    Color color = Colors.white70;
    
    switch (message.status) {
      case MessageStatus.sending:
        icon = Icons.schedule;
        color = Colors.orange;
        break;
      case MessageStatus.sent:
        icon = Icons.done;
        break;
      case MessageStatus.delivered:
        icon = Icons.done_all;
        break;
      case MessageStatus.read:
        icon = Icons.done_all;
        color = Colors.blue[300]!;
        break;
      case MessageStatus.failed:
        icon = Icons.error;
        color = Colors.red;
        break;
    }
    
    return Icon(icon, size: 12, color: color);
  }

  Widget _buildReactions(BuildContext context) {
    final reactionGroups = <String, List<MessageReaction>>{};
    for (final reaction in message.reactions) {
      reactionGroups.putIfAbsent(reaction.emoji, () => []).add(reaction);
    }
    
    return Container(
      margin: const EdgeInsets.only(top: 4),
      child: Wrap(
        children: reactionGroups.entries.map((entry) {
          final emoji = entry.key;
          final reactions = entry.value;
          final count = reactions.length;
          
          return GestureDetector(
            onTap: () => _handleReactionTap(context, emoji, reactions),
            child: Container(
              margin: const EdgeInsets.only(right: 4, top: 2),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: _userHasReacted(reactions) 
                    ? Theme.of(context).primaryColor.withOpacity(0.2)
                    : Colors.grey[200],
                borderRadius: BorderRadius.circular(12),
                border: _userHasReacted(reactions)
                    ? Border.all(color: Theme.of(context).primaryColor, width: 1)
                    : null,
              ),
              child: Text(
                '$emoji $count',
                style: TextStyle(
                  fontSize: 12,
                  color: _userHasReacted(reactions)
                      ? Theme.of(context).primaryColor
                      : Colors.grey[700],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  bool _userHasReacted(List<MessageReaction> reactions) {
    // You'll need to get current user ID from your auth provider
    // For now, return false - implement this based on your auth system
    return false;
  }

  void _handleReactionTap(BuildContext context, String emoji, List<MessageReaction> reactions) {
    // Toggle reaction logic
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final currentUserId = authProvider.user?.uid;
    
    if (currentUserId == null) return;
    
    final userReacted = reactions.any((r) => r.userId == currentUserId);
    
    if (userReacted) {
      // Remove reaction
      chatService.removeMessageReaction(
        messageId: message.id,
        emoji: emoji,
        userId: currentUserId,
      );
    } else {
      // Add reaction
      chatService.addMessageReaction(
        messageId: message.id,
        emoji: emoji,
        userId: currentUserId,
        userName: authProvider.user?.displayName ?? 'Unknown',
      );
    }
  }

  void _showMessageOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => ProductionReactionPicker(
        messageId: message.id,
        chatService: chatService,
        onReactionSelected: (emoji) {
          Navigator.pop(context);
          final authProvider = Provider.of<AuthProvider>(context, listen: false);
          final currentUserId = authProvider.user?.uid;
          
          if (currentUserId != null) {
            chatService.addMessageReaction(
              messageId: message.id,
              emoji: emoji,
              userId: currentUserId,
              userName: authProvider.user?.displayName ?? 'Unknown',
            );
          }
        },
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);
    
    if (difference.inMinutes < 1) {
      return 'Now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}';
    } else {
      return '${timestamp.day}/${timestamp.month}';
    }
  }
}

/// Production-ready reaction picker
class ProductionReactionPicker extends StatelessWidget {
  final String messageId;
  final ChatService chatService;
  final Function(String emoji) onReactionSelected;

  const ProductionReactionPicker({
    super.key,
    required this.messageId,
    required this.chatService,
    required this.onReactionSelected,
  });

  static const popularEmojis = ['❤️', '👍', '😂', '😮', '😢', '😡', '🔥', '👏'];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          
          // Title
          const Text(
            'React to message',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          // Emoji grid
          Wrap(
            children: popularEmojis.map((emoji) {
              return InkWell(
                onTap: () => onReactionSelected(emoji),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    emoji,
                    style: const TextStyle(fontSize: 28),
                  ),
                ),
              );
            }).toList(),
          ),
          
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

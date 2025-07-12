import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/enhanced_message.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';

class EnhancedMessageBubble extends StatefulWidget {
  final EnhancedMessage message;
  final bool isMe;
  final String currentUserId;
  final Function(String emoji) onReactionTap;
  final Function() onReply;
  final Function() onEdit;
  final Function() onDelete;
  final Function() onCopy;
  final VoidCallback? onTap;

  const EnhancedMessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    required this.currentUserId,
    required this.onReactionTap,
    required this.onReply,
    required this.onEdit,
    required this.onDelete,
    required this.onCopy,
    this.onTap,
  });

  @override
  State<EnhancedMessageBubble> createState() => _EnhancedMessageBubbleState();
}

class _EnhancedMessageBubbleState extends State<EnhancedMessageBubble>
    with TickerProviderStateMixin {
  bool _showReactions = false;
  late AnimationController _reactionController;
  late Animation<double> _reactionAnimation;

  @override
  void initState() {
    super.initState();
    _reactionController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _reactionAnimation = CurvedAnimation(
      parent: _reactionController,
      curve: Curves.elasticOut,
    );
  }

  @override
  void dispose() {
    _reactionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onLongPress: _showMessageOptions,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
        child: Column(
          crossAxisAlignment: widget.isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            // Reply indicator
            if (widget.message.isReply && widget.message.replyToMessage != null)
              _buildReplyIndicator(),
            
            // Main message bubble
            Row(
              mainAxisAlignment: widget.isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (!widget.isMe) ...[
                  _buildAvatarPlaceholder(),
                  const SizedBox(width: 8),
                ],
                
                Flexible(
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75,
                    ),
                    child: Stack(
                      children: [
                        // Message content
                        _buildMessageContent(),
                        
                        // Reactions overlay
                        if (widget.message.hasReactions)
                          _buildReactionsOverlay(),
                      ],
                    ),
                  ),
                ),
                
                if (widget.isMe) ...[
                  const SizedBox(width: 8),
                  _buildMessageStatus(),
                ],
              ],
            ),
            
            // Quick reactions panel
            if (_showReactions)
              AnimatedBuilder(
                animation: _reactionAnimation,
                child: _buildQuickReactions(),
                builder: (context, child) {
                  return Transform.scale(
                    scale: _reactionAnimation.value,
                    child: Opacity(
                      opacity: _reactionAnimation.value,
                      child: child,
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildReplyIndicator() {
    final replyMessage = widget.message.replyToMessage!;
    return Container(
      margin: EdgeInsets.only(
        bottom: 4,
        left: widget.isMe ? 50 : 40,
        right: widget.isMe ? 0 : 50,
      ),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(
            color: Theme.of(context).colorScheme.secondary,
            width: 3,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            replyMessage.senderName,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.secondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _getReplyPreview(replyMessage),
            style: const TextStyle(fontSize: 12, color: Colors.grey),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarPlaceholder() {
    return CircleAvatar(
      radius: 16,
      backgroundColor: Colors.grey[300],
      backgroundImage: widget.message.senderPhoto != null
          ? CachedNetworkImageProvider(widget.message.senderPhoto!)
          : null,
      child: widget.message.senderPhoto == null
          ? Text(
              widget.message.senderName.isNotEmpty
                  ? widget.message.senderName[0].toUpperCase()
                  : '?',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            )
          : null,
    );
  }

  Widget _buildMessageContent() {
    return Container(
      margin: EdgeInsets.only(bottom: widget.message.hasReactions ? 12 : 0),
      decoration: BoxDecoration(
        color: _getMessageBackgroundColor(),
        borderRadius: _getMessageBorderRadius(),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: _getMessageBorderRadius(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sender name (for group chats, non-self messages)
            if (!widget.isMe && widget.message.chatId.contains('meet'))
              Container(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text(
                  widget.message.senderName,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: _getSenderNameColor(),
                  ),
                ),
              ),
            
            // Message content based on type
            _buildMessageTypeContent(),
            
            // Message footer (time, edited indicator)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _formatMessageTime(widget.message.timestamp),
                    style: TextStyle(
                      fontSize: 10,
                      color: widget.isMe ? Colors.white70 : Colors.grey[500],
                    ),
                  ),
                  if (widget.message.isEdited) ...[
                    const SizedBox(width: 4),
                    Text(
                      'edited',
                      style: TextStyle(
                        fontSize: 10,
                        fontStyle: FontStyle.italic,
                        color: widget.isMe ? Colors.white70 : Colors.grey[500],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageTypeContent() {
    if (widget.message.isDeleted) {
      return Container(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.delete_outline,
              size: 16,
              color: Colors.grey[500],
            ),
            const SizedBox(width: 8),
            Text(
              'This message was deleted',
              style: TextStyle(
                fontStyle: FontStyle.italic,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      );
    }

    switch (widget.message.type) {
      case MessageType.text:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            widget.message.content,
            style: TextStyle(
              color: widget.isMe ? Colors.white : Colors.black87,
              fontSize: 16,
            ),
          ),
        );
      
      case MessageType.image:
        return _buildImageMessage();
      
      case MessageType.voice:
        return _buildVoiceMessage();
      
      case MessageType.video:
        return _buildVideoMessage();
      
      case MessageType.location:
        return _buildLocationMessage();
      
      case MessageType.file:
        return _buildFileMessage();
      
      case MessageType.system:
        return _buildSystemMessage();
    }
  }

  Widget _buildImageMessage() {
    final mediaUrl = widget.message.metadata?['media_url'] as String?;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (mediaUrl != null)
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            child: CachedNetworkImage(
              imageUrl: mediaUrl,
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                height: 200,
                color: Colors.grey[300],
                child: const Center(
                  child: CircularProgressIndicator(),
                ),
              ),
              errorWidget: (context, url, error) => Container(
                height: 200,
                color: Colors.grey[300],
                child: const Icon(Icons.error),
              ),
            ),
          ),
        
        if (widget.message.content.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              widget.message.content,
              style: TextStyle(
                color: widget.isMe ? Colors.white : Colors.black87,
                fontSize: 16,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildVoiceMessage() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.play_arrow,
            color: widget.isMe ? Colors.white : Theme.of(context).colorScheme.secondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 2,
              decoration: BoxDecoration(
                color: widget.isMe ? Colors.white30 : Colors.grey[300],
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '0:${widget.message.metadata?['duration'] ?? '15'}',
            style: TextStyle(
              fontSize: 12,
              color: widget.isMe ? Colors.white70 : Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoMessage() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.play_circle_filled,
            color: widget.isMe ? Colors.white : Theme.of(context).colorScheme.secondary,
            size: 24,
          ),
          const SizedBox(width: 8),
          Text(
            'Video',
            style: TextStyle(
              color: widget.isMe ? Colors.white : Colors.black87,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationMessage() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.location_on,
            color: widget.isMe ? Colors.white : Theme.of(context).colorScheme.secondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.message.content.isNotEmpty 
                  ? widget.message.content
                  : 'Location shared',
              style: TextStyle(
                color: widget.isMe ? Colors.white : Colors.black87,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileMessage() {
    final fileName = widget.message.metadata?['file_name'] as String? ?? 'File';
    final fileSize = widget.message.metadata?['file_size'] as String? ?? '';
    
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.attach_file,
            color: widget.isMe ? Colors.white : Theme.of(context).colorScheme.secondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  style: TextStyle(
                    color: widget.isMe ? Colors.white : Colors.black87,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (fileSize.isNotEmpty)
                  Text(
                    fileSize,
                    style: TextStyle(
                      fontSize: 12,
                      color: widget.isMe ? Colors.white70 : Colors.grey[500],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSystemMessage() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Text(
        widget.message.content,
        style: TextStyle(
          color: Colors.grey[600],
          fontSize: 14,
          fontStyle: FontStyle.italic,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildReactionsOverlay() {
    final reactions = <String, int>{};
    for (final reaction in widget.message.reactions) {
      reactions[reaction.emoji] = (reactions[reaction.emoji] ?? 0) + 1;
    }

    return Positioned(
      bottom: -6,
      right: widget.isMe ? 16 : null,
      left: widget.isMe ? null : 16,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[300]!),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: reactions.entries.map((entry) {
            final hasUserReacted = widget.message.hasUserReacted(
              widget.currentUserId,
              entry.key,
            );
            
            return GestureDetector(
              onTap: () => widget.onReactionTap(entry.key),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: hasUserReacted ? Colors.blue[50] : null,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(entry.key, style: const TextStyle(fontSize: 14)),
                    if (entry.value > 1) ...[
                      const SizedBox(width: 2),
                      Text(
                        '${entry.value}',
                        style: TextStyle(
                          fontSize: 10,
                          color: hasUserReacted ? Colors.blue : Colors.grey,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildQuickReactions() {
    const quickEmojis = ['👍', '❤️', '😂', '😮', '😢', '😡'];
    
    return Container(
      margin: EdgeInsets.only(
        top: 8,
        left: widget.isMe ? 50 : 40,
        right: widget.isMe ? 0 : 50,
      ),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: quickEmojis.map((emoji) {
          final hasReacted = widget.message.hasUserReacted(widget.currentUserId, emoji);
          
          return GestureDetector(
            onTap: () {
              widget.onReactionTap(emoji);
              _hideReactions();
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: hasReacted ? Colors.blue[50] : null,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(emoji, style: const TextStyle(fontSize: 20)),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMessageStatus() {
    IconData icon;
    Color color = Colors.grey;
    
    switch (widget.message.status) {
      case MessageStatus.sending:
        icon = Icons.access_time;
        color = Colors.grey;
        break;
      case MessageStatus.sent:
        icon = Icons.check;
        color = Colors.grey;
        break;
      case MessageStatus.delivered:
        icon = Icons.done_all;
        color = Colors.grey;
        break;
      case MessageStatus.read:
        icon = Icons.done_all;
        color = Colors.blue;
        break;
      case MessageStatus.failed:
        icon = Icons.error_outline;
        color = Colors.red;
        break;
    }
    
    return Icon(icon, size: 16, color: color);
  }

  Color _getMessageBackgroundColor() {
    if (widget.message.type == MessageType.system) {
      return Colors.grey[100]!;
    }
    
    return widget.isMe 
        ? Theme.of(context).colorScheme.secondary
        : (Theme.of(context).brightness == Brightness.dark 
            ? Colors.grey[700]! 
            : Colors.white);
  }

  BorderRadius _getMessageBorderRadius() {
    const radius = 18.0;
    
    if (widget.message.type == MessageType.system) {
      return BorderRadius.circular(radius);
    }
    
    return BorderRadius.only(
      topLeft: const Radius.circular(radius),
      topRight: const Radius.circular(radius),
      bottomLeft: Radius.circular(widget.isMe ? radius : 4),
      bottomRight: Radius.circular(widget.isMe ? 4 : radius),
    );
  }

  Color _getSenderNameColor() {
    // Generate a consistent color based on sender name
    final hash = widget.message.senderName.hashCode;
    final colors = [
      Colors.red[600]!,
      Colors.blue[600]!,
      Colors.green[600]!,
      Colors.orange[600]!,
      Colors.purple[600]!,
      Colors.teal[600]!,
    ];
    return colors[hash.abs() % colors.length];
  }

  String _getReplyPreview(EnhancedMessage message) {
    switch (message.type) {
      case MessageType.text:
        return message.content;
      case MessageType.image:
        return '📷 Photo';
      case MessageType.voice:
        return '🎵 Voice message';
      case MessageType.video:
        return '🎬 Video';
      case MessageType.location:
        return '📍 Location';
      case MessageType.file:
        return '📎 File';
      case MessageType.system:
        return message.content;
    }
  }

  String _formatMessageTime(DateTime time) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(time.year, time.month, time.day);
    
    if (messageDate == today) {
      return DateFormat('h:mm a').format(time);
    } else if (messageDate == today.subtract(const Duration(days: 1))) {
      return 'Yesterday ${DateFormat('h:mm a').format(time)}';
    } else {
      return DateFormat('MMM d, h:mm a').format(time);
    }
  }

  void _showMessageOptions() {
    setState(() {
      _showReactions = true;
    });
    _reactionController.forward();
    
    showModalBottomSheet(
      context: context,
      builder: (context) => _buildMessageOptionsSheet(),
    ).then((_) => _hideReactions());
  }

  void _hideReactions() {
    _reactionController.reverse().then((_) {
      if (mounted) {
        setState(() {
          _showReactions = false;
        });
      }
    });
  }

  Widget _buildMessageOptionsSheet() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.reply),
            title: const Text('Reply'),
            onTap: () {
              Navigator.pop(context);
              widget.onReply();
            },
          ),
          ListTile(
            leading: const Icon(Icons.copy),
            title: const Text('Copy'),
            onTap: () {
              Navigator.pop(context);
              widget.onCopy();
            },
          ),
          if (widget.isMe && widget.message.canEdit)
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edit'),
              onTap: () {
                Navigator.pop(context);
                widget.onEdit();
              },
            ),
          if (widget.isMe)
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Delete'),
              onTap: () {
                Navigator.pop(context);
                widget.onDelete();
              },
            ),
        ],
      ),
    );
  }
}

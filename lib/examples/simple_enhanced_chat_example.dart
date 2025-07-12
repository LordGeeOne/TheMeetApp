import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/models/enhanced_message.dart';

/// Simple integration example showing how to add enhanced features to your existing chat
/// This demonstrates using the new database features without requiring the full enhanced UI
class SimpleEnhancedChatExample extends StatefulWidget {
  final String chatId;
  final String chatTitle;

  const SimpleEnhancedChatExample({
    super.key,
    required this.chatId,
    required this.chatTitle,
  });

  @override
  State<SimpleEnhancedChatExample> createState() => _SimpleEnhancedChatExampleState();
}

class _SimpleEnhancedChatExampleState extends State<SimpleEnhancedChatExample> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final SupabaseClient _supabase = Supabase.instance.client;
  
  List<EnhancedMessage> _messages = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  Future<void> _loadMessages() async {
    try {
      // Use the new enhanced database function
      final response = await _supabase.rpc(
        'get_enhanced_messages', 
        params: {'chat_id_param': widget.chatId}
      );
      
      setState(() {
        _messages = (response as List)
            .map((data) => EnhancedMessage.fromMap(data))
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading enhanced messages: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final currentUser = authProvider.user;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.chatTitle),
            const Text(
              'Enhanced Features Active',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadMessages,
          ),
        ],
      ),
      body: Column(
        children: [
          // Messages list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      final isMe = message.senderId == (currentUser?.uid ?? '');

                      return _buildEnhancedMessageBubble(message, isMe);
                    },
                  ),
          ),

          // Simple input with reactions
          _buildEnhancedInput(currentUser),
        ],
      ),
    );
  }

  Widget _buildEnhancedMessageBubble(EnhancedMessage message, bool isMe) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          // Reply indicator (if this is a reply)
          if (message.replyToMessage != null)
            Container(
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Replying to: ${message.replyToMessage!.content}',
                style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
              ),
            ),

          // Message bubble
          Row(
            mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              if (!isMe) ...[
                CircleAvatar(
                  radius: 16,
                  backgroundImage: message.senderPhoto?.isNotEmpty == true
                      ? NetworkImage(message.senderPhoto!)
                      : null,
                  child: message.senderPhoto?.isEmpty != false
                      ? Text(message.senderName.isNotEmpty ? message.senderName[0] : '?')
                      : null,
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isMe ? Colors.blue : Colors.grey[300],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!isMe)
                        Text(
                          message.senderName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isMe ? Colors.white70 : Colors.black54,
                          ),
                        ),
                      Text(
                        message.content,
                        style: TextStyle(
                          color: isMe ? Colors.white : Colors.black,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatTime(message.timestamp),
                            style: TextStyle(
                              fontSize: 10,
                              color: isMe ? Colors.white70 : Colors.black54,
                            ),
                          ),
                          if (isMe) ...[
                            const SizedBox(width: 4),
                            Icon(
                              _getStatusIcon(message.status),
                              size: 12,
                              color: Colors.white70,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Reactions display
          if (message.reactions.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 4),
              child: Wrap(
                children: _buildReactionChips(message),
              ),
            ),

          // Action buttons (reply, react)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton.icon(
                onPressed: () => _showReactionPicker(message),
                icon: const Icon(Icons.emoji_emotions, size: 16),
                label: const Text('React', style: TextStyle(fontSize: 12)),
              ),
              TextButton.icon(
                onPressed: () => _replyToMessage(message),
                icon: const Icon(Icons.reply, size: 16),
                label: const Text('Reply', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildReactionChips(EnhancedMessage message) {
    final reactionGroups = <String, List<MessageReaction>>{};
    
    // Group reactions by emoji
    for (final reaction in message.reactions) {
      reactionGroups.putIfAbsent(reaction.emoji, () => []).add(reaction);
    }

    return reactionGroups.entries.map((entry) {
      final emoji = entry.key;
      final reactions = entry.value;
      
      return Container(
        margin: const EdgeInsets.only(right: 4, bottom: 2),
        child: Chip(
          label: Text('$emoji ${reactions.length}'),
          onDeleted: () => _removeReaction(message.id, emoji),
          deleteIcon: const Icon(Icons.close, size: 16),
        ),
      );
    }).toList();
  }

  Widget _buildEnhancedInput(dynamic currentUser) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        border: Border(top: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: const InputDecoration(
                hintText: 'Type a message...',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () => _sendMessage(currentUser),
            icon: const Icon(Icons.send),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);
    
    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  IconData _getStatusIcon(MessageStatus status) {
    switch (status) {
      case MessageStatus.sending:
        return Icons.schedule;
      case MessageStatus.sent:
        return Icons.done;
      case MessageStatus.delivered:
        return Icons.done_all;
      case MessageStatus.read:
        return Icons.done_all;
      case MessageStatus.failed:
        return Icons.error;
    }
  }

  Future<void> _sendMessage(dynamic currentUser) async {
    final message = _messageController.text.trim();
    if (message.isEmpty || currentUser == null) return;

    _messageController.clear();

    try {
      await _supabase.from('messages').insert({
        'chat_id': widget.chatId,
        'sender_id': currentUser.uid,
        'sender_name': currentUser.displayName ?? 'Anonymous',
        'message': message,
        'type': 'text',
        'status': 'sent',
      });

      // Reload messages to show the new one
      await _loadMessages();
      
      // Scroll to bottom
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send message: $e')),
      );
    }
  }

  void _showReactionPicker(EnhancedMessage message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('React to message'),
        content: Wrap(
          children: ['❤️', '👍', '😂', '😮', '😢', '😡'].map((emoji) {
            return InkWell(
              onTap: () {
                Navigator.pop(context);
                _addReaction(message.id, emoji);
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                child: Text(emoji, style: const TextStyle(fontSize: 24)),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _addReaction(String messageId, String emoji) async {
    try {
      final currentUser = Provider.of<AuthProvider>(context, listen: false).user;
      if (currentUser == null) return;

      await _supabase.from('message_reactions').insert({
        'message_id': messageId,
        'user_id': currentUser.uid,
        'user_name': currentUser.displayName,
        'emoji': emoji,
      });

      await _loadMessages(); // Reload to show new reaction
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to add reaction: $e')),
      );
    }
  }

  Future<void> _removeReaction(String messageId, String emoji) async {
    try {
      final currentUser = Provider.of<AuthProvider>(context, listen: false).user;
      if (currentUser == null) return;

      await _supabase
          .from('message_reactions')
          .delete()
          .eq('message_id', messageId)
          .eq('user_id', currentUser.uid)
          .eq('emoji', emoji);

      await _loadMessages(); // Reload to show removed reaction
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to remove reaction: $e')),
      );
    }
  }

  void _replyToMessage(EnhancedMessage message) {
    // For now, just show that this feature is available
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Reply feature - would reply to: "${message.content}"'),
        action: SnackBarAction(
          label: 'OK',
          onPressed: () {},
        ),
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}

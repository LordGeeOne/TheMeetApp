import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:intl/intl.dart';
import 'package:the_meet_app/services/service_locator.dart';
import 'package:the_meet_app/models/chat.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';

// Unified chat screen for both meet chats and direct messages
class ChatDetailScreen extends StatefulWidget {
  final String chatId;
  final Chat? chat; // For meet chats
  final DirectMessage? directMessage; // For direct messages
  final bool isDirectMessage;

  const ChatDetailScreen({
    super.key,
    required this.chatId,
    this.chat,
    this.directMessage,
    this.isDirectMessage = false,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Message> _messages = [];
  final Map<String, List<Map<String, dynamic>>> _messageReactions = {}; // Store reactions for each message
  bool _isLoading = true;
  late StreamSubscription<List<Message>> _messagesSubscription;

  @override
  void initState() {
    super.initState();
    // Mark this chat as read
    _markChatAsRead();

    // Subscribe to message updates via stream based on chat type
    if (widget.isDirectMessage) {
      _messagesSubscription = chatService.getDirectChatMessages(widget.chatId).listen((messages) {
        if (mounted) {
          setState(() {
            _messages = messages;
            _isLoading = false;
          });

          // Load reactions for all messages
          _loadReactionsForMessages();

          // Scroll to bottom on new messages
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_scrollController.hasClients) {
              _scrollController.animateTo(
                _scrollController.position.maxScrollExtent,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              );
            }
          });
        }
      });
    } else {
      _messagesSubscription = chatService.getChatMessages(widget.chatId).listen((messages) {
        if (mounted) {
          setState(() {
            _messages = messages;
            _isLoading = false;
          });
          
          // Load reactions for all messages
          _loadReactionsForMessages();

          // Scroll to bottom on new messages
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_scrollController.hasClients) {
              _scrollController.animateTo(
                _scrollController.position.maxScrollExtent,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              );
            }
          });
        }
      });
    }
  }

  Future<void> _markChatAsRead() async {
    try {
      // Only attempt to mark as read if the chat ID is not empty
      if (widget.chatId.isEmpty) {
        print('Chat ID is empty, cannot mark as read');
        return;
      }
      
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.uid ?? 'demo-user-1';
      
      if (widget.isDirectMessage) {
        await chatService.markDirectChatAsRead(widget.chatId, userId);
      } else {
        await chatService.markChatAsRead(widget.chatId, userId);
      }
    } catch (e) {
      print('Error marking chat as read: $e');
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _messagesSubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    
    // Determine if this is a direct message or meet chat
    final isDirectMessage = widget.isDirectMessage;
    final chatTitle = isDirectMessage 
        ? widget.directMessage?.userName ?? 'Direct Message'
        : widget.chat?.meetTitle ?? 'Meet Chat';
    final chatSubtitle = isDirectMessage
        ? 'Direct Message'
        : '${widget.chat?.participantIds.length ?? 0} participants';
    
    // Determine color based on chat type for better theming
    IconData typeIcon = isDirectMessage ? Icons.person : Icons.group;
    Color typeColor = Colors.blueGrey;
    
    if (!isDirectMessage && widget.chat != null) {
      switch (widget.chat!.meetType.toLowerCase()) {
        case 'coffee':
          typeIcon = Icons.coffee;
          typeColor = Colors.brown;
          break;
        case 'study':
          typeIcon = Icons.school;
          typeColor = Colors.indigo;
          break;
        case 'meal':
          typeIcon = Icons.restaurant;
          typeColor = Colors.orange;
          break;
        case 'activity':
          typeIcon = Icons.sports_basketball;
          typeColor = Colors.green;
          break;
      }
    }
    
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              chatTitle,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              chatSubtitle,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          if (!isDirectMessage && widget.chat != null)
            IconButton(
              icon: Icon(typeIcon, color: typeColor),
              onPressed: () {
                // Navigate to meet details
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MeetDetailScreen(meetId: widget.chat!.meetId),
                  ),
                );
              },
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Container(
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark 
                    ? Colors.grey[900] 
                    : Colors.grey[50],
              ),
              child: Column(
                children: [
                  // Messages list
                  Expanded(
                    child: ListView.builder(
                      controller: _scrollController,
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final message = _messages[index];
                        final authProvider = Provider.of<AuthProvider>(context, listen: false);
                        final isMe = message.senderId == (authProvider.user?.uid ?? 'demo-user-1');
                        
                        return Container(
                          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                          child: _buildMessageBubble(message, isMe, themeProvider),
                        );
                      },
                    ),
                  ),
                  
                  // Message input
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark 
                          ? Colors.grey[800] 
                          : Colors.white,
                      border: Border(
                        top: BorderSide(color: Colors.grey[300]!),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            decoration: InputDecoration(
                              hintText: 'Type a message...',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide.none,
                              ),
                              filled: true,
                              fillColor: Theme.of(context).brightness == Brightness.dark 
                                  ? Colors.grey[700] 
                                  : Colors.grey[100],
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                            onSubmitted: (_) => _sendMessage(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        CircleAvatar(
                          backgroundColor: Theme.of(context).colorScheme.secondary,
                          child: IconButton(
                            icon: const Icon(Icons.send, color: Colors.white),
                            onPressed: _sendMessage,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildMessageBubble(Message message, bool isMe, ThemeProvider themeProvider) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (isMe) const SizedBox(width: 24),
              
              GestureDetector(
                onLongPress: () => _showReactionPicker(message),
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.75,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isMe 
                        ? Theme.of(context).colorScheme.secondary
                        : (Theme.of(context).brightness == Brightness.dark 
                            ? Colors.grey[700] 
                            : Colors.white),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
                    ],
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
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        message.text,
                        style: TextStyle(
                          color: isMe 
                              ? Colors.white 
                              : (Theme.of(context).brightness == Brightness.dark 
                                  ? Colors.white 
                                  : Colors.black87),
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatMessageTime(message.timestamp),
                        style: TextStyle(
                          fontSize: 10,
                          color: isMe 
                              ? Colors.white70 
                              : Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              if (!isMe) const SizedBox(width: 24),
            ],
          ),
          
          // Display reactions if any exist
          _buildReactionsDisplay(message),
        ],
      ),
    );
  }

  // Build reactions display widget
  Widget _buildReactionsDisplay(Message message) {
    final reactions = _messageReactions[message.id] ?? [];
    if (reactions.isEmpty) return const SizedBox.shrink();
    
    // Group reactions by emoji
    final Map<String, List<Map<String, dynamic>>> reactionGroups = {};
    for (final reaction in reactions) {
      final emoji = reaction['emoji'] ?? '';
      reactionGroups.putIfAbsent(emoji, () => []).add(reaction);
    }
    
    return Container(
      margin: const EdgeInsets.only(top: 4),
      child: Wrap(
        children: reactionGroups.entries.map((entry) {
          final emoji = entry.key;
          final reactionList = entry.value;
          final count = reactionList.length;
          
          return GestureDetector(
            onTap: () => _toggleReaction(message, emoji, reactionList),
            child: Container(
              margin: const EdgeInsets.only(right: 4, top: 2),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: _userHasReacted(reactionList) 
                    ? Theme.of(context).primaryColor.withOpacity(0.2)
                    : Colors.grey[200],
                borderRadius: BorderRadius.circular(12),
                border: _userHasReacted(reactionList)
                    ? Border.all(color: Theme.of(context).primaryColor, width: 1)
                    : null,
              ),
              child: Text(
                '$emoji $count',
                style: TextStyle(
                  fontSize: 12,
                  color: _userHasReacted(reactionList)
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

  // Check if current user has reacted with this emoji
  bool _userHasReacted(List<Map<String, dynamic>> reactions) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final currentUserId = authProvider.user?.uid ?? '';
    
    return reactions.any((reaction) => reaction['user_id'] == currentUserId);
  }

  // Toggle reaction (add if not present, remove if present)
  Future<void> _toggleReaction(Message message, String emoji, List<Map<String, dynamic>> reactions) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final currentUserId = authProvider.user?.uid ?? '';
    final currentUserName = authProvider.user?.displayName ?? 'Unknown';
    
    final userReacted = _userHasReacted(reactions);
    
    try {
      if (userReacted) {
        // Remove reaction
        await _supabase
            .from('message_reactions')
            .delete()
            .eq('message_id', message.id)
            .eq('user_id', currentUserId)
            .eq('emoji', emoji);
      } else {
        // Add reaction
        await _supabase.from('message_reactions').insert({
          'message_id': message.id,
          'user_id': currentUserId,
          'user_name': currentUserName,
          'emoji': emoji,
        });
      }
      
      // Reload reactions for this message
      _loadReactionsForMessages();
      
    } catch (e) {
      print('Error toggling reaction: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update reaction: $e')),
      );
    }
  }

  String _formatMessageTime(DateTime time) {
    return DateFormat('h:mm a').format(time);
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    _messageController.clear();

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final user = authProvider.user;

      if (user == null) {
        throw Exception('You need to be logged in to send messages');
      }

      final userModel = await authService.getCurrentUser();

      if (userModel == null) {
        throw Exception('Failed to get user data');
      }

      // Try enhanced message sending first, fallback to regular if it fails
      bool success = false;
      
      try {
        success = await chatService.sendEnhancedMessage(
          chatId: widget.chatId,
          senderId: user.uid,
          senderName: user.displayName,
          message: message,
          type: 'text',
          status: 'sent',
        );
      } catch (e) {
        print('Enhanced message sending failed, using regular method: $e');
        success = false;
      }
      
      // Fallback to regular message sending if enhanced fails
      if (!success) {
        if (widget.isDirectMessage) {
          // For direct messages, we need to provide the recipient ID
          final recipientId = widget.directMessage?.userId ?? '';
          await chatService.sendDirectMessage(widget.chatId, userModel, recipientId, message);
        } else {
          await chatService.sendChatMessage(widget.chatId, userModel, message);
        }
      }

      // Create optimistic message for immediate display
      final optimisticMessage = Message(
        id: 'temp_${DateTime.now().millisecondsSinceEpoch}', // Temporary ID
        senderId: user.uid,
        senderName: user.displayName,
        senderPhoto: user.photoURL,
        text: message,
        timestamp: DateTime.now(),
        chatId: widget.chatId,
        isRead: true, // Mark as read since user sent it
      );
      
      // Add message optimistically to UI immediately
      setState(() {
        _messages.add(optimisticMessage);
      });

      // Auto-scroll to bottom immediately
      Future.delayed(const Duration(milliseconds: 50), () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });

      // Remove the optimistic message after a few seconds when real message arrives
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _messages.removeWhere((msg) => msg.id.startsWith('temp_'));
          });
        }
      });

      // No need to update state since we're listening to a stream
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send message: ${e.toString()}')),
      );
    }
  }

  // Add reaction picker for enhanced functionality
  void _showReactionPicker(Message message) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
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
              children: ['❤️', '👍', '😂', '😮', '😢', '😡', '🔥', '👏'].map((emoji) {
                return InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    _addReaction(message, emoji);
                  },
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
      ),
    );
  }

  // Add reaction to message using enhanced chat features
  Future<void> _addReaction(Message message, String emoji) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final currentUserId = authProvider.user?.uid ?? '';
      final currentUserName = authProvider.user?.displayName ?? 'Unknown';
      
      if (currentUserId.isNotEmpty) {
        // Add reaction directly to database
        await _supabase.from('message_reactions').insert({
          'message_id': message.id,
          'user_id': currentUserId,
          'user_name': currentUserName,
          'emoji': emoji,
        });
        
        // Reload reactions to show the new one
        _loadReactionsForMessages();
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Added $emoji reaction!'),
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      print('Error adding reaction: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to add reaction: $e')),
      );
    }
  }

  // Load reactions for all visible messages
  Future<void> _loadReactionsForMessages() async {
    for (final message in _messages) {
      try {
        final reactions = await _supabase
            .from('message_reactions')
            .select('*')
            .eq('message_id', message.id);
        
        if (mounted) {
          setState(() {
            _messageReactions[message.id] = List<Map<String, dynamic>>.from(reactions);
          });
        }
      } catch (e) {
        print('Error loading reactions for message ${message.id}: $e');
      }
    }
  }

  // Get Supabase client
  final _supabase = Supabase.instance.client;
}

// Import for MeetDetailScreen - you may need to adjust this import path
class MeetDetailScreen extends StatelessWidget {
  final String meetId;

  const MeetDetailScreen({super.key, required this.meetId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Meet Details')),
      body: const Center(child: Text('Meet details - to be implemented')),
    );
  }
}

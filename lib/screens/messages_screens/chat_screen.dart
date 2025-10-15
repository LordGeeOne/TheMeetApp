import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:intl/intl.dart';
import 'package:the_meet_app/services/service_locator.dart';
import 'package:the_meet_app/services/chat_notification_manager.dart';
import 'package:the_meet_app/models/chat.dart';
import 'package:the_meet_app/widgets/navigation/consistent_app_bar.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';

// Unified chat screen for both meet chats and direct messages
class ChatDetailScreen extends StatefulWidget {
  final String chatId;
  final Chat? chat; // For meet chats
  final DirectMessage? directMessage; // For direct messages
  final bool isDirectMessage;
  final VoidCallback? onMessageSent; // Callback when message is sent

  const ChatDetailScreen({
    super.key,
    required this.chatId,
    this.chat,
    this.directMessage,
    this.isDirectMessage = false,
    this.onMessageSent,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _messageFocusNode = FocusNode();
  List<Message> _messages = [];
  final Map<String, List<Map<String, dynamic>>> _messageReactions =
      {}; // Store reactions for each message
  bool _isLoading = true;
  bool _isEmojiMode = false; // Track emoji keyboard mode
  late StreamSubscription<List<Message>> _messagesSubscription;
  int?
      _currentParticipantCount; // Track current participant count for meet chats

  @override
  void initState() {
    super.initState();

    // Initialize participant count from widget
    if (!widget.isDirectMessage && widget.chat != null) {
      _currentParticipantCount = widget.chat!.participantIds.length;
    }

    // Set current chat in notification manager to avoid notifications
    chatNotificationManager.setCurrentChat(widget.chatId);

    // Sync participant data for meet chats before loading
    _syncParticipantData();

    // Mark this chat as read
    _markChatAsRead();

    // Clear any existing notifications for this chat
    chatNotificationManager.clearNotificationsForChat(
        widget.chatId, widget.isDirectMessage);

    // Subscribe to message updates via stream based on chat type
    if (widget.isDirectMessage) {
      _messagesSubscription = ServiceLocator.chatService
          .getDirectChatMessages(widget.chatId)
          .listen(
        (messages) {
          if (mounted) {
            print(
                'ChatDetailScreen: Received ${messages.length} direct messages');

            // Remove any temporary messages that have been replaced by real ones
            final tempMessages =
                _messages.where((msg) => msg.id.startsWith('temp_')).toList();
            final realMessages =
                messages.where((msg) => !msg.id.startsWith('temp_')).toList();

            // Check if we have new real messages that should replace temp ones
            bool hasNewRealMessage = false;
            if (tempMessages.isNotEmpty && realMessages.isNotEmpty) {
              final latestRealMessage = realMessages.last;
              final latestTempMessage = tempMessages.last;

              // If the latest real message is newer than temp message, remove temp
              if (latestRealMessage.timestamp.isAfter(latestTempMessage
                  .timestamp
                  .subtract(const Duration(seconds: 5)))) {
                hasNewRealMessage = true;
              }
            }

            setState(() {
              if (hasNewRealMessage) {
                // Remove temp messages and use real ones
                _messages.removeWhere((msg) => msg.id.startsWith('temp_'));
                _messages = messages;
              } else {
                // Keep temp messages if no corresponding real message yet
                final nonTempMessages = messages
                    .where((msg) => !msg.id.startsWith('temp_'))
                    .toList();
                final currentTempMessages = _messages
                    .where((msg) => msg.id.startsWith('temp_'))
                    .toList();
                _messages = [...nonTempMessages, ...currentTempMessages];
              }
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
        },
        onError: (error) {
          print('Direct message stream error: $error');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error loading messages: $error')),
            );
          }
        },
      );
    } else {
      _messagesSubscription =
          ServiceLocator.chatService.getChatMessages(widget.chatId).listen(
        (messages) {
          if (mounted) {
            print(
                'ChatDetailScreen: Received ${messages.length} meet chat messages');

            // Remove any temporary messages that have been replaced by real ones
            final tempMessages =
                _messages.where((msg) => msg.id.startsWith('temp_')).toList();
            final realMessages =
                messages.where((msg) => !msg.id.startsWith('temp_')).toList();

            // Check if we have new real messages that should replace temp ones
            bool hasNewRealMessage = false;
            if (tempMessages.isNotEmpty && realMessages.isNotEmpty) {
              final latestRealMessage = realMessages.last;
              final latestTempMessage = tempMessages.last;

              // If the latest real message is newer than temp message, remove temp
              if (latestRealMessage.timestamp.isAfter(latestTempMessage
                  .timestamp
                  .subtract(const Duration(seconds: 5)))) {
                hasNewRealMessage = true;
              }
            }

            setState(() {
              if (hasNewRealMessage) {
                // Remove temp messages and use real ones
                _messages.removeWhere((msg) => msg.id.startsWith('temp_'));
                _messages = messages;
              } else {
                // Keep temp messages if no corresponding real message yet
                final nonTempMessages = messages
                    .where((msg) => !msg.id.startsWith('temp_'))
                    .toList();
                final currentTempMessages = _messages
                    .where((msg) => msg.id.startsWith('temp_'))
                    .toList();
                _messages = [...nonTempMessages, ...currentTempMessages];
              }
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
        },
        onError: (error) {
          print('Meet chat stream error: $error');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error loading messages: $error')),
            );
          }
        },
      );
    }
  }

  /// Sync participant data for meet chats to ensure accurate count
  Future<void> _syncParticipantData() async {
    // Only sync for meet chats, not direct messages
    if (widget.isDirectMessage || widget.chat == null) return;

    try {
      final meetId = widget.chat!.meetId;
      if (meetId.isNotEmpty && ServiceLocator.isInitialized) {
        print(
            'ChatDetailScreen: Syncing participant data for chat ${widget.chatId} (meet $meetId)');

        // Refresh participant data in storage
        await ServiceLocator.persistentChatService
            .refreshChatParticipants(widget.chatId, meetId);

        // Get the updated chat from storage to reflect in UI
        final userId =
            Provider.of<AuthProvider>(context, listen: false).user?.uid ??
                'demo-user-1';
        final updatedChats =
            await ServiceLocator.persistentChatService.getMeetChats(userId);
        final updatedChat = updatedChats.firstWhere(
          (chat) => chat.id == widget.chatId,
          orElse: () => widget.chat!,
        );

        // Update the participant count if it changed
        if (mounted &&
            updatedChat.participantIds.length !=
                (widget.chat?.participantIds.length ?? 0)) {
          print(
              'ChatDetailScreen: Participant count updated from ${widget.chat?.participantIds.length ?? 0} to ${updatedChat.participantIds.length}');
          setState(() {
            _currentParticipantCount = updatedChat.participantIds.length;
          });
        }

        print('ChatDetailScreen: Participant sync completed');
      }
    } catch (e) {
      print('ChatDetailScreen: Error syncing participant data: $e');
      // Don't block the chat from opening if sync fails
    }
  }

  /// Manually refresh messages - useful when stream doesn't update immediately
  Future<void> _refreshMessages() async {
    try {
      // Cancel current subscription
      await _messagesSubscription.cancel();

      // Restart subscription
      if (widget.isDirectMessage) {
        _messagesSubscription = ServiceLocator.chatService
            .getDirectChatMessages(widget.chatId)
            .listen(
          (messages) {
            if (mounted) {
              print(
                  'ChatDetailScreen: Manually refreshed ${messages.length} direct messages');
              setState(() {
                _messages = messages;
                _isLoading = false;
              });
              _loadReactionsForMessages();
            }
          },
          onError: (error) {
            print('Direct message refresh error: $error');
          },
        );
      } else {
        _messagesSubscription =
            ServiceLocator.chatService.getChatMessages(widget.chatId).listen(
          (messages) {
            if (mounted) {
              print(
                  'ChatDetailScreen: Manually refreshed ${messages.length} meet chat messages');
              setState(() {
                _messages = messages;
                _isLoading = false;
              });
              _loadReactionsForMessages();
            }
          },
          onError: (error) {
            print('Meet chat refresh error: $error');
          },
        );
      }
    } catch (e) {
      print('Error refreshing messages: $e');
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
        await ServiceLocator.chatService
            .markDirectChatAsRead(widget.chatId, userId);
      } else {
        await ServiceLocator.chatService.markChatAsRead(widget.chatId, userId);
      }
    } catch (e) {
      print('Error marking chat as read: $e');
    }
  }

  @override
  void dispose() {
    // Clear current chat from notification manager
    chatNotificationManager.setCurrentChat(null);

    _messageController.dispose();
    _scrollController.dispose();
    _messageFocusNode.dispose();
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
        : '${_currentParticipantCount ?? widget.chat?.participantIds.length ?? 0} participants';

    // Determine color based on chat type for better theming
    IconData typeIcon = isDirectMessage ? Icons.person : Icons.group;

    if (!isDirectMessage && widget.chat != null) {
      switch (widget.chat!.meetType.toLowerCase()) {
        case 'coffee':
          typeIcon = Icons.coffee;
          break;
        case 'study':
          typeIcon = Icons.school;
          break;
        case 'meal':
          typeIcon = Icons.restaurant;
          break;
        case 'activity':
          typeIcon = Icons.sports_basketball;
          break;
      }
    }

    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF0B141B)
          : const Color(0xFFE5DDD5), // WhatsApp-style background
      appBar: ConsistentAppBar(
        title: chatTitle,
        actions: [
          IconButton(
            icon: Icon(
              typeIcon,
              color: Colors.white,
              size: 22,
            ),
            onPressed: () {
              // Show chat info or meet details
            },
          ),
          IconButton(
            icon: const Icon(Icons.videocam_outlined,
                size: 26, color: Colors.white),
            onPressed: () {
              // Video call functionality
            },
          ),
          IconButton(
            icon:
                const Icon(Icons.call_outlined, size: 24, color: Colors.white),
            onPressed: () {
              // Voice call functionality
            },
          ),
          if (!isDirectMessage && widget.chat != null)
            IconButton(
              icon:
                  const Icon(Icons.info_outline, size: 24, color: Colors.white),
              onPressed: () {
                // Navigate to meet details
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        MeetDetailScreen(meetId: widget.chat!.meetId),
                  ),
                );
              },
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(30),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
            child: Text(
              chatSubtitle,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.white70,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Messages list
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _refreshMessages,
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 12),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final message = _messages[index];
                        final authProvider =
                            Provider.of<AuthProvider>(context, listen: false);
                        final isMe = message.senderId ==
                            (authProvider.user?.uid ?? 'demo-user-1');

                        // Add date separator if needed
                        bool showDateSeparator = false;
                        if (index == 0 ||
                            !_isSameDay(_messages[index - 1].timestamp,
                                message.timestamp)) {
                          showDateSeparator = true;
                        }

                        return Column(
                          children: [
                            if (showDateSeparator)
                              _buildDateSeparator(message.timestamp),
                            _buildMessageBubble(message, isMe, themeProvider),
                          ],
                        );
                      },
                    ),
                  ),
                ),

                // Modern message input
                _buildMessageInput(themeProvider),
              ],
            ),
    );
  }

  // Helper method to check if two dates are the same day
  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }

  // Build date separator widget
  Widget _buildDateSeparator(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(date.year, date.month, date.day);

    String dateText;
    if (messageDate == today) {
      dateText = 'Today';
    } else if (messageDate == today.subtract(const Duration(days: 1))) {
      dateText = 'Yesterday';
    } else {
      dateText = DateFormat('MMM d, yyyy').format(date);
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.black26
                : Colors.black12,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            dateText,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.grey[400]
                  : Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  // Build modern message input
  Widget _buildMessageInput(ThemeProvider themeProvider) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF1F2C34)
            : Colors.white,
      ),
      child: SafeArea(
        child: Row(
          children: [
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF2A3942)
                      : const Color(0xFFF7F7F7),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: TextField(
                  controller: _messageController,
                  focusNode: _messageFocusNode,
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  keyboardType: _isEmojiMode
                      ? TextInputType.text
                      : TextInputType.multiline,
                  textInputAction: _isEmojiMode
                      ? TextInputAction.send
                      : TextInputAction.newline,
                  decoration: InputDecoration(
                    hintText: 'Message',
                    hintStyle: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.grey[500]
                          : Colors.grey[600],
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    prefixIcon: IconButton(
                      icon: Icon(
                        _isEmojiMode
                            ? Icons.keyboard
                            : Icons.emoji_emotions_outlined,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.grey[500]
                            : Colors.grey[600],
                      ),
                      onPressed: _toggleEmojiKeyboard,
                    ),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.attach_file,
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                    ? Colors.grey[500]
                                    : Colors.grey[600],
                          ),
                          onPressed: () {
                            // Attachment functionality
                          },
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.camera_alt_outlined,
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                    ? Colors.grey[500]
                                    : Colors.grey[600],
                          ),
                          onPressed: () {
                            // Camera functionality
                          },
                        ),
                      ],
                    ),
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              height: 45,
              width: 45,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(Icons.send, color: Colors.white, size: 20),
                onPressed: _sendMessage,
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(
      Message message, bool isMe, ThemeProvider themeProvider) {
    return Container(
      margin: EdgeInsets.only(
        left: isMe ? 64 : 8,
        right: isMe ? 8 : 64,
        top: 2,
        bottom: 2,
      ),
      child: Column(
        crossAxisAlignment:
            isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment:
                isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: GestureDetector(
                  onLongPress: () => _showReactionPicker(message),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isMe
                          ? Theme.of(context).colorScheme.primary
                          : (Theme.of(context).brightness == Brightness.dark
                              ? const Color(0xFF2A3942)
                              : Colors.white),
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(18),
                        topRight: const Radius.circular(18),
                        bottomLeft: Radius.circular(isMe ? 18 : 4),
                        bottomRight: Radius.circular(isMe ? 4 : 18),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 3,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!isMe && !widget.isDirectMessage)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              message.senderName,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                        Text(
                          message.text,
                          style: TextStyle(
                            color: isMe
                                ? Colors.white
                                : (Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Colors.white
                                    : const Color(0xFF111B21)),
                            fontSize: 16,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _formatMessageTime(message.timestamp),
                              style: TextStyle(
                                fontSize: 12,
                                color: isMe
                                    ? Colors.white.withOpacity(0.7)
                                    : (Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.grey[400]
                                        : Colors.grey[600]),
                              ),
                            ),
                            if (isMe) ...[
                              const SizedBox(width: 4),
                              Icon(
                                Icons.done_all,
                                size: 16,
                                color: Colors.white.withOpacity(0.7),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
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
      margin: const EdgeInsets.only(top: 6),
      child: Wrap(
        spacing: 4,
        runSpacing: 2,
        children: reactionGroups.entries.map((entry) {
          final emoji = entry.key;
          final reactionList = entry.value;
          final count = reactionList.length;
          final userReacted = _userHasReacted(reactionList);

          return GestureDetector(
            onTap: () => _toggleReaction(message, emoji, reactionList),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: userReacted
                    ? Theme.of(context).colorScheme.primary.withOpacity(0.15)
                    : (Theme.of(context).brightness == Brightness.dark
                        ? Colors.grey[800]
                        : Colors.grey[100]),
                borderRadius: BorderRadius.circular(12),
                border: userReacted
                    ? Border.all(
                        color: Theme.of(context)
                            .colorScheme
                            .primary
                            .withOpacity(0.3))
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    emoji,
                    style: const TextStyle(fontSize: 14),
                  ),
                  if (count > 1) ...[
                    const SizedBox(width: 4),
                    Text(
                      count.toString(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: userReacted
                            ? Theme.of(context).colorScheme.primary
                            : (Theme.of(context).brightness == Brightness.dark
                                ? Colors.grey[400]
                                : Colors.grey[700]),
                      ),
                    ),
                  ],
                ],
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
  Future<void> _toggleReaction(Message message, String emoji,
      List<Map<String, dynamic>> reactions) async {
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

    print('ChatDetailScreen: Sending message: "$message"');
    _messageController.clear();

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final user = authProvider.user;

      if (user == null) {
        throw Exception('You need to be logged in to send messages');
      }

      final userModel = await ServiceLocator.authService.getCurrentUser();

      if (userModel == null) {
        throw Exception('Failed to get user data');
      }

      // Create optimistic message for immediate display
      final optimisticMessage = Message(
        id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
        senderId: user.uid,
        senderName: user.displayName,
        senderPhoto: user.photoURL,
        text: message,
        timestamp: DateTime.now(),
        chatId: widget.chatId,
        isRead: true,
      );

      // Add message optimistically to UI immediately
      setState(() {
        _messages.add(optimisticMessage);
      });

      // Auto-scroll to bottom immediately
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });

      // Send message to backend
      bool success = false;

      try {
        print('ChatDetailScreen: Trying enhanced message sending...');
        success = await ServiceLocator.chatService.sendEnhancedMessage(
          chatId: widget.chatId,
          senderId: user.uid,
          senderName: user.displayName,
          message: message,
          type: 'text',
          status: 'sent',
        );
        print('ChatDetailScreen: Enhanced message sending success: $success');
      } catch (e) {
        print('Enhanced message sending failed, using regular method: $e');
        success = false;
      }

      // Fallback to regular message sending if enhanced fails
      if (!success) {
        print('ChatDetailScreen: Using fallback message sending...');
        if (widget.isDirectMessage) {
          final recipientId = widget.directMessage?.userId ?? '';
          await ServiceLocator.chatService.sendDirectMessage(
              widget.chatId, userModel, recipientId, message);
        } else {
          await ServiceLocator.chatService
              .sendChatMessage(widget.chatId, userModel, message);
        }
        print('ChatDetailScreen: Fallback message sending completed');
      }

      // Wait a bit for the message to be processed in the backend
      await Future.delayed(const Duration(milliseconds: 500));

      // Manually refresh messages to ensure they appear immediately
      _refreshMessages();

      // Update chat list to reflect new message
      if (!widget.isDirectMessage) {
        try {
          await ServiceLocator.persistentChatService.refreshChatParticipants(
              widget.chatId, widget.chat?.meetId ?? '');
        } catch (e) {
          print('Error refreshing chat participants after message: $e');
        }
      }

      // Trigger callback to refresh parent chat list
      widget.onMessageSent?.call();

      // Set a timer to remove temporary messages if they don't get replaced
      Timer(const Duration(seconds: 10), () {
        if (mounted) {
          setState(() {
            _messages.removeWhere((msg) => msg.id.startsWith('temp_'));
          });
        }
      });

      print('ChatDetailScreen: Message sending process completed');
    } catch (e) {
      print('ChatDetailScreen: Error sending message: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send message: ${e.toString()}')),
      );

      // Remove the optimistic message on error
      setState(() {
        _messages.removeWhere((msg) => msg.id.startsWith('temp_'));
      });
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
              children:
                  ['❤️', '👍', '😂', '😮', '😢', '😡', '🔥', '👏'].map((emoji) {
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

  // Toggle emoji keyboard mode
  void _toggleEmojiKeyboard() {
    setState(() {
      _isEmojiMode = !_isEmojiMode;
    });

    if (_isEmojiMode) {
      // Switch to emoji keyboard
      _messageFocusNode.unfocus();
      Future.delayed(const Duration(milliseconds: 100), () {
        _messageFocusNode.requestFocus();
      });
    } else {
      // Switch back to regular keyboard
      _messageFocusNode.requestFocus();
    }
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
            _messageReactions[message.id] =
                List<Map<String, dynamic>>.from(reactions);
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

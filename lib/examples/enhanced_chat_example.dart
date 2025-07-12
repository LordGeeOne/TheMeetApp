import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/services/enhanced_chat_service.dart';
import 'package:the_meet_app/models/enhanced_message.dart';
import 'package:the_meet_app/widgets/enhanced_message_bubble.dart';
import 'package:the_meet_app/widgets/enhanced_chat_input.dart';
import 'package:the_meet_app/widgets/typing_indicator.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/services/service_locator.dart';

/// Example of how to integrate enhanced chat features into your existing app
/// This can be used as a replacement for your current ChatDetailScreen
class EnhancedChatExample extends StatefulWidget {
  final String chatId;
  final String chatTitle;

  const EnhancedChatExample({
    super.key,
    required this.chatId,
    required this.chatTitle,
  });

  @override
  State<EnhancedChatExample> createState() => _EnhancedChatExampleState();
}

class _EnhancedChatExampleState extends State<EnhancedChatExample> {
  final ScrollController _scrollController = ScrollController();
  late EnhancedChatService _chatService;
  
  @override
  void initState() {
    super.initState();
    _chatService = getIt<EnhancedChatService>();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final currentUser = authProvider.user;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in to use chat')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.chatTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.info),
            onPressed: () {
              // Show chat info
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Enhanced chat features active! 🎉'),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Messages list
          Expanded(
            child: StreamBuilder<List<EnhancedMessage>>(
              stream: _chatService.getChatMessagesStream(widget.chatId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error: ${snapshot.error}'),
                  );
                }

                final messages = snapshot.data ?? [];

                if (messages.isEmpty) {
                  return const Center(
                    child: Text('No messages yet. Start the conversation!'),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final isMe = message.senderId == currentUser.uid;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: EnhancedMessageBubble(
                        message: message,
                        isMe: isMe,
                        onReaction: (emoji) {
                          _handleReaction(message.id, emoji, currentUser);
                        },
                        onReply: () {
                          _handleReply(message);
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // Typing indicators
          StreamBuilder<List<TypingIndicator>>(
            stream: _chatService.getTypingIndicatorsStream(widget.chatId),
            builder: (context, snapshot) {
              final typingUsers = snapshot.data ?? [];
              final othersTyping = typingUsers
                  .where((indicator) => indicator.userId != currentUser.uid)
                  .toList();

              if (othersTyping.isEmpty) {
                return const SizedBox.shrink();
              }

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TypingIndicatorWidget(typingUsers: othersTyping),
              );
            },
          ),

          // Enhanced chat input
          EnhancedChatInput(
            onSendMessage: (content, {replyToMessage}) {
              _handleSendMessage(content, currentUser, replyToMessage?.id);
            },
            onTypingStart: () {
              _chatService.startTyping(widget.chatId, currentUser);
            },
            onTypingStop: () {
              _chatService.stopTyping(widget.chatId, currentUser.uid);
            },
          ),
        ],
      ),
    );
  }

  void _handleSendMessage(String content, dynamic user, String? replyToMessageId) async {
    try {
      await _chatService.sendTextMessage(
        chatId: widget.chatId,
        content: content,
        user: user,
        replyToMessageId: replyToMessageId,
      );

      // Scroll to bottom after sending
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

  void _handleReaction(String messageId, String emoji, dynamic user) async {
    try {
      // Check if user already reacted with this emoji
      final existingReaction = await _chatService.getUserReaction(messageId, user.uid, emoji);
      
      if (existingReaction != null) {
        // Remove reaction
        await _chatService.removeReaction(messageId, emoji, user);
      } else {
        // Add reaction
        await _chatService.addReaction(messageId, emoji, user);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to react: $e')),
      );
    }
  }

  void _handleReply(EnhancedMessage message) {
    // This would trigger the chat input to show a reply preview
    // For now, just show a snackbar
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Replying to: ${message.content}'),
        action: SnackBarAction(
          label: 'Cancel',
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}

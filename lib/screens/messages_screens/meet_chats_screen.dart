import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:the_meet_app/models/chat.dart';
import 'package:the_meet_app/pages/meet_details/meet_details_page.dart' as meet_details;
import 'chat_screen.dart';

class MeetChatsScreen extends StatefulWidget {
  final List<Chat> meetChats;
  final String userId;
  final VoidCallback onRefresh;
  final bool isLoading;

  const MeetChatsScreen({
    super.key,
    required this.meetChats,
    required this.userId,
    required this.onRefresh,
    this.isLoading = false,
  });

  @override
  State<MeetChatsScreen> createState() => _MeetChatsScreenState();
}

class _MeetChatsScreenState extends State<MeetChatsScreen> {
  void _navigateToChatDetail(BuildContext context, Chat chat) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatDetailScreen(
          chatId: chat.id,
          chat: chat,
          onMessageSent: widget.onRefresh, // Refresh chat list when message is sent
        ),
      ),
    );
  }

  String _formatChatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inDays > 0) {
      if (difference.inDays == 1) {
        return 'Yesterday';
      } else if (difference.inDays < 7) {
        return DateFormat('EEEE').format(time); // Day of week
      } else {
        return DateFormat('MM/dd/yy').format(time);
      }
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  Widget _buildShimmerChatTile() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          // Shimmer avatar
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 16),
          // Shimmer content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title and time row
                Row(
                  children: [
                    Container(
                      width: 160,
                      height: 16,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: 50,
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Message row
                Row(
                  children: [
                    Container(
                      width: 200,
                      height: 14,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Badge
                Container(
                  width: 60,
                  height: 18,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return Container(
      color: const Color(0xFFF8F9FA),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 8, bottom: 80),
        itemCount: 8, // Show 8 shimmer items
        separatorBuilder: (context, index) => Container(
          height: 1,
          margin: const EdgeInsets.only(left: 72),
          color: Colors.grey.shade200,
        ),
        itemBuilder: (context, index) {
          return ShimmerWidget(
            child: _buildShimmerChatTile(),
          );
        },
      ),
    );
  }

  void _showChatOptions(BuildContext context, Chat chat) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Chat title
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                chat.meetTitle,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF111B21),
                ),
                textAlign: TextAlign.center,
              ),
            ),
            // Options
            _buildChatOption(
              context,
              icon: Icons.info_outline_rounded,
              title: 'View meet details',
              onTap: () {
                Navigator.pop(context);
                _viewMeetDetails(context, chat);
              },
            ),
            // Separator line
            Divider(
              height: 1,
              thickness: 1,
              color: Colors.grey[200],
              indent: 24,
              endIndent: 24,
            ),
            _buildChatOption(
              context,
              icon: Icons.exit_to_app_rounded,
              title: 'Leave meet & delete chat',
              color: Colors.orange[700],
              onTap: () {
                Navigator.pop(context);
                _leaveMeetAndDeleteChat(context, chat);
              },
            ),
            // Separator line
            Divider(
              height: 1,
              thickness: 1,
              color: Colors.grey[200],
              indent: 24,
              endIndent: 24,
            ),
            _buildChatOption(
              context,
              icon: Icons.delete_outline_rounded,
              title: 'Delete chat only',
              color: Colors.red[600],
              onTap: () {
                Navigator.pop(context);
                _deleteChat(context, chat);
              },
            ),
            // Safe area padding
            SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
          ],
        ),
      ),
    );
  }

  Widget _buildChatOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: color ?? const Color(0xFF667781),
        size: 24,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          color: color ?? const Color(0xFF111B21),
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
    );
  }

  void _viewMeetDetails(BuildContext context, Chat chat) {
    // Navigate to meet details page using the meetId
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => meet_details.MeetDetailScreen(meetId: chat.meetId),
      ),
    );
  }

  void _leaveMeetAndDeleteChat(BuildContext context, Chat chat) async {
    // Stubbed for now - show placeholder message
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Leave meet feature coming soon'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  void _deleteChat(BuildContext context, Chat chat) async {
    // Stubbed for now - show placeholder message
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Delete chat feature coming soon'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show shimmer loading if explicitly loading
    if (widget.isLoading) {
      return _buildShimmerLoading();
    }

    if (widget.meetChats.isEmpty) {
      return Container(
        color: const Color(0xFFF8F9FA),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Modern empty state illustration
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Theme.of(context).primaryColor.withOpacity(0.1),
                        Theme.of(context).primaryColor.withOpacity(0.05),
                      ],
                    ),
                  ),
                  child: Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 60,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'No conversations yet',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF111B21),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Join meets to start chatting with\nother participants and make connections',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(25),
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Theme.of(context).primaryColor,
                        Theme.of(context).primaryColor.withOpacity(0.8),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Theme.of(context).primaryColor.withOpacity(0.3),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(context, '/explore');
                    },
                    icon: const Icon(
                      Icons.explore_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    label: const Text(
                      'Explore Meets',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      color: const Color(0xFFF8F9FA), // Light background like WhatsApp
      child: RefreshIndicator(
        onRefresh: () async {
          widget.onRefresh();
        },
        color: Theme.of(context).primaryColor, // Use theme color
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(top: 8, bottom: 80),
          itemCount: widget.meetChats.length,
          separatorBuilder: (context, index) => Container(
            height: 1,
            margin: const EdgeInsets.only(left: 72),
            color: Colors.grey.shade200,
          ),
          itemBuilder: (context, index) {
            final chat = widget.meetChats[index];
            final chatType = chat.meetType;

            // Enhanced meet type styling
            IconData typeIcon = Icons.group_rounded;
            Color typeColor = const Color(0xFF6B73FF);
            Color avatarBg = const Color(0xFF6B73FF);

            switch (chatType.toLowerCase()) {
              case 'coffee':
                typeIcon = Icons.coffee_rounded;
                typeColor = const Color(0xFF8D6E63);
                avatarBg = const Color(0xFFD7CCC8);
                break;
              case 'study':
                typeIcon = Icons.school_rounded;
                typeColor = const Color(0xFF5C6BC0);
                avatarBg = const Color(0xFFE8EAF6);
                break;
              case 'meal':
                typeIcon = Icons.restaurant_rounded;
                typeColor = const Color(0xFFFF7043);
                avatarBg = const Color(0xFFFFE0B2);
                break;
              case 'activity':
                typeIcon = Icons.sports_basketball_rounded;
                typeColor = const Color(0xFF66BB6A);
                avatarBg = const Color(0xFFE8F5E8);
                break;
              case 'safewalk':
                typeIcon = Icons.security_rounded;
                typeColor = const Color(0xFFFF7043);
                avatarBg = const Color(0xFFFFE0B2);
                break;
              default:
                typeIcon = Icons.group_rounded;
                typeColor = const Color(0xFF6B73FF);
                avatarBg = const Color(0xFFE3F2FD);
            }

            // Check if message is unread
            final isUnread = chat.unreadCount > 0;
            final lastMessageTime = _formatChatTime(chat.lastMessageTime);

            return Material(
              color: Colors.white,
              child: InkWell(
                onTap: () {
                  _navigateToChatDetail(context, chat);
                },
                onLongPress: () {
                  _showChatOptions(context, chat);
                },
                splashColor: typeColor.withOpacity(0.1),
                highlightColor: typeColor.withOpacity(0.05),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Row(
                    children: [
                      // Modern avatar with gradient and shadow
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              avatarBg,
                              typeColor.withOpacity(0.3),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: typeColor.withOpacity(0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Icon(
                          typeIcon,
                          color: typeColor,
                          size: 28,
                        ),
                      ),

                      const SizedBox(width: 16),

                      // Chat content
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Title and timestamp row
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    chat.meetTitle,
                                    style: TextStyle(
                                      fontWeight: isUnread ? FontWeight.w600 : FontWeight.w500,
                                      fontSize: 16,
                                      color: const Color(0xFF111B21),
                                      height: 1.2,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  lastMessageTime,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isUnread 
                                        ? Theme.of(context).primaryColor 
                                        : const Color(0xFF667781),
                                    fontWeight: isUnread ? FontWeight.w500 : FontWeight.normal,
                                  ),
                                ),
                              ],
                            ),
                            
                            const SizedBox(height: 4),
                            
                            // Last message and unread badge row
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    chat.lastMessage.isEmpty 
                                        ? 'No messages yet' 
                                        : chat.lastMessage,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: isUnread 
                                          ? const Color(0xFF111B21)
                                          : const Color(0xFF667781),
                                      fontWeight: isUnread ? FontWeight.w500 : FontWeight.normal,
                                      height: 1.3,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (isUnread) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    constraints: const BoxConstraints(
                                      minWidth: 20,
                                      minHeight: 20,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).primaryColor,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      chat.unreadCount > 99 ? '99+' : chat.unreadCount.toString(),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            
                            const SizedBox(height: 6),
                            
                            // Meet type badge
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: typeColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: typeColor.withOpacity(0.2),
                                  width: 0.5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    typeIcon,
                                    size: 12,
                                    color: typeColor,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    chatType.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: typeColor,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class ShimmerWidget extends StatefulWidget {
  final Widget child;

  const ShimmerWidget({super.key, required this.child});

  @override
  State<ShimmerWidget> createState() => _ShimmerWidgetState();
}

class _ShimmerWidgetState extends State<ShimmerWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _animation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return ShaderMask(
          shaderCallback: (rect) {
            return LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: const [
                Colors.transparent,
                Colors.white54,
                Colors.transparent,
              ],
              stops: [
                _animation.value - 1,
                _animation.value,
                _animation.value + 1,
              ],
            ).createShader(rect);
          },
          child: widget.child,
        );
      },
    );
  }
}

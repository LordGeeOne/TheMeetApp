import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:intl/intl.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  
  // Mock data for chats in demo mode
  final List<Map<String, dynamic>> _mockChats = [
    {
      'id': 'chat1',
      'meetId': 'demo-meet-1',
      'meetTitle': 'Coffee Chat at Student Union',
      'meetType': 'Coffee',
      'lastMessage': 'I\'ll be there in 5 minutes!',
      'lastMessageTime': DateTime.now().subtract(const Duration(minutes: 5)),
      'unreadCount': 2,
      'participants': ['demo-user-1', 'demo-user-2', 'demo-user-3', 'demo-user-4'],
    },
    {
      'id': 'chat2',
      'meetId': 'demo-meet-2',
      'meetTitle': 'Study Group for Finals',
      'meetType': 'Study',
      'lastMessage': 'Does anyone have the notes from last week?',
      'lastMessageTime': DateTime.now().subtract(const Duration(hours: 1)),
      'unreadCount': 0,
      'participants': ['demo-user-2', 'demo-user-3', 'demo-user-5'],
    },
    {
      'id': 'chat3',
      'meetId': 'demo-meet-4',
      'meetTitle': 'Lunch Meetup',
      'meetType': 'Meal',
      'lastMessage': 'Looking forward to meeting everyone!',
      'lastMessageTime': DateTime.now().subtract(const Duration(hours: 3)),
      'unreadCount': 0,
      'participants': ['demo-user-5', 'demo-user-6', 'demo-user-7'],
    },
  ];
  
  // Mock direct messages
  final List<Map<String, dynamic>> _mockDirectMessages = [
    {
      'id': 'dm1',
      'userId': 'demo-user-2',
      'userName': 'Emily Chen',
      'userPhoto': 'https://i.pravatar.cc/150?img=5',
      'lastMessage': 'Are you going to the coffee meetup tomorrow?',
      'lastMessageTime': DateTime.now().subtract(const Duration(hours: 2)),
      'unreadCount': 1,
      'online': true,
    },
    {
      'id': 'dm2',
      'userId': 'demo-user-3',
      'userName': 'Michael Brown',
      'userPhoto': 'https://i.pravatar.cc/150?img=8',
      'lastMessage': 'Thanks for the study materials!',
      'lastMessageTime': DateTime.now().subtract(const Duration(days: 1)),
      'unreadCount': 0,
      'online': false,
    },
    {
      'id': 'dm3',
      'userId': 'demo-user-5',
      'userName': 'Jessica Taylor',
      'userPhoto': 'https://i.pravatar.cc/150?img=9',
      'lastMessage': 'See you at the campus walk on Friday!',
      'lastMessageTime': DateTime.now().subtract(const Duration(days: 2)),
      'unreadCount': 0,
      'online': true,
    },
  ];
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final meetProvider = Provider.of<MeetProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final userId = authProvider.user?.uid ?? 'demo-user-1';
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Theme.of(context).colorScheme.secondary,
          tabs: const [
            Tab(text: 'Meet Chats'),
            Tab(text: 'Direct Messages'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              // Implement search
            },
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Meet chats tab
          _buildMeetChatsTab(meetProvider, userId),
          
          // Direct messages tab
          _buildDirectMessagesTab(userId),
        ],
      ),
    );
  }
  
  Widget _buildMeetChatsTab(MeetProvider meetProvider, String userId) {
    final userMeets = meetProvider.upcomingMeets
        .where((meet) => meet.isParticipant(userId))
        .toList();
    
    if (userMeets.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey[600]),
            const SizedBox(height: 16),
            const Text(
              'No meet chats yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Join a meet to start chatting with participants',
              style: TextStyle(color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                // Navigate to explore screen
                Navigator.pushNamed(context, '/explore');
              },
              icon: const Icon(Icons.explore),
              label: const Text('Explore Meets'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      );
    }
    
    // Use mock data for demo purposes
    return ListView.builder(
      itemCount: _mockChats.length,
      itemBuilder: (context, index) {
        final chat = _mockChats[index];
        final chatType = chat['meetType'] as String;
        
        // Determine icon and color based on meet type
        IconData typeIcon = Icons.group;
        Color typeColor = Colors.blueGrey;
        
        switch (chatType.toLowerCase()) {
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
        
        return InkWell(
          onTap: () {
            _navigateToChatDetail(context, chat);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Chat avatar with meet type icon
                CircleAvatar(
                  radius: 24,
                  backgroundColor: typeColor.withOpacity(0.2),
                  child: Icon(typeIcon, color: typeColor),
                ),
                
                const SizedBox(width: 16),
                
                // Chat info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              chat['meetTitle'],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            _formatChatTime(chat['lastMessageTime']),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              chat['lastMessage'],
                              style: TextStyle(
                                color: chat['unreadCount'] > 0
                                    ? Colors.white
                                    : Colors.grey[500],
                                fontWeight: chat['unreadCount'] > 0
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (chat['unreadCount'] > 0)
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.secondary,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                chat['unreadCount'].toString(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            '${(chat['participants'] as List).length} participants',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[500],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: typeColor.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              chatType,
                              style: TextStyle(
                                fontSize: 10,
                                color: typeColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
  
  Widget _buildDirectMessagesTab(String userId) {
    if (_mockDirectMessages.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_outline, size: 64, color: Colors.grey[600]),
            const SizedBox(height: 16),
            const Text(
              'No direct messages yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start a conversation with other users',
              style: TextStyle(color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }
    
    return ListView.builder(
      itemCount: _mockDirectMessages.length,
      itemBuilder: (context, index) {
        final message = _mockDirectMessages[index];
        
        return InkWell(
          onTap: () {
            _navigateToDirectMessageDetail(context, message);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // User avatar with online status
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundImage: NetworkImage(message['userPhoto']),
                      onBackgroundImageError: (_, __) {},
                      backgroundColor: Colors.grey[800],
                      child: const Text('?'),
                    ),
                    if (message['online'])
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Theme.of(context).scaffoldBackgroundColor,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                
                const SizedBox(width: 16),
                
                // Message info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              message['userName'],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            _formatChatTime(message['lastMessageTime']),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              message['lastMessage'],
                              style: TextStyle(
                                color: message['unreadCount'] > 0
                                    ? Colors.white
                                    : Colors.grey[500],
                                fontWeight: message['unreadCount'] > 0
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (message['unreadCount'] > 0)
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.secondary,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                message['unreadCount'].toString(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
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
  
  void _navigateToChatDetail(BuildContext context, Map<String, dynamic> chat) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatDetailScreen(
          chatId: chat['id'],
          chatTitle: chat['meetTitle'],
          chatType: chat['meetType'],
        ),
      ),
    );
  }
  
  void _navigateToDirectMessageDetail(BuildContext context, Map<String, dynamic> message) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DirectMessageScreen(
          userId: message['userId'],
          userName: message['userName'],
          userPhoto: message['userPhoto'],
        ),
      ),
    );
  }
}

// Chat detail screen
class ChatDetailScreen extends StatefulWidget {
  final String chatId;
  final String chatTitle;
  final String chatType;

  const ChatDetailScreen({
    super.key,
    required this.chatId,
    required this.chatTitle,
    required this.chatType,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  // Mock messages for demo
  final List<Map<String, dynamic>> _mockMessages = [
    {
      'id': 'm1',
      'senderId': 'demo-user-2',
      'senderName': 'Emily Chen',
      'senderPhoto': 'https://i.pravatar.cc/150?img=5',
      'message': 'Is everyone still planning to meet at 3?',
      'timestamp': DateTime.now().subtract(const Duration(minutes: 45)),
    },
    {
      'id': 'm2',
      'senderId': 'demo-user-3',
      'senderName': 'Michael Brown',
      'senderPhoto': 'https://i.pravatar.cc/150?img=8',
      'message': 'Yes, I\'ll be there!',
      'timestamp': DateTime.now().subtract(const Duration(minutes: 40)),
    },
    {
      'id': 'm3',
      'senderId': 'demo-user-1',
      'senderName': 'You',
      'senderPhoto': '',
      'message': 'I might be 5 minutes late, traffic is heavy today.',
      'timestamp': DateTime.now().subtract(const Duration(minutes: 30)),
    },
    {
      'id': 'm4',
      'senderId': 'demo-user-4',
      'senderName': 'Alex Johnson',
      'senderPhoto': 'https://i.pravatar.cc/150?img=4',
      'message': 'No problem! We\'ll wait for you.',
      'timestamp': DateTime.now().subtract(const Duration(minutes: 28)),
    },
    {
      'id': 'm5',
      'senderId': 'demo-user-2',
      'senderName': 'Emily Chen',
      'senderPhoto': 'https://i.pravatar.cc/150?img=5',
      'message': 'I\'m already at the Student Union. I grabbed a table by the window.',
      'timestamp': DateTime.now().subtract(const Duration(minutes: 15)),
    },
    {
      'id': 'm6',
      'senderId': 'demo-user-4',
      'senderName': 'Alex Johnson',
      'senderPhoto': 'https://i.pravatar.cc/150?img=4',
      'message': 'Perfect! See you all soon!',
      'timestamp': DateTime.now().subtract(const Duration(minutes: 10)),
    },
    {
      'id': 'm7',
      'senderId': 'demo-user-2',
      'senderName': 'Emily Chen',
      'senderPhoto': 'https://i.pravatar.cc/150?img=5',
      'message': 'I\'ll be there in 5 minutes!',
      'timestamp': DateTime.now().subtract(const Duration(minutes: 5)),
    },
  ];
  
  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.chatTitle),
            Text(
              widget.chatType,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[400],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              // Show meet details
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Messages list
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _mockMessages.length,
              itemBuilder: (context, index) {
                final message = _mockMessages[index];
                final isMe = message['senderId'] == 'demo-user-1';
                
                return _buildMessageBubble(message, isMe);
              },
            ),
          ),
          
          // Message input
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () {
                    // Show attachment options
                  },
                ),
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
                      fillColor: Colors.grey[800],
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
                    minLines: 1,
                    maxLines: 5,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send),
                  color: Theme.of(context).colorScheme.secondary,
                  onPressed: () {
                    _sendMessage();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildMessageBubble(Map<String, dynamic> message, bool isMe) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              radius: 16,
              backgroundImage: message['senderPhoto'].isNotEmpty
                  ? NetworkImage(message['senderPhoto'])
                  : null,
              backgroundColor: Colors.grey[800],
              child: message['senderPhoto'].isEmpty
                  ? Text(message['senderName'][0].toUpperCase())
                  : null,
            ),
            const SizedBox(width: 8),
          ],
          
          Flexible(
            child: Column(
              crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (!isMe)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 4),
                    child: Text(
                      message['senderName'],
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[400],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: isMe
                        ? Theme.of(context).colorScheme.primary
                        : Colors.grey[800],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    message['message'],
                    style: TextStyle(
                      color: isMe ? Colors.white : null,
                    ),
                  ),
                ),
                
                Padding(
                  padding: const EdgeInsets.only(top: 4, right: 4, left: 4),
                  child: Text(
                    _formatMessageTime(message['timestamp']),
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.grey[500],
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          if (isMe) const SizedBox(width: 24),
        ],
      ),
    );
  }
  
  String _formatMessageTime(DateTime time) {
    return DateFormat('h:mm a').format(time);
  }
  
  void _sendMessage() {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;
    
    // In a real app, you would send this to your backend
    setState(() {
      _mockMessages.add({
        'id': 'm${_mockMessages.length + 1}',
        'senderId': 'demo-user-1',
        'senderName': 'You',
        'senderPhoto': '',
        'message': message,
        'timestamp': DateTime.now(),
      });
    });
    
    _messageController.clear();
    
    // Scroll to bottom
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }
}

// Direct message screen
class DirectMessageScreen extends StatefulWidget {
  final String userId;
  final String userName;
  final String userPhoto;

  const DirectMessageScreen({
    super.key,
    required this.userId,
    required this.userName,
    required this.userPhoto,
  });

  @override
  State<DirectMessageScreen> createState() => _DirectMessageScreenState();
}

class _DirectMessageScreenState extends State<DirectMessageScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  // Mock direct messages
  final List<Map<String, dynamic>> _mockDirectMessages = [
    {
      'id': 'dm1',
      'senderId': 'demo-user-2',
      'message': 'Hey there! Are you going to the coffee meetup tomorrow?',
      'timestamp': DateTime.now().subtract(const Duration(hours: 3)),
      'isRead': true,
    },
    {
      'id': 'dm2',
      'senderId': 'demo-user-1',
      'message': 'Hi! Yes, I'm planning to go. Are you?',
      'timestamp': DateTime.now().subtract(const Duration(hours: 2, minutes: 55)),
      'isRead': true,
    },
    {
      'id': 'dm3',
      'senderId': 'demo-user-2',
      'message': 'Definitely! I've heard great things about it.',
      'timestamp': DateTime.now().subtract(const Duration(hours: 2, minutes: 50)),
      'isRead': true,
    },
    {
      'id': 'dm4',
      'senderId': 'demo-user-1',
      'message': 'Me too. It'll be nice to meet some people on campus.',
      'timestamp': DateTime.now().subtract(const Duration(hours: 2, minutes: 45)),
      'isRead': true,
    },
    {
      'id': 'dm5',
      'senderId': 'demo-user-2',
      'message': 'Absolutely! Do you know who else is coming?',
      'timestamp': DateTime.now().subtract(const Duration(hours: 2, minutes: 40)),
      'isRead': true,
    },
    {
      'id': 'dm6',
      'senderId': 'demo-user-1',
      'message': 'I think there are a few students from the CS department. Should be about 6-8 people total.',
      'timestamp': DateTime.now().subtract(const Duration(hours: 2, minutes: 30)),
      'isRead': true,
    },
    {
      'id': 'dm7',
      'senderId': 'demo-user-2',
      'message': 'Perfect size for a good conversation! Looking forward to it.',
      'timestamp': DateTime.now().subtract(const Duration(hours: 2, minutes: 25)),
      'isRead': true,
    },
    {
      'id': 'dm8',
      'senderId': 'demo-user-2',
      'message': 'Are you going to the coffee meetup tomorrow?',
      'timestamp': DateTime.now().subtract(const Duration(hours: 2)),
      'isRead': false,
    },
  ];
  
  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundImage: NetworkImage(widget.userPhoto),
              backgroundColor: Colors.grey[800],
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.userName),
                Text(
                  'Online',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.green[400],
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.phone),
            onPressed: () {
              // Initiate call
            },
          ),
          IconButton(
            icon: const Icon(Icons.videocam),
            onPressed: () {
              // Initiate video call
            },
          ),
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () {
              // Show options
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Messages list
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _mockDirectMessages.length,
              itemBuilder: (context, index) {
                final message = _mockDirectMessages[index];
                final isMe = message['senderId'] == 'demo-user-1';
                
                return _buildMessageBubble(message, isMe);
              },
            ),
          ),
          
          // Message input
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () {
                    // Show attachment options
                  },
                ),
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
                      fillColor: Colors.grey[800],
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
                    minLines: 1,
                    maxLines: 5,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send),
                  color: Theme.of(context).colorScheme.secondary,
                  onPressed: () {
                    _sendMessage();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildMessageBubble(Map<String, dynamic> message, bool isMe) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              radius: 16,
              backgroundImage: NetworkImage(widget.userPhoto),
              backgroundColor: Colors.grey[800],
            ),
            const SizedBox(width: 8),
          ],
          
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isMe
                    ? Theme.of(context).colorScheme.primary
                    : Colors.grey[800],
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message['message'],
                    style: TextStyle(
                      color: isMe ? Colors.white : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatMessageTime(message['timestamp']),
                        style: TextStyle(
                          fontSize: 10,
                          color: isMe ? Colors.white70 : Colors.grey[500],
                        ),
                      ),
                      if (isMe) ...[
                        const SizedBox(width: 4),
                        Icon(
                          message['isRead'] ? Icons.done_all : Icons.done,
                          size: 12,
                          color: message['isRead'] ? Colors.blue : Colors.white70,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          
          if (isMe) const SizedBox(width: 24),
        ],
      ),
    );
  }
  
  String _formatMessageTime(DateTime time) {
    return DateFormat('h:mm a').format(time);
  }
  
  void _sendMessage() {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;
    
    // In a real app, you would send this to your backend
    setState(() {
      _mockDirectMessages.add({
        'id': 'dm${_mockDirectMessages.length + 1}',
        'senderId': 'demo-user-1',
        'message': message,
        'timestamp': DateTime.now(),
        'isRead': false,
      });
    });
    
    _messageController.clear();
    
    // Scroll to bottom
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }
}
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/services/service_locator.dart';
import 'package:the_meet_app/models/chat.dart';
import 'package:the_meet_app/screens/messages_screens/meet_chats_screen.dart';
import 'package:the_meet_app/screens/messages_screens/direct_messages_screen.dart';
import 'package:the_meet_app/screens/messages_screens/chat_screen.dart';
import 'package:the_meet_app/widgets/messages_screen_widgets/messages_art_card.dart';

class MessagesScreen extends StatefulWidget {
  final String? initialMeetId;
  final String? initialChatId;
  final VoidCallback? onCollapseStateChanged;

  const MessagesScreen({
    super.key,
    this.initialMeetId,
    this.initialChatId,
    this.onCollapseStateChanged,
  });

  @override
  State<MessagesScreen> createState() => MessagesScreenState();
}

// Changed to public (removed underscore) so MainNavigationBar can access it via GlobalKey
class MessagesScreenState extends State<MessagesScreen> with TickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  late AnimationController _artCardCollapseController;
  List<Chat> _meetChats = [];
  List<DirectMessage> _directMessages = [];
  
  // Art card state
  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';
  bool isSearchVisible = false;
  double _artCardCollapseValue = 0.0; // 0.0 = expanded, 1.0 = collapsed
  
  // Filter options for messages
  String _selectedFilter = 'All';
  final List<String> _messageFilters = ['All', 'Unread', 'Meet Chats', 'Direct Messages', 'Recent'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _artCardCollapseController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    WidgetsBinding.instance.addObserver(this);
    _loadMessages();

    // If an initialMeetId is provided, find and open that chat after loading
    _checkForInitialMeetChat();
    
    // Listen for tab changes to reload data if needed
    _tabController.addListener(_handleTabChange);
    
    // Listen for art card collapse changes
    _artCardCollapseController.addListener(() {
      setState(() {
        _artCardCollapseValue = _artCardCollapseController.value;
      });
      
      // If card is significantly collapsed, hide search
      if (_artCardCollapseValue > 0.5 && isSearchVisible) {
        setState(() {
          isSearchVisible = false;
        });
      }
      
      // Notify parent about collapse state change
      widget.onCollapseStateChanged?.call();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh data when screen becomes visible
    _loadMessages();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Reload data when app comes to foreground
      _loadMessages();
    }
  }
  
  void _handleTabChange() {
    if (_tabController.indexIsChanging) {
      // Refresh data when tab changes
      _loadMessages();
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabChange);
    _tabController.dispose();
    _artCardCollapseController.dispose();
    searchController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _loadMessages() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.uid ?? 'demo-user-1';

      // Load chats from Firebase via our ChatService
      final meetChats = await chatService.getMeetChats(userId);
      final directMessages = await chatService.getDirectMessages(userId);

      setState(() {
        _meetChats = meetChats;
        _directMessages = directMessages;
      });
    } catch (e) {
      print('Error loading messages: $e');
    }
  }

  void handleSearch(String value) {
    setState(() {
      searchQuery = value;
    });
  }
  
  void clearSearch() {
    setState(() {
      searchController.clear();
      searchQuery = '';
    });
  }
  
  void handleFilterSelected(String filter) {
    setState(() {
      _selectedFilter = filter;
    });
  }

  void toggleSearchVisibility() {
    setState(() {
      isSearchVisible = !isSearchVisible;
      if (isSearchVisible) {
        _artCardCollapseController.reverse(); // Expand the card
      }
    });
  }

  // Public method to refresh messages
  void refreshMessages() async {
    await _loadMessages();
    
    // Show feedback to user
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Messages refreshed'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  Future<void> _checkForInitialMeetChat() async {
    if (widget.initialMeetId != null || widget.initialChatId != null) {
      // Wait for messages to load
      await _loadMessages();
      
      // If we have an initial chat ID, use it directly
      if (widget.initialChatId != null && widget.initialChatId!.isNotEmpty) {
        final meetChat = _meetChats.firstWhere(
          (chat) => chat.id == widget.initialChatId,
          orElse: () => Chat(
            id: widget.initialChatId!,
            meetId: widget.initialMeetId ?? '',
            meetTitle: 'Meet Chat',
            meetType: '',
            lastMessage: '',
            lastMessageTime: DateTime.now(),
            unreadCount: 0,
            participantIds: [],
          ),
        );
        
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatDetailScreen(
                chatId: meetChat.id,
                chat: meetChat,
              ),
            ),
          );
        }
        return;
      }

      // If we have an initial meetId, find the corresponding chat
      if (widget.initialMeetId != null && widget.initialMeetId!.isNotEmpty) {
        final meetChat = _meetChats.firstWhere(
          (chat) => chat.meetId == widget.initialMeetId,
          orElse: () => Chat(
            id: '${widget.initialMeetId}_chat',
            meetId: widget.initialMeetId!,
            meetTitle: 'Meet Chat',
            meetType: '',
            lastMessage: '',
            lastMessageTime: DateTime.now(),
            unreadCount: 0,
            participantIds: [],
          ),
        );
        
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatDetailScreen(
                chatId: meetChat.id,
                chat: meetChat,
              ),
            ),
          );
        }
      }
    }
  }

  int get totalUnreadCount {
    final meetChatsUnread = _meetChats.fold<int>(0, (sum, chat) => sum + chat.unreadCount);
    final directMessagesUnread = _directMessages.fold<int>(0, (sum, dm) => sum + dm.unreadCount);
    return meetChatsUnread + directMessagesUnread;
  }

  // Public getters for external access
  double get artCardCollapseValue => _artCardCollapseValue;
  AnimationController get artCardCollapseController => _artCardCollapseController;
  bool get searchVisible => isSearchVisible;

  // Filter methods
  List<Chat> _filterChats(List<Chat> chats) {
    List<Chat> filtered = chats;

    // Apply search filter
    if (searchQuery.isNotEmpty) {
      filtered = filtered.where((chat) =>
          chat.meetTitle.toLowerCase().contains(searchQuery.toLowerCase()) ||
          chat.lastMessage.toLowerCase().contains(searchQuery.toLowerCase())).toList();
    }

    // Apply category filter
    switch (_selectedFilter) {
      case 'Unread':
        filtered = filtered.where((chat) => chat.unreadCount > 0).toList();
        break;
      case 'Recent':
        filtered.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
        filtered = filtered.take(10).toList();
        break;
      case 'Meet Chats':
        // Already filtering for meet chats, so no additional filter needed
        break;
      default:
        // 'All' - no additional filter
        break;
    }

    return filtered;
  }

  List<DirectMessage> _filterDirectMessages(List<DirectMessage> messages) {
    List<DirectMessage> filtered = messages;

    // Apply search filter
    if (searchQuery.isNotEmpty) {
      filtered = filtered.where((dm) =>
          dm.userName.toLowerCase().contains(searchQuery.toLowerCase()) ||
          dm.lastMessage.toLowerCase().contains(searchQuery.toLowerCase())).toList();
    }

    // Apply category filter
    switch (_selectedFilter) {
      case 'Unread':
        filtered = filtered.where((dm) => dm.unreadCount > 0).toList();
        break;
      case 'Recent':
        filtered.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
        filtered = filtered.take(10).toList();
        break;
      case 'Direct Messages':
        // Already filtering for direct messages, so no additional filter needed
        break;
      default:
        // 'All' - no additional filter
        break;
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final userId = authProvider.user?.uid ?? 'demo-user-1';

    return GestureDetector(
      onTap: () {
        // Unfocus search field when tapping outside
        FocusScope.of(context).unfocus();
      },
      onPanUpdate: (details) {
        // Handle swipe gestures on the entire screen
        if (details.delta.dy < -5) { // Swiping up - collapse
          if (_artCardCollapseValue < 1.0) {
            _artCardCollapseController.forward();
          }
        } else if (details.delta.dy > 5) { // Swiping down - expand
          if (_artCardCollapseValue > 0.0) {
            _artCardCollapseController.reverse();
          }
        }
      },
      child: Scaffold(
        body: Stack(
          children: [
            // Tab views that can scroll under the art card
            Positioned.fill(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Meet chats tab
                  MeetChatsScreen(
                    meetChats: _filterChats(_meetChats),
                    userId: userId,
                    onRefresh: _loadMessages,
                  ),

                  // Direct messages tab
                  DirectMessagesScreen(
                    directMessages: _filterDirectMessages(_directMessages),
                    userId: userId,
                    onRefresh: _loadMessages,
                  ),
                ],
              ),
            ),
            
            // Fixed art card at the top
            Positioned(
              top: -90 * _artCardCollapseValue, // Move up when collapsed (reduced from -120)
              left: 0,
              right: 0,
              child: MessagesArtCard(
                isSearchVisible: isSearchVisible,
                searchController: searchController,
                searchQuery: searchQuery,
                onSearch: handleSearch,
                onClearSearch: clearSearch,
                selectedFilter: _selectedFilter,
                onFilterSelected: handleFilterSelected,
                tabController: _tabController,
                messageFilters: _messageFilters,
                onToggleSearch: toggleSearchVisibility,
                externalCollapseController: _artCardCollapseController,
                onCollapse: (value) {
                  // Handle collapse callback if needed
                },
                unreadCount: totalUnreadCount,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

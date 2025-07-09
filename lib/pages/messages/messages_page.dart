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

class MessagesScreenState extends State<MessagesScreen> with TickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  late AnimationController _artCardCollapseController;
  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';
  bool isSearchVisible = false;
  String _selectedFilter = 'All';
  final List<String> _messageFilters = ['All', 'Unread', 'Meet Chats', 'Direct Messages', 'Recent'];
  List<Chat> _meetChats = [];
  List<DirectMessage> _directMessages = [];

  @override
  void initState() {
    super.initState();
    _setupControllers();
    _setupObservers();
    _loadInitialData();
  }

  void _setupControllers() {
    _tabController = TabController(length: 2, vsync: this);
    _artCardCollapseController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _artCardCollapseController.addListener(() {
      if (_artCardCollapseController.value > 0.5 && isSearchVisible) {
        setState(() => isSearchVisible = false);
      }
      widget.onCollapseStateChanged?.call();
    });
    
    _tabController.addListener(_handleTabChange);
  }

  void _setupObservers() {
    WidgetsBinding.instance.addObserver(this);
  }

  void _loadInitialData() async {
    await _loadMessages();
    _checkForInitialMeetChat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadMessages();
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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadMessages();
    }
  }

  void _handleTabChange() {
    if (_tabController.indexIsChanging) {
      _loadMessages();
    }
  }

  Future<void> _loadMessages() async {
    try {
      final userId = Provider.of<AuthProvider>(context, listen: false).user?.uid ?? 'demo-user-1';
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

  Future<void> _checkForInitialMeetChat() async {
    if (!mounted) return;

    final navigator = Navigator.of(context);

    if (widget.initialChatId != null && mounted) {
      navigator.push(MaterialPageRoute(
        builder: (context) => ChatDetailScreen(chatId: widget.initialChatId ?? ''),
      ));
      return;
    }

    if (widget.initialMeetId != null) {
      final chat = _meetChats.firstWhere(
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
        navigator.push(MaterialPageRoute(
          builder: (context) => ChatDetailScreen(chatId: chat.id, chat: chat),
        ));
      }
    }
  }

  void _handleSearch(String value) {
    setState(() => searchQuery = value);
  }
  
  void _clearSearch() {
    setState(() {
      searchController.clear();
      searchQuery = '';
    });
  }

  void _toggleSearchVisibility() {
    setState(() {
      isSearchVisible = !isSearchVisible;
      if (isSearchVisible) {
        _artCardCollapseController.reverse();
      }
    });
  }

  void _handleScroll(DragUpdateDetails details) {
    if (details.delta.dy < -5 && _artCardCollapseController.value < 1.0) {
      _artCardCollapseController.forward();
    } else if (details.delta.dy > 5 && _artCardCollapseController.value > 0.0) {
      _artCardCollapseController.reverse();
    }
  }

  List<Chat> get filteredMeetChats {
    List<Chat> chats = _meetChats;
    if (searchQuery.isNotEmpty) {
      chats = chats.where((chat) =>
        chat.meetTitle.toLowerCase().contains(searchQuery.toLowerCase()) ||
        chat.lastMessage.toLowerCase().contains(searchQuery.toLowerCase())
      ).toList();
    }
    switch (_selectedFilter) {
      case 'Unread':
        chats = chats.where((chat) => chat.unreadCount > 0).toList();
        break;
      case 'Recent':
        chats.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
        chats = chats.take(10).toList();
        break;
    }
    return chats;
  }

  List<DirectMessage> get filteredDirectMessages {
    List<DirectMessage> messages = _directMessages;
    if (searchQuery.isNotEmpty) {
      messages = messages.where((dm) =>
        dm.userName.toLowerCase().contains(searchQuery.toLowerCase()) ||
        dm.lastMessage.toLowerCase().contains(searchQuery.toLowerCase())
      ).toList();
    }
    switch (_selectedFilter) {
      case 'Unread':
        messages = messages.where((dm) => dm.unreadCount > 0).toList();
        break;
      case 'Recent':
        messages.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
        messages = messages.take(10).toList();
        break;
    }
    return messages;
  }

  int get totalUnreadCount {
    return _meetChats.fold<int>(0, (sum, chat) => sum + chat.unreadCount) +
           _directMessages.fold<int>(0, (sum, dm) => sum + dm.unreadCount);
  }

  // Public getters for external access
  bool get searchVisible => isSearchVisible;
  double get artCardCollapseValue => _artCardCollapseController.value;
  AnimationController get artCardCollapseController => _artCardCollapseController;

  void toggleSearchVisibility() {
    setState(() {
      isSearchVisible = !isSearchVisible;
      if (isSearchVisible) {
        _artCardCollapseController.reverse();
      }
    });
  }

  Future<void> refreshMessages() async {
    await _loadMessages();
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Messages refreshed'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = Provider.of<AuthProvider>(context).user?.uid ?? 'demo-user-1';

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      onPanUpdate: _handleScroll,
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: TabBarView(
                controller: _tabController,
                children: [
                  MeetChatsScreen(
                    meetChats: filteredMeetChats,
                    userId: userId,
                    onRefresh: _loadMessages,
                  ),
                  DirectMessagesScreen(
                    directMessages: filteredDirectMessages,
                    userId: userId,
                    onRefresh: _loadMessages,
                  ),
                ],
              ),
            ),
            Positioned(
              top: -120 * _artCardCollapseController.value,
              left: 0,
              right: 0,
              child: MessagesArtCard(
                isSearchVisible: isSearchVisible,
                searchController: searchController,
                searchQuery: searchQuery,
                onSearch: _handleSearch,
                onClearSearch: _clearSearch,
                selectedFilter: _selectedFilter,
                onFilterSelected: (filter) => setState(() => _selectedFilter = filter),
                tabController: _tabController,
                messageFilters: _messageFilters,
                onToggleSearch: _toggleSearchVisibility,
                externalCollapseController: _artCardCollapseController,
                unreadCount: totalUnreadCount,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

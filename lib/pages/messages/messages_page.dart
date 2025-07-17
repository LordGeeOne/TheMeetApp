import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/services/service_locator.dart';
import 'package:the_meet_app/models/chat.dart';
import 'package:the_meet_app/screens/messages_screens/meet_chats_screen.dart';
import 'package:the_meet_app/screens/messages_screens/direct_messages_screen.dart';
import 'package:the_meet_app/screens/messages_screens/chat_screen.dart';
import 'package:the_meet_app/widgets/messages_screen_widgets/messages_art_card.dart';

/// Optimized Messages Screen with consolidated chat functionality
/// This screen provides access to both meet chats and direct messages
/// with enhanced features like reactions, caching, and real-time updates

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
  late Stream<List<Chat>> _meetChatsStream;
  late Stream<List<DirectMessage>> _directMessagesStream;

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
    // Ensure ServiceLocator is initialized before accessing streams
    int retryCount = 0;
    const maxRetries = 3;
    
    while (!ServiceLocator.isInitialized && retryCount < maxRetries) {
      print('ServiceLocator not ready (attempt ${retryCount + 1}/$maxRetries), waiting for initialization...');
      await Future.delayed(Duration(milliseconds: 500 * (retryCount + 1))); // Exponential backoff
      retryCount++;
    }
    
    if (!ServiceLocator.isInitialized) {
      print('ServiceLocator failed to initialize after $maxRetries attempts');
      // Don't retry infinitely - might be a bigger issue
      return;
    }

    final userId = Provider.of<AuthProvider>(context, listen: false).user?.uid ?? 'demo-user-1';
    
    try {
      print('ServiceLocator ready, setting up streams...');
      // Set up real-time streams
      _meetChatsStream = chatService.getMeetChatsStream(userId);
      _directMessagesStream = chatService.getDirectMessagesStream(userId);
      
      // Load initial cached data quickly
      await _loadMessages();
      _checkForInitialMeetChat();
      print('Initial data loading completed successfully');
    } catch (e) {
      print('Error in _loadInitialData: $e');
      if (e.toString().contains('LateInitializationError') && retryCount < maxRetries) {
        // One final retry after delay
        print('Final retry attempt in 2 seconds...');
        await Future.delayed(const Duration(seconds: 2));
        if (mounted && ServiceLocator.isInitialized) {
          _loadInitialData();
        }
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Only load messages if we don't have any cached data yet
    // The streams will handle real-time updates automatically
    if (_meetChats.isEmpty && _directMessages.isEmpty) {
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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Only refresh if app was in background for a while
      // The streams will handle most real-time updates automatically
      // This is just a safety net for cases where the app was backgrounded
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted && ServiceLocator.isInitialized) {
          _loadMessages();
        }
      });
    }
  }

  void _handleTabChange() {
    // Don't reload messages on tab change - streams handle real-time updates
    // Just trigger a state update if needed
    if (_tabController.indexIsChanging && mounted) {
      setState(() {
        // This will update the UI without reloading data from server
      });
    }
  }

  Future<void> _loadMessages() async {
    try {
      // Ensure ServiceLocator is initialized
      if (!ServiceLocator.isInitialized) {
        print('ServiceLocator not yet initialized, waiting...');
        // Wait a bit and retry
        await Future.delayed(const Duration(milliseconds: 500));
        if (!ServiceLocator.isInitialized) {
          print('ServiceLocator still not initialized, skipping message load');
          return;
        }
      }
      
      final userId = Provider.of<AuthProvider>(context, listen: false).user?.uid ?? 'demo-user-1';
      final meetChats = await chatService.getMeetChats(userId);
      final directMessages = await chatService.getDirectMessages(userId);
      
      setState(() {
        _meetChats = meetChats;
        _directMessages = directMessages;
      });
    } catch (e) {
      print('Error loading messages: $e');
      // If initialization error, try again after a delay
      if (e.toString().contains('LateInitializationError')) {
        print('Retrying message load in 1 second...');
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) {
          _loadMessages();
        }
      }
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

  void _handleScroll(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification) {
      // Check if we're at the top of the list
      bool isAtTop = notification.metrics.pixels <= 0;
      
      if (notification.dragDetails != null) {
        // Handle drag scrolling
        if (notification.dragDetails!.delta.dy < -2) {
          // Scrolling up - collapse
          _artCardCollapseController.animateTo(1.0, 
            duration: const Duration(milliseconds: 200), 
            curve: Curves.easeOut);
        } else if (notification.dragDetails!.delta.dy > 2 && isAtTop) {
          // Scrolling down at top - expand
          _artCardCollapseController.animateTo(0.0, 
            duration: const Duration(milliseconds: 200), 
            curve: Curves.easeOut);
        }
      } else {
        // Handle momentum scrolling
        if (isAtTop && notification.metrics.outOfRange) {
          // Over-scroll at top - expand
          _artCardCollapseController.animateTo(0.0, 
            duration: const Duration(milliseconds: 200), 
            curve: Curves.easeOut);
        }
      }
    } else if (notification is ScrollEndNotification) {
      // When scroll ends at top, ensure art card is expanded
      if (notification.metrics.pixels <= 0) {
        _artCardCollapseController.animateTo(0.0, 
          duration: const Duration(milliseconds: 200), 
          curve: Curves.easeOut);
      }
    }
  }

  List<Chat> get filteredMeetChats => _getFilteredMeetChats(_meetChats);

  List<Chat> _getFilteredMeetChats(List<Chat> chats) {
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

  List<DirectMessage> get filteredDirectMessages => _getFilteredDirectMessages(_directMessages);

  List<DirectMessage> _getFilteredDirectMessages(List<DirectMessage> messages) {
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
    await Future.wait([
      chatService.refreshMeetChats(Provider.of<AuthProvider>(context, listen: false).user?.uid ?? 'demo-user-1'),
      chatService.refreshDirectMessages(Provider.of<AuthProvider>(context, listen: false).user?.uid ?? 'demo-user-1'),
    ]);
    
    if (mounted) {
      setState(() {
        // This will trigger a rebuild with fresh data
      });
      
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
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _artCardCollapseController,
                builder: (context, child) => Transform.translate(
                  offset: Offset(0, 80 * (1.0 - _artCardCollapseController.value)),
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // Meet Chats with real-time updates
                      StreamBuilder<List<Chat>>(
                        stream: _meetChatsStream,
                        builder: (context, snapshot) {
                          List<Chat> meetChats = [];
                          bool isLoading = false;
                          
                          if (snapshot.hasData) {
                            meetChats = snapshot.data!;
                            // Update local cache for filtering
                            _meetChats = meetChats;
                          } else if (snapshot.hasError) {
                            print('Meet chats stream error: ${snapshot.error}');
                            meetChats = _meetChats;
                          } else {
                            // Only show loading when we have no cached data at all
                            // If we have cached data (_meetChats), show it immediately
                            isLoading = snapshot.connectionState == ConnectionState.waiting && _meetChats.isEmpty;
                            meetChats = _meetChats;
                          }
                          
                          return NotificationListener<ScrollNotification>(
                            onNotification: (notification) {
                              _handleScroll(notification);
                              return false;
                            },
                            child: MeetChatsScreen(
                              meetChats: _getFilteredMeetChats(meetChats),
                              userId: userId,
                              onRefresh: _loadMessages,
                              isLoading: isLoading && meetChats.isEmpty,
                            ),
                          );
                        },
                      ),
                      // Direct Messages with real-time updates
                      StreamBuilder<List<DirectMessage>>(
                        stream: _directMessagesStream,
                        builder: (context, snapshot) {
                          List<DirectMessage> directMessages = [];
                          bool isLoading = false;
                          
                          if (snapshot.hasData) {
                            directMessages = snapshot.data!;
                            _directMessages = directMessages;
                          } else if (snapshot.hasError) {
                            print('Direct messages stream error: ${snapshot.error}');
                            directMessages = _directMessages;
                          } else {
                            // Only show loading when we have no cached data at all
                            // If we have cached data (_directMessages), show it immediately
                            isLoading = snapshot.connectionState == ConnectionState.waiting && _directMessages.isEmpty;
                            directMessages = _directMessages;
                          }
                          
                          return NotificationListener<ScrollNotification>(
                            onNotification: (notification) {
                              _handleScroll(notification);
                              return false;
                            },
                            child: DirectMessagesScreen(
                              directMessages: _getFilteredDirectMessages(directMessages),
                              userId: userId,
                              onRefresh: _loadMessages,
                              isLoading: isLoading && directMessages.isEmpty,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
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

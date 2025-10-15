import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:add_2_calendar/add_2_calendar.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../widgets/meet_detail_page_widgets/meet_info_card.dart';
import '../../widgets/meet_detail_page_widgets/styled_meet_badge.dart';
import '../../widgets/meet_detail_page_widgets/meet_action_button.dart';
import '../../widgets/navigation/consistent_app_bar.dart';
import '../../models/meet.dart';
import '../../models/chat.dart';
import '../../screens/messages_screens/chat_screen.dart';
import '../../screens/meet_map_screen.dart';
import '../../providers/auth_provider.dart';
import '../../providers/meet_provider.dart';
import '../../providers/user_provider.dart';
import '../../services/user_cache_service.dart';
import '../../services/service_locator.dart';
import '../../widgets/meet_detail_page_widgets/delete_meet_dialog.dart';

class MessagesScreen extends StatelessWidget {
  final String initialChatId;
  final String initialMeetId;

  const MessagesScreen({
    super.key,
    required this.initialChatId,
    required this.initialMeetId,
  });

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: ConsistentAppBar(
        title: 'Chat',
        actions: [],
      ),
      body: Center(child: Text('Chat screen placeholder')),
    );
  }
}

class MeetDetailScreen extends StatefulWidget {
  final String meetId;

  const MeetDetailScreen({super.key, required this.meetId});

  @override
  State<MeetDetailScreen> createState() => _MeetDetailScreenState();
}

class _MeetDetailScreenState extends State<MeetDetailScreen> {
  Meet? _meet;
  bool _isLoading = true;
  bool _isJoining = false; // Add this line
  bool _isEndingMeet = false;
  String? _errorMessage;
  bool _notifyWhenAvailable = false;
  late UserCacheService _userCacheService;

  @override
  void initState() {
    super.initState();
    _initializeScreen();
  }

  Future<void> _initializeScreen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _userCacheService = UserCacheService(prefs);
      await _loadMeetDetails();
    } catch (e) {
      _handleError('Error initializing screen: $e');
    }
  }

  Future<void> _loadMeetDetails() async {
    if (!mounted) return;

    setState(() => _isLoading = true);

    try {
      final meetProvider = Provider.of<MeetProvider>(context, listen: false);
      final meet = await meetProvider.fetchMeetById(widget.meetId);

      if (!mounted) return;

      setState(() {
        _meet = meet;
        _errorMessage = meet == null ? 'Meet not found' : null;
        _isLoading = false;
      });
    } catch (e) {
      _handleError('Error loading meet details: $e');
    }
  }

  void _handleError(String message) {
    if (!mounted) return;
    setState(() {
      _errorMessage = message;
      _isLoading = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  String _getTimeRemaining(DateTime meetTime) {
    final difference = meetTime.difference(DateTime.now());
    if (difference.isNegative) return 'Started';
    if (difference.inDays > 0) return '${difference.inDays}d';
    if (difference.inHours > 0)
      return difference.inHours == 1 ? 'about 1h' : '${difference.inHours}h';
    if (difference.inMinutes > 0) return '${difference.inMinutes}m';
    return 'Now';
  }

  Future<void> _addToCalendar(Meet meet) async {
    try {
      final event = Event(
        title: meet.title,
        description: meet.description,
        location: meet.location,
        startDate: meet.time,
        endDate: meet.time.add(const Duration(hours: 2)),
        allDay: false,
        iosParams: const IOSParams(reminder: Duration(minutes: 30)),
        androidParams: const AndroidParams(emailInvites: []),
      );

      final hasPermission = await _checkCalendarPermission();
      if (!hasPermission) return;

      final result = await Add2Calendar.addEvent2Cal(event);
      _showCalendarResult(result);
    } catch (e) {
      _showCalendarFallbackDialog(meet);
    }
  }

  Future<bool> _checkCalendarPermission() async {
    if (await Permission.calendar.status != PermissionStatus.granted) {
      final status = await Permission.calendar.request();
      if (status != PermissionStatus.granted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Calendar permission is required to add events'),
            backgroundColor: Colors.orange,
          ),
        );
        return false;
      }
    }
    return true;
  }

  void _showCalendarResult(bool success) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success
            ? 'Event added to calendar'
            : 'Calendar event was not added'),
        backgroundColor: success ? Colors.green : Colors.grey,
      ),
    );
  }

  Future<void> _showCalendarFallbackDialog(Meet meet) async {
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: const ConsistentAppBar(
            title: 'Add to Calendar',
            actions: [],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Event: ${meet.title}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(
                    'When: ${DateFormat('EEE, MMM d, yyyy • h:mm a').format(meet.time)}'),
                const SizedBox(height: 4),
                const Text('Duration: 2 hours'),
                const SizedBox(height: 8),
                Text('Location: ${meet.location}'),
                Text('Description: ${meet.description}'),
                const SizedBox(height: 16),
                const Text(
                  'Note: Please add this event to your calendar manually.',
                  style: TextStyle(
                      fontStyle: FontStyle.italic,
                      color: Colors.red,
                      fontSize: 12),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ),
              ],
            ),
          ),
        ),
        fullscreenDialog: true,
      ),
    );
  }

  Widget _buildMeetContent(Meet meet, String currentUserId) {
    final isParticipant = meet.isParticipant(currentUserId);
    print('Checking participation - userId: $currentUserId');
    print('Meet participantIds: ${meet.participantIds}');
    print('Is participant: $isParticipant');
    final isCreator = meet.isCreator(currentUserId);
    final isFull = meet.participantIds.length >= meet.maxParticipants;
    final timeRemaining = _getTimeRemaining(meet.time);
    final (typeIcon, typeColor) = _getMeetTypeInfo(meet.type);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildMeetHeader(meet, typeIcon, typeColor, isFull, timeRemaining),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTitleSection(meet),
                _buildCreatorSection(meet, isCreator, isParticipant),
                _buildInfoCards(
                    meet, isCreator, isParticipant, currentUserId, isFull),
              ],
            ),
          ),
        ],
      ),
    );
  }

  (IconData, Color) _getMeetTypeInfo(String type) {
    switch (type.toLowerCase()) {
      case 'coffee':
        return (Icons.coffee, Colors.brown);
      case 'study':
        return (Icons.school, Colors.indigo);
      case 'meal':
        return (Icons.restaurant, Colors.orange);
      case 'activity':
        return (Icons.sports_basketball, Colors.green);
      default:
        return (Icons.group, Colors.blueGrey);
    }
  }

  Widget _buildMeetHeader(Meet meet, IconData typeIcon, Color typeColor,
      bool isFull, String timeRemaining) {
    return Stack(
      children: [
        _buildMeetImage(meet),
        Positioned(
          bottom: 16,
          left: 16,
          child: Row(
            children: [
              StyledMeetBadge(icon: typeIcon, text: meet.type),
              const SizedBox(width: 8),
              StyledMeetBadge(
                icon: isFull ? Icons.block : Icons.check_circle,
                text: isFull ? 'Full' : 'Open',
              ),
              const SizedBox(width: 8),
              StyledMeetBadge(icon: Icons.timer, text: timeRemaining),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMeetImage(Meet meet) {
    return Container(
      constraints: BoxConstraints(
        minHeight: 200,
        maxHeight: MediaQuery.of(context).size.height * 0.4,
      ),
      child: meet.displayImageUrl.isEmpty
          ? _buildDefaultMeetImage(meet)
          : meet.isDefaultImage
              ? Image.asset(
                  meet.displayImageUrl,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  errorBuilder: (_, __, ___) => _buildDefaultMeetImage(meet),
                )
              : Image.network(
                  meet.displayImageUrl,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  errorBuilder: (_, __, ___) => _buildDefaultMeetImage(meet),
                ),
    );
  }

  Widget _buildDefaultMeetImage(Meet meet) {
    // Create a themed background for SafeWalk meets
    if (meet.type.toLowerCase() == 'safewalk') {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.blue.shade900,
              Colors.blue.shade700,
              Colors.indigo.shade800,
            ],
          ),
        ),
        child: Stack(
          children: [
            // Background pattern
            Positioned.fill(
              child: Opacity(
                opacity: 0.1,
                child: Container(
                  decoration: const BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage('assets/images/checker_pattern.png'),
                      repeat: ImageRepeat.repeat,
                    ),
                  ),
                ),
              ),
            ),
            // Main content
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.2),
                  ),
                  child: Icon(
                    Icons.shield_outlined,
                    size: 60,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'SafeWalk',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.95),
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Security Monitored Walk',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.location_on,
                      size: 16,
                      color: Colors.white.withOpacity(0.7),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.security,
                      size: 16,
                      color: Colors.white.withOpacity(0.7),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.emergency,
                      size: 16,
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      );
    }

    // Default fallback for other meet types
    return Container(
      color: Colors.grey[200],
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.image,
            size: 60,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 8),
          Text(
            'No Image',
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitleSection(Meet meet) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          meet.title,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),
        const Divider(),
      ],
    );
  }

  Widget _buildCreatorSection(Meet meet, bool isCreator, bool isParticipant) {
    return FutureBuilder<String>(
      future: _getUserName(meet.creatorId),
      builder: (context, snapshot) {
        final creatorName = snapshot.data ?? 'Unknown User';
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                children: [
                  // Creator Avatar
                  CircleAvatar(
                    radius: 20,
                    backgroundColor:
                        _getCreatorAvatarColor(meet.type, isCreator)
                            .withOpacity(0.2),
                    child: creatorName != 'Unknown User' &&
                            creatorName != 'User'
                        ? Text(
                            _getInitials(creatorName),
                            style: TextStyle(
                              color:
                                  _getCreatorAvatarColor(meet.type, isCreator),
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          )
                        : Icon(
                            _getCreatorIcon(meet.type, isCreator),
                            color: _getCreatorAvatarColor(meet.type, isCreator),
                            size: 20,
                          ),
                  ),
                  const SizedBox(width: 12),
                  // Creator Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          creatorName,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          isCreator ? 'Creator (You)' : 'Creator',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Action Buttons
                  _buildActionButtons(meet, isCreator, isParticipant),
                ],
              ),
            ),
            const Divider(),
          ],
        );
      },
    );
  }

  Widget _buildActionButtons(Meet meet, bool isCreator, bool isParticipant) {
    return Row(
      children: [
        MeetActionButton(
          onPressed: (isCreator || isParticipant)
              ? () => _navigateToMeetChat(meet)
              : null,
          icon: Icons.chat_bubble_outline,
          label: 'Chat',
          backgroundColor: Theme.of(context).primaryColor,
        ),
        const SizedBox(width: 8),
        if (!isCreator)
          MeetActionButton(
            onPressed: _isJoining
                ? null
                : () => isParticipant ? _leaveMeet(meet) : _joinMeet(meet),
            icon: _isJoining
                ? Icons.hourglass_empty
                : (isParticipant ? Icons.exit_to_app : Icons.add),
            label: _isJoining
                ? 'Please wait...'
                : (isParticipant ? 'Leave' : 'Join'),
            backgroundColor:
                isParticipant ? Colors.orange : Theme.of(context).primaryColor,
          ),
      ],
    );
  }

  Widget _buildInfoCards(Meet meet, bool isCreator, bool isParticipant,
      String currentUserId, bool isFull) {
    return Column(
      children: [
        MeetInfoCard(
          icon: Icons.description_outlined,
          title: 'Description',
          colorScheme: Colors.blue,
          content: Text(
            meet.description.isNotEmpty
                ? meet.description
                : 'No description provided.',
            style: TextStyle(
              fontSize: 15,
              height: 1.5,
              color: meet.description.isEmpty ? Colors.grey : Colors.black87,
            ),
          ),
        ),
        MeetInfoCard(
          icon: Icons.calendar_today,
          title: 'Date & Time',
          colorScheme: Colors.blue,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                DateFormat('EEEE, MMMM d, yyyy • h:mm a').format(meet.time),
                style: const TextStyle(fontSize: 15),
              ),
              const SizedBox(height: 12),
              MeetActionButton(
                onPressed: () => _addToCalendar(meet),
                icon: Icons.event_available,
                label: 'Add to Calendar',
                backgroundColor: Theme.of(context).primaryColor,
              ),
            ],
          ),
        ),
        MeetInfoCard(
          icon: Icons.location_on,
          title: 'Location',
          colorScheme: Colors.green,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(meet.location, style: const TextStyle(fontSize: 15)),
              if (_hasValidCoordinates(meet)) ...[
                const SizedBox(height: 12),
                MeetActionButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => MeetMapScreen(meet: meet)),
                    );
                  },
                  icon: Icons.map,
                  label: 'View on Map',
                  backgroundColor: Theme.of(context).primaryColor,
                ),
              ] else ...[
                const SizedBox(height: 8),
                Text(
                  'Map view unavailable (coordinates: ${meet.latitude.toStringAsFixed(6)}, ${meet.longitude.toStringAsFixed(6)})',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6),
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
        ),
        MeetInfoCard(
          icon: Icons.people,
          title: 'Participants',
          colorScheme: Colors.purple,
          content: Row(
            children: [
              Text(
                '${meet.participantIds.length}/${meet.maxParticipants}',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: isFull ? Colors.red.shade700 : Colors.green.shade700,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'people have joined',
                style: TextStyle(fontSize: 15),
              ),
            ],
          ),
        ),
        if (isFull && !isParticipant && !isCreator) _buildNotificationToggle(),
      ],
    );
  }

  Widget _buildNotificationToggle() {
    return Row(
      children: [
        const Icon(Icons.notifications_active, size: 20, color: Colors.amber),
        const SizedBox(width: 12),
        const Expanded(
          child: Text(
            'Notify me when a spot opens up',
            style: TextStyle(fontSize: 15),
          ),
        ),
        Switch(
          value: _notifyWhenAvailable,
          onChanged: _handleNotificationToggle,
          activeColor: Theme.of(context).primaryColor,
        ),
      ],
    );
  }

  // Helper method to check if meet has valid coordinates for mapping
  bool _hasValidCoordinates(Meet meet) {
    // Check for valid latitude and longitude according to Earth's coordinate system
    final bool hasValidLat = meet.latitude != 0.0 &&
        meet.latitude.abs() <= 90.0 &&
        !meet.latitude.isNaN &&
        meet.latitude.isFinite;

    final bool hasValidLng = meet.longitude != 0.0 &&
        meet.longitude.abs() <= 180.0 &&
        !meet.longitude.isNaN &&
        meet.longitude.isFinite;

    final bool isValid = hasValidLat && hasValidLng;

    return isValid;
  }

  // Helper method to get user initials from name
  String _getInitials(String name) {
    if (name.isEmpty) return 'U';

    final words = name.trim().split(' ');
    if (words.length == 1) {
      return words[0].substring(0, 1).toUpperCase();
    } else if (words.length >= 2) {
      return '${words[0].substring(0, 1)}${words[1].substring(0, 1)}'
          .toUpperCase();
    }
    return name.substring(0, 1).toUpperCase();
  }

  // Helper method to get creator avatar color based on meet type
  Color _getCreatorAvatarColor(String meetType, bool isCreator) {
    if (isCreator) {
      return Theme.of(context).colorScheme.primary;
    }

    switch (meetType.toLowerCase()) {
      case 'coffee':
        return Colors.brown;
      case 'study':
        return Colors.indigo;
      case 'meal':
        return Colors.orange;
      case 'workout':
      case 'activity':
        return Colors.green;
      case 'safewalk':
        return Colors.blue.shade700;
      case 'social':
        return Colors.purple;
      default:
        return Theme.of(context).colorScheme.secondary;
    }
  }

  // Helper method to get creator icon based on meet type
  IconData _getCreatorIcon(String meetType, bool isCreator) {
    if (isCreator) {
      return Icons.star;
    }

    switch (meetType.toLowerCase()) {
      case 'coffee':
        return Icons.coffee;
      case 'study':
        return Icons.school;
      case 'meal':
        return Icons.restaurant;
      case 'workout':
      case 'activity':
        return Icons.fitness_center;
      case 'safewalk':
        return Icons.security;
      case 'social':
        return Icons.people;
      default:
        return Icons.person;
    }
  }

  Future<String> _getUserName(String userId) async {
    try {
      if (_userCacheService.hasCache()) {
        final cachedUser = _userCacheService.getCachedUserData();
        if (cachedUser?.uid == userId) {
          return cachedUser!.displayName;
        }
      }

      // Just return cached or default for now since we don't have direct user service access
      return 'User';
    } catch (e) {
      print('Error getting user name: $e');
      return 'User';
    }
  }

  Future<void> _joinMeet(Meet meet) async {
    if (!mounted) return;

    setState(() {
      _isJoining = true;
    });

    try {
      final meetProvider = Provider.of<MeetProvider>(context, listen: false);
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.uid;

      if (userId == null) throw Exception('Not authenticated');

      print('Attempting to join meet ${meet.id} with user $userId');
      print('Current participants before join: ${meet.participantIds}');

      final joinResult = await meetProvider.joinMeet(meet.id, userId);
      print('Join result: $joinResult');

      // Create chat if it doesn't exist
      if (joinResult && meet.chatId.isEmpty) {
        final chatId = 'meet_${meet.id}';
        await meetProvider.updateMeetChatId(meet.id, chatId);
      }

      final updatedMeet = await meetProvider.fetchMeetById(meet.id);
      print(
          'After join - Meet participant IDs: ${updatedMeet?.participantIds}');
      if (mounted && updatedMeet != null) {
        setState(() {
          _meet = updatedMeet;
        });
      }
      await userProvider.loadUserMeets();
      await meetProvider.refreshMeets();

      if (mounted) {
        setState(() => _isJoining = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You have joined this meet!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _isJoining = false);
      _handleError('Error joining meet: $e');
    } finally {
      setState(() {
        _isJoining = false;
      });
    }
  }

  Future<void> _leaveMeet(Meet meet) async {
    if (!mounted) return;

    setState(() => _isJoining = true);
    try {
      final meetProvider = Provider.of<MeetProvider>(context, listen: false);
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.uid;

      if (userId == null) throw Exception('Not authenticated');

      await meetProvider.addUserToLeftField(meet.id, userId);
      await meetProvider.leaveMeet(meet.id, userId);

      // Remove the chat from local storage when user leaves meet
      // This is the WhatsApp-style behavior - chats persist until you leave
      try {
        if (ServiceLocator.isInitialized && meet.chatId.isNotEmpty) {
          await persistentChatService.removeChatForUser(meet.chatId, userId);
          print(
              'Removed chat ${meet.chatId} from local storage (user left meet)');
        }
      } catch (e) {
        print('Warning: Could not remove chat from local storage: $e');
        // Don't fail the leave operation if chat removal fails
      }

      final updatedMeet = await meetProvider.fetchMeetById(meet.id);
      print(
          'After leave - Meet participant IDs: ${updatedMeet?.participantIds}');
      if (mounted && updatedMeet != null) {
        setState(() {
          _meet = updatedMeet;
        });
      }
      await userProvider.loadUserMeets();

      if (mounted) {
        setState(() => _isJoining = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You have left this meet'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _isJoining = false);
      _handleError('Error leaving meet: $e');
    }
  }

  Future<void> _navigateToMeetChat(Meet meet) async {
    if (!mounted) return;

    try {
      String chatId = meet.chatId;

      // Create chat object with current meet participant data
      final currentChat = Chat(
        id: chatId,
        meetId: meet.id,
        meetTitle: meet.title,
        meetType: meet.type,
        participantIds: meet.participantIds, // Use current meet participants
        lastMessage: '',
        lastMessageTime: DateTime.now(),
        unreadCount: 0,
      );

      // Update the persistent storage with current participant information
      // This ensures the cached data stays synchronized with meet changes
      try {
        if (ServiceLocator.isInitialized) {
          // Update the chat with current participant data in local storage
          await persistentChatService.updateMeetChatParticipants(
              chatId, currentChat);
          // Also refresh from server to ensure we have the latest data
          await persistentChatService.refreshChatParticipants(chatId, meet.id);
        }
      } catch (e) {
        print('Warning: Could not update chat participants in storage: $e');
        // Continue anyway - this is just a sync optimization
      }

      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatDetailScreen(
              chatId: chatId,
              chat: currentChat,
            ),
          ),
        );
      }
    } catch (e) {
      _handleError('Error accessing chat: $e');
    }
  }

  void _handleNotificationToggle(bool value) async {
    if (!mounted) return;

    final meetProvider = Provider.of<MeetProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.uid;

    if (userId == null || _meet == null) return;

    try {
      final success = value
          ? await meetProvider.registerForAvailabilityNotification(
              _meet!.id, userId)
          : await meetProvider.unregisterFromAvailabilityNotification(
              _meet!.id, userId);

      if (mounted && success) {
        setState(() => _notifyWhenAvailable = value);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(value
                ? 'You\'ll be notified when a spot opens up'
                : 'Notification canceled'),
            backgroundColor: value ? Colors.green : Colors.grey,
          ),
        );
      }
    } catch (e) {
      _handleError('Failed to update notification settings');
    }
  }

  Future<void> _endMeet() async {
    if (_meet == null || !mounted) return;

    // Show confirmation dialog
    final shouldEnd = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End Meet'),
        content: Text(
            'Are you sure you want to end "${_meet!.title}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('End Meet'),
          ),
        ],
      ),
    );

    if (shouldEnd != true || !mounted) return;

    setState(() => _isEndingMeet = true);

    try {
      final meetProvider = Provider.of<MeetProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.uid;

      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Check if user is the creator
      if (_meet!.creatorId != userId) {
        throw Exception('Only the creator can end this meet');
      }

      // Create updated meet with inactive status
      final updatedMeet = _meet!.copyWith(
        meetStatus: 'inactive',
      );

      // Update meet using the provider (which handles authentication properly)
      final success = await meetProvider.updateMeet(updatedMeet);

      if (!success) {
        throw Exception('Failed to update meet status');
      }

      // Force refresh all provider data to ensure consistency
      await meetProvider.refreshMeets();

      // Also refresh user provider data
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      await userProvider.loadUserMeets();

      // Reload meet details to reflect the change
      await _loadMeetDetails();

      debugPrint('Meet ${_meet!.id} status updated to inactive');
      debugPrint('Updated meet status in UI: ${_meet?.meetStatus}');

      if (mounted) {
        setState(() => _isEndingMeet = false);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Meet has been ended successfully'),
            backgroundColor: Colors.green,
          ),
        );

        // Navigate back to previous screen with a result to indicate refresh is needed
        Navigator.of(context).pop('meet_ended');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isEndingMeet = false);

        // Provide more specific error messages
        String errorMessage = 'Failed to end meet';
        if (e.toString().contains('42501')) {
          errorMessage =
              'Permission denied. Only the meet creator can end this meet.';
        } else if (e.toString().contains('authentication')) {
          errorMessage = 'Authentication required. Please log in again.';
        } else {
          errorMessage = 'Failed to end meet: ${e.toString()}';
        }

        _handleError(errorMessage);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        appBar: ConsistentAppBar(
          title: 'Loading Meet',
          actions: [],
        ),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null || _meet == null) {
      return Scaffold(
        appBar: const ConsistentAppBar(
          title: 'Meet Details',
        ),
        body: Center(
          child: Text(_errorMessage ?? 'Meet not found'),
        ),
      );
    }

    final authProvider = Provider.of<AuthProvider>(context);
    final currentUserId = authProvider.user?.uid ?? '';
    final isCreator = _meet!.isCreator(currentUserId);

    return Scaffold(
      appBar: ConsistentAppBar(
        title: 'Meet Details',
        actions: [
          if (isCreator && _meet!.meetStatus == 'active')
            IconButton(
              icon: _isEndingMeet
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Icon(Icons.stop_circle),
              onPressed: _isEndingMeet ? null : _endMeet,
              tooltip: _isEndingMeet ? 'Ending meet...' : 'End Meet',
            )
          else if (isCreator && _meet!.meetStatus == 'inactive')
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () => showDialog(
                context: context,
                builder: (context) => DeleteMeetDialog(meetId: _meet!.id),
              ),
              tooltip: 'Delete Meet',
            ),
        ],
      ),
      body: _buildMeetContent(_meet!, currentUserId),
    );
  }
}

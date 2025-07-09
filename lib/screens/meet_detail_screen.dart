import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:the_meet_app/providers/user_provider.dart';
import 'package:the_meet_app/screens/meet_map_screen.dart';
import 'package:the_meet_app/services/service_locator.dart';
import 'package:the_meet_app/services/user_cache_service.dart';
import 'package:the_meet_app/pages/messages/messages_page.dart';
import 'package:the_meet_app/widgets/navigation/consistent_app_bar.dart';
import 'package:the_meet_app/widgets/common/styled_badge.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:add_2_calendar/add_2_calendar.dart';

class MeetDetailScreen extends StatefulWidget {
  final String meetId;

  const MeetDetailScreen({
    super.key,
    required this.meetId,
  });

  @override
  State<MeetDetailScreen> createState() => _MeetDetailScreenState();
}

class _MeetDetailScreenState extends State<MeetDetailScreen> {
  Meet? _meet;
  bool _isLoading = true;
  String? _errorMessage;
  bool _notifyWhenAvailable = false;
  bool _isJoining = false;
  bool _isLeaving = false;
  bool _isAddingToCalendar = false;
  late UserCacheService _userCacheService;
  
  @override
  void initState() {
    super.initState();
    _loadMeetDetails();
    _initUserCache();
  }

  Future<void> _initUserCache() async {
    final prefs = await SharedPreferences.getInstance();
    _userCacheService = UserCacheService(prefs);
  }

  Future<void> _loadMeetDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final meetProvider = Provider.of<MeetProvider>(context, listen: false);
      final meet = await meetProvider.fetchMeetById(widget.meetId);

      if (meet == null) {
        setState(() {
          _errorMessage = 'Meet not found';
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _meet = meet;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading meet details: $e';
        _isLoading = false;
      });
    }
  }


  String _getTimeRemaining(DateTime meetTime) {
    final now = DateTime.now();
    final difference = meetTime.difference(now);

    // If the meet has already started
    if (difference.isNegative) {
      return 'Started';
    }

    // If more than a day remains
    if (difference.inDays > 0) {
      return '${difference.inDays}d';
    }

    // If more than an hour remains
    if (difference.inHours > 0) {
      if (difference.inHours == 1) {
        // About an hour remaining
        return 'about 1h';
      }
      return '${difference.inHours}h';
    }

    // If more than a minute remains
    if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m';
    }

    // Less than a minute remains
    return 'Now';
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final currentUserId = authProvider.user?.uid ?? '';

    // Show loading indicator while data is being fetched
    if (_isLoading) {
      return Scaffold(
        appBar: const ConsistentAppBar(title: 'Loading Meet'),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF667eea), // Primary blue
                Color(0xFF764ba2), // Purple accent
              ],
            ),
          ),
          child: const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 60,
                  height: 60,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 4,
                    strokeCap: StrokeCap.round,
                  ),
                ),
                SizedBox(height: 24),
                Text(
                  "Loading meet details...",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Show error message if loading failed
    if (_errorMessage != null) {
      return Scaffold(
        appBar: const ConsistentAppBar(title: 'Error'),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                style: const TextStyle(fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF667eea),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _loadMeetDetails,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    // Get meet details
    final meet = _meet!;
    final isParticipant = meet.isParticipant(currentUserId);
    final isCreator = meet.isCreator(currentUserId);
    final isFull = meet.participantIds.length >= meet.maxParticipants;
    final timeRemaining = _getTimeRemaining(meet.time);

    // Determine icon and color based on meet type
    IconData typeIcon = Icons.group;
    Color typeColor = Colors.blueGrey;

    switch (meet.type.toLowerCase()) {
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

    return Scaffold(
      appBar: ConsistentAppBar(
        title: meet.title,
        actions: [
          if (isCreator)
            PopupMenuButton(
              icon: const Icon(Icons.more_vert, color: Colors.white),
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 20),
                      SizedBox(width: 8),
                      Text('Edit Meet'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, size: 20, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Delete Meet', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
              onSelected: (value) {
                if (value == 'edit') {
                  // Navigate to edit screen
                  // Navigator.push(context, MaterialPageRoute(builder: (context) => EditMeetScreen(meet: meet)));
                } else if (value == 'delete') {
                  _showDeleteConfirmation(context, meet);
                }
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Meet image with bottom rounded corners only and no gradient overlay
            ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              child: Stack(
                children: [
                  Container(
                    height: 250,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      image: meet.isDefaultImage
                          ? DecorationImage(
                              image: AssetImage(meet.displayImageUrl),
                              fit: BoxFit.cover,
                              colorFilter: ColorFilter.mode(
                                typeColor.withOpacity(0.1),
                                BlendMode.overlay,
                              ),
                            )
                          : DecorationImage(
                              image: NetworkImage(meet.displayImageUrl),
                              fit: BoxFit.cover,
                              colorFilter: ColorFilter.mode(
                                typeColor.withOpacity(0.1),
                                BlendMode.overlay,
                              ),
                              onError: (error, stackTrace) => const AssetImage(
                                  'assets/images/meet_images/default.jpg'),
                            ),
                    ),
                    child: meet.displayImageUrl.isEmpty
                        ? Center(
                            child: Icon(
                              typeIcon,
                              size: 100,
                              color: Colors.white.withOpacity(0.4),
                            ),
                          )
                        : null,
                  ),

                  // Badges overlay at the bottom of the image
                  Positioned(
                    bottom: 16,
                    left: 16,
                    right: 16,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        // Type badge
                        _buildBadge(
                          icon: typeIcon,
                          text: meet.type,
                          backgroundColor: typeColor,
                        ),

                        const SizedBox(width: 8),

                        // Status badge
                        _buildBadge(
                          icon: isFull
                              ? Icons.do_not_disturb
                              : Icons.check_circle,
                          text: isFull ? 'Full' : 'Open',
                          backgroundColor: isFull ? Colors.red : Colors.green,
                        ),

                        const SizedBox(width: 8),

                        // Time remaining badge
                        _buildBadge(
                          icon: Icons.access_time,
                          text: "Starts in: $timeRemaining",
                          backgroundColor: typeColor,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Meet details
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),

                  // Title with enhanced styling
                  Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      meet.title,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        height: 1.2,
                        letterSpacing: -0.5,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Creator name with action buttons inline
                  FutureBuilder(
                    future: _getUserName(meet.creatorId),
                    builder: (context, snapshot) {
                      final authProvider = Provider.of<AuthProvider>(context, listen: false);
                      final currentUserId = authProvider.user?.uid ?? '';
                      final isCurrentUserCreator = meet.creatorId == currentUserId;
                      final creatorName = snapshot.data ?? 'Unknown User';
                      final displayName = isCurrentUserCreator ? "$creatorName (you)" : creatorName;
                      return Row(
                        children: [
                          // Creator info
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: isCurrentUserCreator 
                                      ? Colors.teal.shade600 
                                      : typeColor.withOpacity(0.8),
                                  child: Text(
                                    creatorName.isNotEmpty
                                        ? creatorName[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Hosted by',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    Text(
                                      displayName,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[800],
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const Spacer(),

                          // Chat button
                          Container(
                            margin: const EdgeInsets.only(right: 8),
                            height: 36,
                            child: ElevatedButton.icon(
                              onPressed: (isCreator || isParticipant)
                                  ? () => _navigateToMeetChat(context, meet)
                                  : null, // Disabled if not joined
                              icon: const Icon(Icons.chat_bubble_outline,
                                  size: 16),
                              label: const Text("Chat"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: (isCreator || isParticipant)
                                    ? Colors.white
                                    : Colors.grey.shade200,
                                foregroundColor: (isCreator || isParticipant)
                                    ? typeColor
                                    : Colors.grey,
                                elevation: 2,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 0),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(
                                    color: (isCreator || isParticipant)
                                        ? typeColor.withOpacity(0.3)
                                        : Colors.grey.withOpacity(0.2),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Join/Leave button
                          SizedBox(
                            height: 36,
                            child: ElevatedButton.icon(
                              onPressed: isCreator || _isJoining || _isLeaving
                                  ? null
                                  : (isParticipant
                                      ? () => _leaveMeet(
                                          context, meet, currentUserId)
                                      : isFull
                                          ? null
                                          : () => _joinMeet(
                                              context, meet, currentUserId)),
                              icon: Icon(
                                isCreator
                                    ? Icons.stars
                                    : isParticipant
                                        ? Icons.logout
                                        : isFull
                                            ? Icons.block
                                            : Icons.login,
                                size: 16,
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isParticipant
                                    ? Colors.red.shade600
                                    : typeColor,
                                disabledBackgroundColor: Colors.grey.shade400,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 0),
                                minimumSize: const Size(80, 36),
                                elevation: 4,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                shadowColor:
                                    (isParticipant ? Colors.red : typeColor)
                                        .withOpacity(0.5),
                              ),
                              label: _isJoining || _isLeaving
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                                Colors.white),
                                      ),
                                    )
                                  : Text(
                                      isCreator
                                          ? 'Host'
                                          : isParticipant
                                              ? 'Leave'
                                              : isFull
                                                  ? 'Full'
                                                  : 'Join',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  // Time and location info cards
                  // Date & Time info card
                  _buildInfoCardWithColor(
                    icon: Icons.calendar_today,
                    title: 'Date & Time',
                    content: '',
                    colorScheme: Colors.blue,
                    customContent: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          DateFormat('EEEE, MMMM d, yyyy • h:mm a')
                              .format(meet.time),
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Add to Calendar button
                        SizedBox(
                          width: double.infinity,
                          height: 40,
                          child: ElevatedButton.icon(
                            onPressed: _isAddingToCalendar 
                              ? null 
                              : () async {
                                  setState(() => _isAddingToCalendar = true);
                                  await _addToCalendar(meet);
                                  setState(() => _isAddingToCalendar = false);
                                },
                            icon: _isAddingToCalendar 
                              ? const SizedBox(
                                  width: 18, 
                                  height: 18, 
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.event_available, color: Colors.white, size: 18),
                            label: Text(
                              _isAddingToCalendar ? 'Adding...' : 'Add to Calendar',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue.shade600,
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Location info card with integrated map button
                  _buildInfoCardWithColor(
                    icon: Icons.location_on,
                    title: 'Location',
                    content: meet.location,
                    colorScheme: Colors.green,
                    customContent: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          meet.location,
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Integrated map button
                        SizedBox(
                          width: double.infinity,
                          height: 40,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => MeetMapScreen(meet: meet),
                                ),
                              );
                            },
                            icon: const Icon(Icons.map, color: Colors.white, size: 18),
                            label: const Text(
                              'View on Map & Get Directions',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade600,
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Participant count with enhanced styling
                  _buildInfoCardWithColor(
                    icon: Icons.people,
                    title: 'Participants',
                    content: '',
                    colorScheme: Colors.purple,
                    customContent: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: (meet.participantIds.length >=
                                    meet.maxParticipants)
                                ? Colors.red.shade100
                                : Colors.green.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${meet.participantIds.length}/${meet.maxParticipants}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: (meet.participantIds.length >=
                                      meet.maxParticipants)
                                  ? Colors.red.shade800
                                  : Colors.green.shade800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'people have joined',
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Notify when available toggle (only show if meet is full and user isn't participating)
                  if (isFull && !isParticipant && !isCreator)
                    _buildNotificationToggleCard(meet, currentUserId),

                  const SizedBox(height: 8),

                  // Description with enhanced styling
                  _buildAboutSection(meet, typeColor),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // UI Helper Methods - For cleaner, DRY code

  // Helper method to build badges with consistent styling using our new StyledBadge widget
  Widget _buildBadge({
    required IconData icon,
    required String text,
    Color? backgroundColor,
    bool useMinSize = true,
  }) {
    final color = backgroundColor ?? Colors.black;

    return StyledBadge(
      color: color,
      icon: icon,
      text: text,
      useMinSize: useMinSize,
    );
  }

  // All helper methods are now organized and combined

  // Helper method to build info cards with MaterialColor
  Widget _buildInfoCardWithColor({
    required IconData icon,
    required String title,
    required String content,
    required MaterialColor colorScheme,
    Widget? customContent,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.shade100),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: colorScheme.shade200.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              icon,
              color: colorScheme.shade700,
              size: 22,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: colorScheme.shade800,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                customContent ??
                    Text(
                      content,
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 15,
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Helper method to build the About section
  Widget _buildAboutSection(Meet meet, Color typeColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                color: typeColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'About This Meet',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            meet.description.isNotEmpty
                ? meet.description
                : 'No description provided.',
            style: TextStyle(
              fontSize: 16,
              height: 1.5,
              color:
                  meet.description.isEmpty ? Colors.grey : Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }

  // Helper method for notification toggle
  Widget _buildNotificationToggleCard(Meet meet, String currentUserId) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.amber.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.amber.shade200),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.amber.shade200.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                Icons.notifications_active,
                size: 20,
                color: Colors.amber.shade700,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Notify me when a spot opens up',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Switch(
              value: _notifyWhenAvailable,
              onChanged: _handleNotificationToggle,
            ),
          ],
        ),
      ),
    );
  }

  // Extract notification logic to separate method
  void _handleNotificationToggle(bool value) {
    final meetProvider = Provider.of<MeetProvider>(context, listen: false);
    final currentUserId =
        Provider.of<AuthProvider>(context, listen: false).user?.uid ?? '';
    final meet = _meet!;

    if (value) {
      // Register for notifications
      meetProvider
          .registerForAvailabilityNotification(meet.id, currentUserId)
          .then((success) {
        if (success) {
          setState(() {
            _notifyWhenAvailable = true;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You\'ll be notified when a spot opens up'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to register for notifications'),
              backgroundColor: Colors.red,
            ),
          );
        }
      });
    } else {
      // Unregister from notifications
      meetProvider
          .unregisterFromAvailabilityNotification(meet.id, currentUserId)
          .then((success) {
        if (success) {
          setState(() {
            _notifyWhenAvailable = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Notification canceled'),
              backgroundColor: Colors.grey,
            ),
          );
        }
      });
    }
  }



  Future<String> _getUserName(String userId) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final currentUserId = authProvider.user?.uid ?? '';
      
      // If the creator is the current user, use cached data first if available
      if (userId == currentUserId && _userCacheService.hasCache()) {
        final cachedUser = _userCacheService.getCachedUserData();
        if (cachedUser != null) {
          print('Using cached user data for creator name');
          return cachedUser.displayName;
        }
      }

      // Fallback to fetching from the server
      final user = await authService.getUserById(userId);
      return user?.displayName ?? 'User';
    } catch (e) {
      print('Error fetching user name: $e');
      return 'User';
    }
  }

  void _joinMeet(BuildContext context, Meet meet, String userId) {
    setState(() {
      _isJoining = true;
    });

    final meetProvider = Provider.of<MeetProvider>(context, listen: false);
    final userProvider = Provider.of<UserProvider>(context, listen: false);

    meetProvider.joinMeet(meet.id, userId).then((_) async {
      // Refresh the meet details
      _loadMeetDetails();

      // Update user's participating meets
      userProvider.loadUserMeets();

      // Force cache refresh on next fetch
      await meetProvider.refreshMeets();

      // Get the updated meet with the user included in participants
      meetProvider.fetchMeetById(meet.id).then((updatedMeet) {
        if (updatedMeet != null) {
          // Create/update chat for the meet and ensure this user is included
          _createMeetChat(updatedMeet);

          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You have joined this meet!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      });

      setState(() {
        _isJoining = false;
      });
    }).catchError((error) {
      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error joining meet: $error'),
          backgroundColor: Colors.red,
        ),
      );

      setState(() {
        _isJoining = false;
      });
    });
  }

  void _leaveMeet(BuildContext context, Meet meet, String userId) {
    setState(() {
      _isLeaving = true;
    });

    final meetProvider = Provider.of<MeetProvider>(context, listen: false);
    final userProvider = Provider.of<UserProvider>(context, listen: false);

    // Add user to the "left" field before removing them from participants
    meetProvider.addUserToLeftField(meet.id, userId).then((_) {
      // Continue to remove from participants
      meetProvider.leaveMeet(meet.id, userId).then((_) {
        // Refresh the meet details
        _loadMeetDetails();

        // Update user's participating meets
        userProvider.loadUserMeets();

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You have left this meet'),
            backgroundColor: Colors.green,
          ),
        );

        setState(() {
          _isLeaving = false;
        });
      }).catchError((error) {
        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error leaving meet: $error'),
            backgroundColor: Colors.red,
          ),
        );

        setState(() {
          _isLeaving = false;
        });
      });
    }).catchError((error) {
      // Show error message for adding to left field
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error leaving meet: $error'),
          backgroundColor: Colors.red,
        ),
      );

      setState(() {
        _isLeaving = false;
      });
    });
  }

  Future<void> _createMeetChat(Meet meet) async {
    try {
      // Create chat for the meet using the chat service
      final chatId = await chatService.createMeetChat(meet);

      if (chatId != null && chatId.isNotEmpty) {
        // Update the meet with the chat ID in Firestore
        final meetProvider = Provider.of<MeetProvider>(context, listen: false);
        await meetProvider.updateMeetChatId(meet.id, chatId);

        print('Chat created and linked to meet successfully: $chatId');
      } else {
        print('Failed to create chat - chatId is null or empty');
      }
    } catch (e) {
      print('Error creating chat for meet: $e');
      // We don't show UI error here since it's not critical for the user
    }
  }

  void _navigateToMeetChat(BuildContext context, Meet meet) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final currentUserId = authProvider.user?.uid ?? '';
    final isParticipant = meet.isParticipant(currentUserId);
    final isCreator = meet.isCreator(currentUserId);

    // Only allow access to the chat if the user has joined the meet or is the creator
    if (isParticipant || isCreator) {
      try {
        // Create or get the chat for this meet
        chatService.createMeetChat(meet).then((chatId) {
          if (chatId != null && chatId.isNotEmpty) {
            // Update the meet with the chat ID in Firestore
            final meetProvider =
                Provider.of<MeetProvider>(context, listen: false);
            meetProvider.updateMeetChatId(meet.id, chatId).then((_) {
              if (mounted) {
                // Navigate to the chat using the chat ID
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MessagesScreen(
                      initialChatId: chatId,
                      initialMeetId: meet.id,
                    ),
                  ),
                );
              }
            });
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Failed to load chat. Please try again.'),
                backgroundColor: Colors.red,
              ),
            );
          }
        });
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } else {
      // Show a toast message if the user hasn't joined
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Join the meet to view the meet\'s chat'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  void _showDeleteConfirmation(BuildContext context, Meet meet) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Meet?'),
        content: const Text(
          'This will permanently delete this meet and remove it for all participants. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteMeet(context, meet);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _deleteMeet(BuildContext context, Meet meet) {
    final meetProvider = Provider.of<MeetProvider>(context, listen: false);

    meetProvider.deleteMeet(meet.id).then((_) {
      // Show success message and navigate back
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Meet deleted successfully'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    }).catchError((error) {
      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting meet: $error'),
          backgroundColor: Colors.red,
        ),
      );
    });
  }

  // Method to add the meet to device calendar
  Future<void> _addToCalendar(Meet meet) async {
    try {
      // Create the event object
      final Event event = Event(
        title: meet.title,
        description: meet.description,
        location: meet.location,
        startDate: meet.time,
        endDate: meet.time.add(const Duration(hours: 2)), // Default duration of 2 hours
        allDay: false,
        // Add iOS specific parameters
        iosParams: const IOSParams(
          reminder: Duration(minutes: 30), // 30 minutes reminder
        ),
        // Add Android specific parameters
        androidParams: const AndroidParams(
          emailInvites: [], // Can be populated with participant emails if available
        ),
      );
      
      // Check for calendar permissions on Android (iOS handles this internally)
      if (await Permission.calendar.status != PermissionStatus.granted) {
        // Request permission
        final status = await Permission.calendar.request();
        if (status != PermissionStatus.granted) {
          // Permission denied
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Calendar permission is required to add events'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
          return;
        }
      }
      
      // Try to add the event to the calendar with specific error handling
      bool result;
      try {
        print('Attempting to add event to calendar...');
        result = await Add2Calendar.addEvent2Cal(event);
        print('Calendar result: $result');
      } catch (calendarError) {
        print('Calendar specific error: $calendarError');
        
        // Show calendar details in a dialog as fallback
        await showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: const Text('Add to Calendar'),
              content: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Event: ${meet.title}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('When: ${DateFormat('EEE, MMM d, yyyy • h:mm a').format(meet.time)}'),
                    const SizedBox(height: 4),
                    const Text('Duration: 2 hours'),
                    const SizedBox(height: 8),
                    Text('Location: ${meet.location}'),
                    const SizedBox(height: 8),
                    Text('Description: ${meet.description}'),
                    const SizedBox(height: 16),
                    const Text(
                      'Note: The calendar integration encountered an issue. '
                      'Please add this event to your calendar manually.',
                      style: TextStyle(fontStyle: FontStyle.italic, color: Colors.red, fontSize: 12),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
        return;
      }
      
      if (result) {
        // Event was added successfully
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Event added to calendar'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      } else {
        // User may have cancelled the operation
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Calendar event was not added'),
            backgroundColor: Colors.grey,
            duration: Duration(seconds: 2),
          ),
        );
      }
      
    } catch (e) {
      // Handle any general errors
      print('Error processing calendar event: $e');
      
      // Show user-friendly error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Unable to add event to calendar. Please try again.'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: 'Details',
            textColor: Colors.white,
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Error Details'),
                  content: Text(e.toString()),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );
    }
  }
}

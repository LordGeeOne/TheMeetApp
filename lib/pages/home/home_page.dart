import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:the_meet_app/providers/user_provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/providers/safewalk_provider.dart';
import 'package:the_meet_app/widgets/home_screen_widgets/home_art_card.dart';
import 'package:the_meet_app/widgets/home_screen_widgets/quick_actions.dart';
import 'package:the_meet_app/widgets/home_screen_widgets/upcoming_meets.dart';
import 'package:the_meet_app/widgets/home_screen_widgets/happening_near_you.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  final _supabase = Supabase.instance.client;
  List<Meet> _activeUserMeets = [];
  Timer? _refreshTimer;
  DateTime? _lastFullRefresh;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _loadData();
    _startPeriodicRefresh();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _startPeriodicRefresh() {
    // Increased interval to 60 seconds for better performance
    // Only do lightweight updates, full refresh less frequently
    _refreshTimer = Timer.periodic(const Duration(seconds: 60), (timer) {
      if (mounted && !_isRefreshing) {
        final now = DateTime.now();

        // Full refresh every 5 minutes, lightweight refresh otherwise
        if (_lastFullRefresh == null ||
            now.difference(_lastFullRefresh!).inMinutes >= 5) {
          _loadData();
        } else {
          _refreshTimeBasedData();
        }
      }
    });
  }

  Future<void> _refreshTimeBasedData() async {
    // Prevent multiple simultaneous refreshes
    if (_isRefreshing) return;

    _isRefreshing = true;
    try {
      // Only refresh time-sensitive data without full reload
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user != null && mounted) {
        await _loadActiveUserMeets(authProvider.user!.uid);
      }
    } finally {
      _isRefreshing = false;
    }
  }

  // Public method to refresh data (can be called from other screens)
  Future<void> refreshHomeData() async {
    await _loadData();
  }

  Future<void> _loadData() async {
    // Prevent multiple simultaneous loads
    if (_isRefreshing) return;

    _isRefreshing = true;
    _lastFullRefresh = DateTime.now();

    try {
      debugPrint('=== HOME SCREEN LOADING DATA ===');
      final meetProvider = Provider.of<MeetProvider>(context, listen: false);
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      debugPrint('Auth user: ${authProvider.user?.uid}');
      debugPrint('Auth user email: ${authProvider.user?.email}');

      if (authProvider.user != null) {
        // Run operations in parallel where possible for better performance
        await Future.wait([
          userProvider.loadUserData(authProvider.user!.uid),
          meetProvider.refreshMeets(),
        ]);

        // These depend on the above, so run sequentially
        await userProvider.loadUserMeets();
        await _loadActiveUserMeets(authProvider.user!.uid);

        debugPrint('=== DATA LOADING COMPLETE ===');
        debugPrint('Final active meets count: ${_activeUserMeets.length}');
      } else {
        debugPrint('No authenticated user found');
      }
    } finally {
      _isRefreshing = false;
    }
  }

  Future<void> _loadActiveUserMeets(String userId) async {
    try {
      debugPrint('=== LOADING ACTIVE USER MEETS ===');
      debugPrint('User ID: $userId');
      debugPrint(
          'Query: SELECT * FROM meets WHERE creator_id = $userId AND status = active');

      // Optimize query by limiting results and adding time filter to reduce data transfer
      final oneDayAgo = DateTime.now().subtract(const Duration(days: 1));

      final response = await _supabase
          .from('meets')
          .select(
              'id, title, description, location, latitude, longitude, meet_time, type, max_participants, creator_id, image_url, chat_id, status')
          .eq('creator_id', userId)
          .eq('status', 'active')
          .gte('meet_time', oneDayAgo.toIso8601String())
          .order('meet_time', ascending: true)
          .limit(20); // Limit to prevent excessive data loading

      debugPrint('Raw database response: $response');
      debugPrint('Response type: ${response.runtimeType}');
      debugPrint('Response length: ${(response as List).length}');

      final List<Meet> meets = [];
      for (final data in response) {
        try {
          debugPrint(
              'Processing meet data: ${data['id']} - Status: ${data['status']}');
          final meet = Meet.fromMap(data, data['id']);
          meets.add(meet);
          debugPrint(
              'Successfully parsed meet: ${meet.title} (${meet.id}) - meetStatus: ${meet.meetStatus}');
        } catch (e) {
          debugPrint('Error parsing meet ${data['id']}: $e');
        }
      }

      debugPrint('Total active meets loaded: ${meets.length}');
      for (final meet in meets) {
        debugPrint(
            '  - ${meet.title} at ${meet.time} (DB Status: active, Model Status: ${meet.meetStatus}, Type: ${meet.type})');
      }

      // Update SafeWalk provider based on active SafeWalk meets that have started but not expired
      final safewalkProvider =
          Provider.of<SafewalkProvider>(context, listen: false);
      final now = DateTime.now();
      final hasActiveSafeWalk = meets.any((meet) {
        if (meet.type != 'SafeWalk') return false;

        final meetStartTime = meet.time;
        final meetEndTime = meetStartTime.add(const Duration(hours: 1));

        // SafeWalk is active if it has started but hasn't expired yet
        return meetStartTime.isBefore(now) && meetEndTime.isAfter(now);
      });
      debugPrint(
          'Has active (started but not expired) SafeWalk meets: $hasActiveSafeWalk');
      safewalkProvider.setActive(hasActiveSafeWalk);

      if (mounted) {
        setState(() {
          _activeUserMeets = meets;
        });
        debugPrint(
            'State updated with ${_activeUserMeets.length} active meets');
        debugPrint(
            'SafeWalk provider updated - isActive: ${safewalkProvider.isActive}');
      }
    } catch (e) {
      debugPrint('Error loading active user meets: $e');
      debugPrint('Error type: ${e.runtimeType}');
      if (mounted) {
        setState(() {
          _activeUserMeets = [];
        });
      }
    }
  }

  void _showSavedMeetsDialog() {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final customTheme = themeProvider.currentCustomTheme;

    // Get colors from theme or use defaults
    final accentColor = customTheme?.colorCategories['Primary Colors']
            ?['Accent Color'] ??
        Colors.pinkAccent;
    final disabledColor = customTheme?.colorCategories['Text Colors']
            ?['Text Disabled'] ??
        Colors.grey;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Saved Meets'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.favorite, size: 64, color: accentColor),
            const SizedBox(height: 16),
            const Text(
              'Save meets you\'re interested in for easier access later.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              'This feature will be available in the next update.',
              style:
                  TextStyle(fontStyle: FontStyle.italic, color: disabledColor),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              foregroundColor: accentColor,
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meetProvider = Provider.of<MeetProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final safewalkProvider = Provider.of<SafewalkProvider>(context);
    final userId = authProvider.user?.uid ?? '';

    // Helper function to determine if a meet should be included in upcoming meets
    bool shouldIncludeInUpcoming(Meet meet) {
      // Always include future meets
      if (meet.time.isAfter(DateTime.now())) {
        return true;
      }

      // Include SafeWalk meets that have active status (even if past their scheduled time)
      if (meet.type == 'SafeWalk' && meet.meetStatus == 'active') {
        // Check if this SafeWalk involves the current user
        return meet.isParticipant(userId) || meet.isCreator(userId);
      }

      return false;
    }

    // Special helper for active meets from database - these should always be included if user is creator
    bool shouldIncludeActiveDbMeet(Meet meet) {
      // For database meets with status='active', include them regardless of time
      // since they were specifically queried as active
      return meet.isCreator(userId);
    }

    // Debug output for upcoming meets processing
    debugPrint('=== PROCESSING UPCOMING MEETS ===');
    debugPrint('Current user ID: $userId');
    debugPrint('Current time: ${DateTime.now()}');
    debugPrint('SafeWalk active: ${safewalkProvider.isActive}');

    // Combine created and participating meets for "Your Upcoming Meets"
    final userCreatedMeets =
        userProvider.createdMeets.where(shouldIncludeInUpcoming).toList();
    final userParticipatingMeets =
        userProvider.participatingMeets.where(shouldIncludeInUpcoming).toList();

    debugPrint('User created meets (filtered): ${userCreatedMeets.length}');
    for (final meet in userCreatedMeets) {
      debugPrint('  - ${meet.title} at ${meet.time}');
    }

    debugPrint(
        'User participating meets (filtered): ${userParticipatingMeets.length}');
    for (final meet in userParticipatingMeets) {
      debugPrint('  - ${meet.title} at ${meet.time}');
    }

    // Add active meets from database (all status='active' meets where user is creator)
    final activeUserMeetsFiltered =
        _activeUserMeets.where(shouldIncludeActiveDbMeet).toList();

    debugPrint('Active user meets from DB (total): ${_activeUserMeets.length}');
    for (final meet in _activeUserMeets) {
      debugPrint(
          '  - ${meet.title} at ${meet.time} (passes standard filter: ${shouldIncludeInUpcoming(meet)}, passes active DB filter: ${shouldIncludeActiveDbMeet(meet)})');
    }

    debugPrint(
        'Active user meets (filtered): ${activeUserMeetsFiltered.length}');
    for (final meet in activeUserMeetsFiltered) {
      debugPrint('  - ${meet.title} at ${meet.time}');
    }

    final upcomingMeets = (userCreatedMeets.isNotEmpty ||
            userParticipatingMeets.isNotEmpty ||
            activeUserMeetsFiltered.isNotEmpty)
        ? [
            ...userCreatedMeets,
            ...userParticipatingMeets,
            ...activeUserMeetsFiltered
          ]
        : meetProvider.upcomingMeets
            .where((meet) =>
                shouldIncludeInUpcoming(meet) &&
                (meet.isParticipant(userId) || meet.isCreator(userId)))
            .toList();

    debugPrint(
        'Combined upcoming meets (before deduplication): ${upcomingMeets.length}');

    // Sort by time (soonest first) and remove duplicates
    final uniqueUpcomingMeets = <String, Meet>{};
    for (final meet in upcomingMeets) {
      uniqueUpcomingMeets[meet.id] = meet;
    }
    final sortedUpcomingMeets = uniqueUpcomingMeets.values.toList()
      ..sort((a, b) => a.time.compareTo(b.time));

    debugPrint('Final sorted upcoming meets: ${sortedUpcomingMeets.length}');
    for (final meet in sortedUpcomingMeets) {
      debugPrint('  - ${meet.title} at ${meet.time} (Type: ${meet.type})');
    }

    // Filter nearby meets to exclude ones the user has already joined
    final filteredNearbyMeets = meetProvider.nearbyMeets.where((meet) {
      // Exclude if user is a participant or creator
      return !meet.isParticipant(userId) && !meet.isCreator(userId);
    }).toList();

    // Get theme provider to access custom colors
    final themeProvider = Provider.of<ThemeProvider>(context);
    final customTheme = themeProvider.currentCustomTheme;

    return Scaffold(
      backgroundColor: customTheme?.colorCategories['Background Colors']
              ?['Scaffold Background'] ??
          const Color(0xFFF8F9FA),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ArtCard(),
                QuickActions(onSavedPressed: _showSavedMeetsDialog),
                const SizedBox(height: 40),
                UpcomingMeets(
                  upcomingMeets: sortedUpcomingMeets,
                  isLoading: meetProvider.isLoading || userProvider.isLoading,
                  showShimmer: false,
                ),
                const SizedBox(height: 32),
                HappeningNearYou(
                  nearbyMeets: filteredNearbyMeets,
                  isLoading: meetProvider.isLoading,
                  showShimmer: false,
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:the_meet_app/providers/user_provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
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
  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final meetProvider = Provider.of<MeetProvider>(context, listen: false);
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    if (authProvider.user != null) {
      await userProvider.loadUserData(authProvider.user!.uid);
      await meetProvider.refreshMeets();
      await userProvider.loadUserMeets();
    }
  }

  void _showSavedMeetsDialog() {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final customTheme = themeProvider.currentCustomTheme;
    
    // Get colors from theme or use defaults
    final accentColor = customTheme?.colorCategories['Primary Colors']?['Accent Color'] 
        ?? Colors.pinkAccent;
    final disabledColor = customTheme?.colorCategories['Text Colors']?['Text Disabled'] 
        ?? Colors.grey;
    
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
              style: TextStyle(fontStyle: FontStyle.italic, color: disabledColor),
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
    final userId = authProvider.user?.uid ?? '';
    
    // Combine created and participating meets for "Your Upcoming Meets"
    final userCreatedMeets = userProvider.createdMeets.where((meet) => meet.time.isAfter(DateTime.now())).toList();
    final userParticipatingMeets = userProvider.participatingMeets.where((meet) => meet.time.isAfter(DateTime.now())).toList();
    
    final upcomingMeets = (userCreatedMeets.isNotEmpty || userParticipatingMeets.isNotEmpty)
        ? [...userCreatedMeets, ...userParticipatingMeets]
        : meetProvider.upcomingMeets.where((meet) => meet.isParticipant(userId) || meet.isCreator(userId)).toList();
    
    // Sort by time (soonest first) and remove duplicates
    final uniqueUpcomingMeets = <String, Meet>{};
    for (final meet in upcomingMeets) {
      uniqueUpcomingMeets[meet.id] = meet;
    }
    final sortedUpcomingMeets = uniqueUpcomingMeets.values.toList()
      ..sort((a, b) => a.time.compareTo(b.time));
    
    // Filter nearby meets to exclude ones the user has already joined
    final filteredNearbyMeets = meetProvider.nearbyMeets.where((meet) {
      // Exclude if user is a participant or creator
      return !meet.isParticipant(userId) && !meet.isCreator(userId);
    }).toList();
    
    // Get theme provider to access custom colors
    final themeProvider = Provider.of<ThemeProvider>(context);
    final customTheme = themeProvider.currentCustomTheme;
    
    return Scaffold(
      backgroundColor: customTheme?.colorCategories['Background Colors']?['Scaffold Background'] 
          ?? const Color(0xFFF8F9FA),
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

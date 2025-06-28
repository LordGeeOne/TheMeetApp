import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async'; 
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:the_meet_app/providers/user_provider.dart';
import 'package:the_meet_app/widgets/home_screen_widgets/home_art_card.dart';
import 'package:the_meet_app/widgets/home_screen_widgets/quick_actions.dart';
import 'package:the_meet_app/widgets/home_screen_widgets/upcoming_meets.dart';
import 'package:the_meet_app/widgets/home_screen_widgets/happening_near_you.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

// Changed to public (removed underscore) so MainNavigationBar can access it via GlobalKey
class HomeScreenState extends State<HomeScreen> {
  bool _showShimmer = true; // State to control shimmer visibility
  double _scrollOffset = 0.0; // Track scroll offset for ArtCard animation
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    
    // Add scroll listener for ArtCard animation
    _scrollController.addListener(() {
      setState(() {
        _scrollOffset = _scrollController.offset;
      });
    });
    
    // Refresh meet data and user data when the screen loads
    Future.microtask(() {
      final meetProvider = Provider.of<MeetProvider>(context, listen: false);
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      
      // First ensure we have the user's data
      if (authProvider.user != null && !userProvider.isLoaded) {
        userProvider.loadUserData(authProvider.user!.uid);
      }
      
      // Then load the meets data
      meetProvider.refreshMeets();
      userProvider.loadUserMeets();
    });

    // Delay shimmer for 0.2 seconds
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) {
        setState(() {
          _showShimmer = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    final meetProvider = Provider.of<MeetProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final userId = authProvider.user?.uid ?? '';
    
    // Getting upcoming and nearby meets using available properties
    final upcomingMeets = userProvider.participatingMeets.isNotEmpty 
      ? userProvider.participatingMeets 
      : meetProvider.upcomingMeets.where((meet) => meet.isParticipant(userId)).toList();
    
    final nearbyMeets = meetProvider.nearbyMeets;
    
    // Using style guide colors
    const backgroundLight = Color(0xFFF8F9FA);
    
    return Scaffold(
      backgroundColor: backgroundLight,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            final meetProvider = Provider.of<MeetProvider>(context, listen: false);
            await meetProvider.refreshMeets();
            return;
          },
          child: SingleChildScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Art Card - Purple gradient header with scroll animation
                ArtCard(scrollOffset: _scrollOffset),
                
                // Quick Actions Section
                QuickActions(
                  onSavedPressed: _showSavedMeetsDialog,
                ),

                const SizedBox(height: 40),
                
                // Upcoming Meets Section
                UpcomingMeets(
                  upcomingMeets: upcomingMeets,
                  isLoading: meetProvider.isLoading || userProvider.isLoading,
                  showShimmer: _showShimmer,
                ),
                
                const SizedBox(height: 32),
                
                // Nearby Meets Section
                HappeningNearYou(
                  nearbyMeets: nearbyMeets,
                  isLoading: meetProvider.isLoading,
                  showShimmer: _showShimmer,
                ),
                
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Function to show saved meets dialog
  void _showSavedMeetsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Saved Meets'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.favorite,
              size: 64,
              color: Colors.pinkAccent,
            ),
            SizedBox(height: 16),
            Text(
              'Save meets you\'re interested in for easier access later.',
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 16),
            Text(
              'This feature will be available in the next update.',
              style: TextStyle(
                fontStyle: FontStyle.italic,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

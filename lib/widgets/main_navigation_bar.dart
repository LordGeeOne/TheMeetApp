import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/config_provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:the_meet_app/screens/home_page.dart';
import 'package:the_meet_app/screens/messages_screen.dart';
import 'package:the_meet_app/screens/explore_screen.dart';
import 'package:the_meet_app/screens/profile_page.dart';
import 'package:the_meet_app/screens/create_meet_screen.dart';
import 'package:the_meet_app/screens/map_screen.dart';

class MainNavigationBar extends StatefulWidget {
  const MainNavigationBar({super.key});

  @override
  State<MainNavigationBar> createState() => _MainNavigationBarState();
}

class _MainNavigationBarState extends State<MainNavigationBar> {
  int _currentIndex = 0;
  
  // Controller for page view
  final PageController _pageController = PageController();
  
  // List of screen widgets
  final List<Widget> _screens = [
    const HomePage(),
    const ExploreScreen(),
    const SizedBox(), // Placeholder for create button
    const MessagesScreen(),
    const ProfilePage(),
  ];
  
  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final configProvider = Provider.of<ConfigProvider>(context);
    final meetProvider = Provider.of<MeetProvider>(context);
    
    // If the user is not logged in, redirect to login
    if (authProvider.user == null && !configProvider.isDemo) {
      // Use Future.microtask to avoid build phase errors
      Future.microtask(() {
        Navigator.pushReplacementNamed(context, '/login');
      });
      
      // Return loading screen while redirecting
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
    
    // Show demo banner when in demo mode
    final bool showDemoBanner = configProvider.isDemo;
    
    return Scaffold(
      body: PageView(
        controller: _pageController,
        onPageChanged: (index) {
          // Skip center button index
          if (index == 2) {
            _pageController.jumpToPage(_currentIndex);
            return;
          }
          setState(() {
            _currentIndex = index;
          });
        },
        children: _screens,
      ),
      
      // Demo mode banner
      appBar: showDemoBanner
          ? PreferredSize(
              preferredSize: const Size.fromHeight(32),
              child: Container(
                height: 32,
                color: Colors.amber,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.info_outline, size: 16),
                    const SizedBox(width: 8),
                    const Text(
                      'DEMO MODE',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        configProvider.toggleAppMode();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Switched to production mode'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 0),
                      ),
                      child: const Text(
                        'SWITCH TO PRODUCTION',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
      
      // Float action button (centered in bottom nav bar)
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Navigate to create meet screen
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreateMeetScreen(),
            ),
          );
        },
        backgroundColor: Theme.of(context).colorScheme.primary,
        elevation: 4,
        child: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      
      // Bottom navigation bar
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8.0,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            // Home tab
            _buildNavItem(0, Icons.home_outlined, Icons.home, 'Home'),
            
            // Explore tab
            _buildNavItem(1, Icons.explore_outlined, Icons.explore, 'Explore'),
            
            // Empty space for FAB
            const SizedBox(width: 40),
            
            // Messages tab
            _buildNavItem(3, Icons.chat_bubble_outline, Icons.chat_bubble, 'Messages'),
            
            // Profile tab
            _buildNavItem(4, Icons.person_outline, Icons.person, 'Profile'),
          ],
        ),
      ),
    );
  }
  
  Widget _buildNavItem(int index, IconData outlinedIcon, IconData filledIcon, String label) {
    final bool isSelected = _currentIndex == index;
    
    return InkWell(
      onTap: () {
        setState(() {
          _currentIndex = index;
          _pageController.jumpToPage(index);
        });
      },
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? filledIcon : outlinedIcon,
              color: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Colors.grey,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/config_provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:the_meet_app/screens/home_screen.dart';
import 'package:the_meet_app/screens/messages_screen.dart';
import 'package:the_meet_app/screens/explore_screen.dart';
import 'package:the_meet_app/screens/profile_page.dart';
import 'package:the_meet_app/screens/map_screen.dart';

class MainNavigationBar extends StatefulWidget {
  const MainNavigationBar({super.key});

  @override
  State<MainNavigationBar> createState() => _MainNavigationBarState();
}

class _MainNavigationBarState extends State<MainNavigationBar> {
  int _currentIndex = 0;
  
  // List of screen widgets - the order must match the bottom navigation bar
  final List<Widget> _screens = [
    const HomeScreen(),
    const ExploreScreen(),
    const MessagesScreen(),
    const ProfilePage(),
  ];
  
  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final configProvider = Provider.of<ConfigProvider>(context);
    final meetProvider = Provider.of<MeetProvider>(context);
    
    // If the user is not logged in, redirect to login
    if (authProvider.user == null) {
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
    
    return Scaffold(
      body: _screens[_currentIndex],
      
      // Bottom navigation bar (simple version without center FAB)
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentIndex,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            activeIcon: Icon(Icons.explore),
            label: 'Explore',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            activeIcon: Icon(Icons.chat_bubble),
            label: 'Messages',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/providers/user_provider.dart';
import 'package:the_meet_app/screens/home_screen.dart';
import 'package:the_meet_app/screens/messages_screen.dart';
import 'package:the_meet_app/screens/explore_screen.dart';
import 'package:the_meet_app/screens/profile_page.dart';
import 'package:the_meet_app/screens/notifications_screen.dart';
import 'package:the_meet_app/screens/search_screen.dart';

class MainNavigationBar extends StatefulWidget {
  const MainNavigationBar({super.key});

  @override
  State<MainNavigationBar> createState() => _MainNavigationBarState();
}

class _MainNavigationBarState extends State<MainNavigationBar> {
  int _selectedIndex = 0;
  
  // GlobalKeys to access each screen's state - using the proper public state classes
  final GlobalKey<HomeScreenState> _homeScreenKey = GlobalKey<HomeScreenState>();
  final GlobalKey<ProfilePageState> _profilePageKey = GlobalKey<ProfilePageState>();
  final GlobalKey<MessagesScreenState> _messagesScreenKey = GlobalKey<MessagesScreenState>();
  final GlobalKey<ExploreScreenState> _exploreScreenKey = GlobalKey<ExploreScreenState>();

  // List of content widgets without their own app bars
  late final List<Widget> _contentWidgets = <Widget>[
    _ScreenContent(child: HomeScreen(key: _homeScreenKey)),
    _ScreenContent(child: ExploreScreen(key: _exploreScreenKey)),
    _ScreenContent(child: MessagesScreen(key: _messagesScreenKey)),
    _ScreenContent(child: ProfilePage(key: _profilePageKey)),
  ];

  // Screen titles
  final List<String> _titles = [
    'Home',
    'Explore',
    'Messages',
    'Profile',
  ];

  // Handle navigation
  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Check if we need to navigate to a specific tab from route settings
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is int && args >= 0 && args < _contentWidgets.length) {
        setState(() {
          _selectedIndex = args;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Use Provider.of for the authentication check
    final authProvider = Provider.of<AuthProvider>(context);
    
    // If the user is not logged in, redirect to login
    if (!authProvider.isAuthenticated) {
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
    
    // Get the theme colors directly
    final navBarColor = Theme.of(context).brightness == Brightness.light
        ? Colors.white
        : Theme.of(context).colorScheme.surface;
    
    final selectedColor = Theme.of(context).colorScheme.primary;
    
    final unselectedColor = Theme.of(context).brightness == Brightness.light 
        ? Colors.grey.shade600 
        : Colors.grey.shade400;

    // Reused widgets - create once
    const bottomNavBarType = BottomNavigationBarType.fixed;
    const navBarElevation = 8.0;
    const navBarIconSize = 26.0;
    const navBarSelectedFontSize = 12.0;
    const navBarUnselectedFontSize = 11.0;
    
    return Scaffold(
      // Persistent AppBar that stays across all tab changes
      appBar: AppBar(
        title: const Text(
          'The MeetApp',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 18,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: false,
        toolbarHeight: 48, // Smaller height for the header
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Theme.of(context).colorScheme.surface,
                Theme.of(context).colorScheme.surface.withOpacity(0.85),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
        // Add screen-specific action buttons
        actions: _buildAppBarActions(_selectedIndex),
      ),
      body: _contentWidgets.elementAt(_selectedIndex),
      bottomNavigationBar: BottomNavigationBar(
        type: bottomNavBarType,
        items: <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: const Icon(Icons.home_outlined),
            activeIcon: const Icon(Icons.home),
            label: _titles[0],
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.explore_outlined),
            activeIcon: const Icon(Icons.explore),
            label: _titles[1],
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.chat_bubble_outline),
            activeIcon: const Icon(Icons.chat_bubble),
            label: _titles[2],
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.person_outline),
            activeIcon: const Icon(Icons.person),
            label: _titles[3],
          ),
        ],
        currentIndex: _selectedIndex,
        elevation: navBarElevation,
        iconSize: navBarIconSize,
        selectedFontSize: navBarSelectedFontSize,
        unselectedFontSize: navBarUnselectedFontSize,
        selectedItemColor: selectedColor,
        unselectedItemColor: unselectedColor,
        backgroundColor: navBarColor,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        onTap: _onItemTapped,
      ),
    );
  }

  // Helper method to build screen-specific app bar actions
  List<Widget> _buildAppBarActions(int index) {
    switch (index) {
      case 0: // Home screen
        return [
          IconButton(
            icon: const Icon(Icons.search, size: 22),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SearchScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded, size: 22),
            onPressed: () {
              Navigator.push(
                context, 
                MaterialPageRoute(builder: (context) => const NotificationsScreen()),
              );
            },
          ),
        ];
      case 1: // Explore screen
        return [];  // Using TabBar in body, no actions needed
      case 2: // Messages screen
        return [
          IconButton(
            icon: const Icon(Icons.search, size: 22),
            onPressed: () {
              // Implement search in messages
              // This would typically search through messages
              final userProvider = Provider.of<UserProvider>(context, listen: false);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Message search coming soon'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh, size: 22),
            onPressed: () {
              // Use global key to access the state
              if (_messagesScreenKey.currentState != null) {
                // Call the public method
                _messagesScreenKey.currentState!.refreshMessages();
              } else {
                // Fallback if state is not accessible
                final meetProvider = Provider.of<MeetProvider>(context, listen: false);
                meetProvider.refreshMeets();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Refreshing messages...'),
                    duration: Duration(seconds: 1),
                  ),
                );
              }
            },
          ),
        ];
      case 3: // Profile screen
        return [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              // Use global key to access the state
              if (_profilePageKey.currentState != null) {
                // Call the public method
                _profilePageKey.currentState!.toggleEditMode();
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined, size: 22),
            onPressed: () {
              // Use global key to access the state
              if (_profilePageKey.currentState != null) {
                // Call the public method
                final authProvider = Provider.of<AuthProvider>(context, listen: false);
                _profilePageKey.currentState!.showSettingsDialog(context, authProvider);
              } else {
                // Fallback if state is not accessible
                final authProvider = Provider.of<AuthProvider>(context, listen: false);
                _showSettingsDialog(context, authProvider);
              }
            },
          ),
        ];
      default:
        return [];
    }
  }
  
  // Method to show settings dialog as a fallback
  void _showSettingsDialog(BuildContext context, AuthProvider authProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Settings'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.color_lens_outlined),
              title: const Text('Theme'),
              onTap: () {
                Navigator.pop(context);
                _showThemeSelectionDialog(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.notifications_outlined),
              title: const Text('Notifications'),
              onTap: () {
                Navigator.pop(context);
                // Navigate to notifications settings
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Notifications settings coming soon')),
                );
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text(
                'Sign Out',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.pop(context);
                _showSignOutConfirmation(context, authProvider);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close', 
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ),
        ],
      ),
    );
  }
  
  void _showSignOutConfirmation(BuildContext context, AuthProvider authProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              authProvider.signOut().then((_) {
                Navigator.pushReplacementNamed(context, '/login');
              });
            },
            child: const Text(
              'Sign Out',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
  
  void _showThemeSelectionDialog(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Theme'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Dark Themes
            const Padding(
              padding: EdgeInsets.only(top: 8, bottom: 8),
              child: Text('Dark Themes', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            _buildThemeTile(
              context, 
              ThemeType.dark, 
              themeProvider
            ),
            _buildThemeTile(
              context, 
              ThemeType.blackAmoled, 
              themeProvider
            ),
            _buildThemeTile(
              context, 
              ThemeType.blueDark, 
              themeProvider
            ),
            
            const Divider(),
            
            // Light Themes
            const Padding(
              padding: EdgeInsets.only(top: 8, bottom: 8),
              child: Text('Light Themes', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            _buildThemeTile(
              context, 
              ThemeType.light, 
              themeProvider
            ),
            _buildThemeTile(
              context, 
              ThemeType.bluishLight, 
              themeProvider
            ),
            _buildThemeTile(
              context, 
              ThemeType.greenLight, 
              themeProvider
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
  
  // Helper method to build theme tile
  Widget _buildThemeTile(BuildContext context, ThemeType themeType, ThemeProvider provider) {
    final isSelected = provider.currentTheme == themeType;
    
    return ListTile(
      title: Text(provider.getThemeName(themeType)),
      trailing: isSelected ? const Icon(Icons.check, color: Colors.green) : null,
      onTap: () async {
        await provider.setTheme(themeType);
        if (context.mounted) Navigator.of(context).pop();
      },
    );
  }
}

// Wrapper widget to provide content without its own AppBar
class _ScreenContent extends StatelessWidget {
  const _ScreenContent({Key? key, required this.child}) : super(key: key);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // No AppBar here - using the parent's AppBar
      body: child,
      // No BottomNavigationBar here - using the parent's
    );
  }
}
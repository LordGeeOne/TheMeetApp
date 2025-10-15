import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/providers/screen_lock_provider.dart';
import 'package:the_meet_app/providers/safewalk_provider.dart';
import 'package:the_meet_app/pages/home/home_page.dart';
import 'package:the_meet_app/pages/messages/messages_page.dart';
import 'package:the_meet_app/pages/explore/explore_page.dart';
import 'package:the_meet_app/screens/profile_page.dart';
import 'package:the_meet_app/screens/home_screens/notifications_screen.dart';

class MainNavigationBar extends StatefulWidget {
  const MainNavigationBar({super.key});

  @override
  State<MainNavigationBar> createState() => _MainNavigationBarState();
}

class _MainNavigationBarState extends State<MainNavigationBar> {
  int _selectedIndex = 0;

  // GlobalKeys to access each screen's state - using the proper public state classes
  final GlobalKey<HomeScreenState> _homeScreenKey =
      GlobalKey<HomeScreenState>();
  final GlobalKey<ProfilePageState> _profilePageKey =
      GlobalKey<ProfilePageState>();
  final GlobalKey<MessagesScreenState> _messagesScreenKey =
      GlobalKey<MessagesScreenState>();
  final GlobalKey<ExploreScreenState> _exploreScreenKey =
      GlobalKey<ExploreScreenState>();

  // List of content widgets without their own app bars
  late final List<Widget> _contentWidgets = <Widget>[
    _ScreenContent(child: HomeScreen(key: _homeScreenKey)),
    _ScreenContent(
        child: ExploreScreen(
      key: _exploreScreenKey,
      onCollapseStateChanged: () =>
          setState(() {}), // Rebuild when collapse state changes
    )),
    _ScreenContent(
        child: MessagesScreen(
      key: _messagesScreenKey,
      onCollapseStateChanged: () =>
          setState(() {}), // Rebuild when collapse state changes
    )),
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
    } else {
      // Check if logged-in user is patrol officer
      final userEmail = authProvider.user?.email;
      if (userEmail == 'wackskuby1t@gmail.com') {
        // Redirect to patrol officer portal
        Future.microtask(() {
          Navigator.pushReplacementNamed(context, '/patrol-officer-home');
        });

        // Return loading screen while redirecting
        return Scaffold(
          body: Container(
            decoration: BoxDecoration(
              gradient: Provider.of<ThemeProvider>(context)
                      .currentCustomTheme
                      ?.getLinearGradient('Cards', 'Home Card') ??
                  const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF1565C0), // Patrol officer blue
                      Color(0xFF0D47A1), // Darker blue
                    ],
                  ),
            ),
            child: const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.security,
                    size: 64,
                    color: Colors.white,
                  ),
                  SizedBox(height: 16),
                  SizedBox(
                    width: 50,
                    height: 50,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 3,
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  SizedBox(height: 16),
                  Text(
                    "Loading Patrol Officer Portal...",
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    }

    // If not authenticated, show loading screen
    if (!authProvider.isAuthenticated) {
      // Return styled loading screen that matches the app theme
      return Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: Provider.of<ThemeProvider>(context)
                    .currentCustomTheme
                    ?.getLinearGradient('Cards', 'Home Card') ??
                const LinearGradient(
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
                  width: 50,
                  height: 50,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 3,
                    strokeCap: StrokeCap.round,
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  "Loading...",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Get theme provider and current theme
    final themeProvider = Provider.of<ThemeProvider>(context);
    final customTheme = themeProvider.currentCustomTheme;

    // Get theme colors for bottom nav
    final selectedColor = customTheme?.colorCategories['Primary Colors']
            ?['Primary Color'] ??
        const Color(0xFF667eea);
    final unselectedColor = customTheme?.colorCategories['Text Colors']
            ?['Text Secondary'] ??
        const Color(0xFF9CA3AF);
    final navBarColor = customTheme?.colorCategories['Background Colors']
            ?['Surface'] ??
        Colors.white;

    // Bottom navigation bar settings - smaller and cleaner
    const bottomNavBarType = BottomNavigationBarType.fixed;
    const navBarSelectedFontSize = 12.0; // Standard selected font size
    const navBarUnselectedFontSize = 11.0; // Standard unselected font size

    return Scaffold(
      // Persistent AppBar that stays across all tab changes
      appBar: AppBar(
        title: const Text(
          'TheMeetApp',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
            color: Colors.white,
          ),
        ),
        centerTitle: false,
        toolbarHeight: 56,
        elevation: 0,
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: Provider.of<ThemeProvider>(context)
                    .currentCustomTheme
                    ?.getLinearGradient('Cards', 'Home Card') ??
                const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF667eea), // Primary blue
                    Color(0xFF764ba2), // Purple accent
                  ],
                ),
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        // Add screen-specific action buttons
        actions: _buildAppBarActions(_selectedIndex),
      ),
      body: _contentWidgets.elementAt(_selectedIndex),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          // Add a very subtle gradient background
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              navBarColor,
              navBarColor.withOpacity(0.97),
            ],
          ),
          boxShadow: [
            BoxShadow(
              // Use a shadow color that matches the primary color theme but very subtle
              color: selectedColor.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          type: bottomNavBarType,
          items: <BottomNavigationBarItem>[
            _buildNavigationItem(Icons.home_outlined, Icons.home, _titles[0],
                0 == _selectedIndex, selectedColor),
            _buildNavigationItem(Icons.explore_outlined, Icons.explore,
                _titles[1], 1 == _selectedIndex, selectedColor),
            _buildNavigationItem(Icons.chat_bubble_outline, Icons.chat_bubble,
                _titles[2], 2 == _selectedIndex, selectedColor),
            _buildNavigationItem(Icons.person_outline, Icons.person, _titles[3],
                3 == _selectedIndex, selectedColor),
          ],
          currentIndex: _selectedIndex,
          elevation:
              0, // Remove default elevation since we're using custom shadow
          selectedFontSize: navBarSelectedFontSize,
          unselectedFontSize: navBarUnselectedFontSize,
          selectedItemColor: selectedColor,
          unselectedItemColor: unselectedColor,
          backgroundColor: navBarColor,
          showSelectedLabels: true,
          showUnselectedLabels: true,
          selectedLabelStyle: TextStyle(
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: selectedColor,
          ),
          unselectedLabelStyle: TextStyle(
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.w500,
            letterSpacing: 0.3,
            color: unselectedColor,
          ),
          onTap: _onItemTapped,
        ),
      ),
    );
  }

  // Helper method to create a themed navigation item
  BottomNavigationBarItem _buildNavigationItem(
    IconData inactiveIcon,
    IconData activeIcon,
    String label,
    bool isSelected,
    Color primaryColor,
  ) {
    const double iconSize = 24.0;

    return BottomNavigationBarItem(
      icon: Padding(
        padding: const EdgeInsets.only(bottom: 4.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isSelected ? activeIcon : inactiveIcon, size: iconSize),
            // Custom indicator for selected items
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.only(top: 4),
              height: 3,
              width: isSelected ? 20 : 0,
              decoration: BoxDecoration(
                gradient: isSelected
                    ? Provider.of<ThemeProvider>(context)
                            .currentCustomTheme
                            ?.getLinearGradient('Cards', 'Home Card',
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight) ??
                        LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            primaryColor,
                            primaryColor.withBlue(
                                (primaryColor.blue + 40).clamp(0, 255))
                          ],
                        )
                    : null,
                color: isSelected ? null : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: primaryColor.withOpacity(0.4),
                          blurRadius: 4,
                          spreadRadius: 0,
                          offset: const Offset(0, 1),
                        )
                      ]
                    : null,
              ),
            ),
          ],
        ),
      ),
      label: label,
    );
  }

  // Helper method to build screen-specific app bar actions
  List<Widget> _buildAppBarActions(int index) {
    // Create the lock button that will only appear when a SafeWalk is active
    final lockButton = Consumer2<ScreenLockProvider, SafewalkProvider>(
      builder: (context, lockProvider, safewalkProvider, child) {
        // Show lock button always for testing (remove SafeWalk requirement temporarily)
        // if (!safewalkProvider.isActive) {
        //   return const SizedBox.shrink();
        // }

        return IconButton(
          icon: Icon(
            lockProvider.isLocked ? Icons.lock_open : Icons.lock_outline,
            size: 22,
            color: Colors.white,
          ),
          onPressed: () {
            print(
                '🔒 Lock button pressed! Current lock state: ${lockProvider.isLocked}');

            lockProvider.toggleLock().then((_) {
              print(
                  '🔒 Toggle lock completed! New lock state: ${lockProvider.isLocked}');

              // Always show snackbar for testing
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(lockProvider.isLocked
                      ? 'Screen lock activated. Swipe to unlock.'
                      : 'Screen unlocked'),
                  duration: const Duration(seconds: 2),
                ),
              );

              // Show info dialog the first time the lock button is used
              if (!safewalkProvider.hasShownInfoCard && lockProvider.isLocked) {
                _showLockInfoDialog(context, safewalkProvider);
              }
            }).catchError((error) {
              print('🔒 Error toggling lock: $error');
            });
          },
          tooltip: lockProvider.isLocked ? 'Unlock Screen' : 'Lock Screen',
        );
      },
    );

    switch (index) {
      case 0: // Home screen
        return [
          lockButton,
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded,
                size: 22, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => const NotificationsScreen()),
              );
            },
            tooltip: 'Notifications',
          ),
        ];
      case 1: // Explore screen
        // Check both search visibility and collapse state
        bool isSearchVisible =
            _exploreScreenKey.currentState?.isSearchVisible ?? false;
        double collapseValue =
            _exploreScreenKey.currentState?.artCardCollapseValue ?? 0.0;

        // If collapsed significantly, override search visibility to show search icon
        bool showSearchIcon = !isSearchVisible || collapseValue > 0.5;

        return [
          IconButton(
            iconSize: 22,
            color: Colors.white,
            onPressed: () {
              // If collapsed, expand and show search, otherwise toggle search visibility
              if (collapseValue > 0.5) {
                _exploreScreenKey.currentState?.artCardCollapseController
                    .reverse();
                if (!isSearchVisible) {
                  _exploreScreenKey.currentState?.toggleSearchVisibility();
                }
              } else {
                _exploreScreenKey.currentState?.toggleSearchVisibility();
              }
              setState(() {});
            },
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) =>
                  FadeTransition(opacity: animation, child: child),
              child: Icon(
                showSearchIcon ? Icons.search : Icons.keyboard_arrow_down,
                key: ValueKey<bool>(showSearchIcon),
                size: 22,
                color: Colors.white,
              ),
            ),
          ),
        ];
      case 2: // Messages screen
        // Check both search visibility and collapse state
        bool isSearchVisible =
            _messagesScreenKey.currentState?.searchVisible ?? false;
        double collapseValue =
            _messagesScreenKey.currentState?.artCardCollapseValue ?? 0.0;

        // If collapsed significantly, override search visibility to show search icon
        bool showSearchIcon = !isSearchVisible || collapseValue > 0.5;

        return [
          IconButton(
            iconSize: 22,
            color: Colors.white,
            onPressed: () {
              // If collapsed, expand and show search, otherwise toggle search visibility
              if (collapseValue > 0.5) {
                _messagesScreenKey.currentState?.artCardCollapseController
                    .reverse();
                if (!isSearchVisible) {
                  _messagesScreenKey.currentState?.toggleSearchVisibility();
                }
              } else {
                _messagesScreenKey.currentState?.toggleSearchVisibility();
              }
              setState(() {});
            },
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) =>
                  FadeTransition(opacity: animation, child: child),
              child: Icon(
                showSearchIcon ? Icons.search : Icons.keyboard_arrow_down,
                key: ValueKey<bool>(showSearchIcon),
                size: 22,
                color: Colors.white,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, size: 22, color: Colors.white),
            onPressed: () {
              // Use global key to access the state
              if (_messagesScreenKey.currentState != null) {
                // Call the public method
                _messagesScreenKey.currentState!.refreshMessages();
              } else {
                // Fallback if state is not accessible
                final meetProvider =
                    Provider.of<MeetProvider>(context, listen: false);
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
        // Access the isEditing state from ProfilePageState
        // This will now be re-evaluated when MainNavigationBar rebuilds
        bool isEditing = _profilePageKey.currentState?.mounted == true &&
            _profilePageKey.currentState!.isEditing;
        return [
          IconButton(
            icon: Icon(
              isEditing ? Icons.check : Icons.edit,
              color: Colors.white,
              size: 22,
            ),
            onPressed: () {
              // Use global key to access the state
              if (_profilePageKey.currentState != null) {
                _profilePageKey.currentState!.toggleEditMode(onToggled: () {
                  setState(
                      () {}); // Rebuild MainNavigationBar to update the icon
                });
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined,
                size: 22, color: Colors.white),
            onPressed: () {
              // Navigate to the new SettingsScreen
              Navigator.pushNamed(context, '/settings');
            },
          ),
        ];
      default:
        return [];
    }
  }

  // Show lock info dialog
  void _showLockInfoDialog(BuildContext context, SafewalkProvider provider) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('SafeWalk Screen Lock'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
                'This is a virtual lock screen that appears when a SafeWalk is active. '
                'With it, you can keep your phone on and in the app to ensure that panic button '
                'presses are instantly transmitted to security personnel.'),
            const SizedBox(height: 16),
            const Text(
                'This does not lock your phone or exit the app, but prevents '
                'accidental screen touches while keeping your phone in your pocket.'),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: Theme.of(context).colorScheme.primary),
                  ),
                  child: Icon(
                    Icons.swipe,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'To unlock, simply swipe up from the bottom of the screen.',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              // Mark as shown
              provider.setHasShownInfoCard(true);
            },
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}

// Wrapper widget to provide content without its own AppBar
class _ScreenContent extends StatelessWidget {
  const _ScreenContent({required this.child});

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

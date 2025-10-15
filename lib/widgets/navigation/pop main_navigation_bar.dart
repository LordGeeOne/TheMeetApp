import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/screens/patrol_officer_dashboard_screen.dart';
import 'package:the_meet_app/screens/security_alerts_screen.dart';
import 'package:the_meet_app/screens/patrol_map_screen.dart';
import 'package:the_meet_app/screens/officer_profile_screen.dart';

class PatrolOfficerNavigationBar extends StatefulWidget {
  const PatrolOfficerNavigationBar({super.key});

  @override
  State<PatrolOfficerNavigationBar> createState() =>
      _PatrolOfficerNavigationBarState();
}

class _PatrolOfficerNavigationBarState
    extends State<PatrolOfficerNavigationBar> {
  int _selectedIndex = 0;
  bool _isOnDuty = true; // Officer starts on duty by default

  // GlobalKeys to access each screen's state
  final GlobalKey<PatrolOfficerDashboardScreenState> _dashboardScreenKey =
      GlobalKey<PatrolOfficerDashboardScreenState>();
  final GlobalKey<OfficerProfileScreenState> _profilePageKey =
      GlobalKey<OfficerProfileScreenState>();
  final GlobalKey<PatrolMapScreenState> _patrolMapScreenKey =
      GlobalKey<PatrolMapScreenState>();
  final GlobalKey<SecurityAlertsScreenState> _securityAlertsScreenKey =
      GlobalKey<SecurityAlertsScreenState>();

  // List of content widgets without their own app bars
  late final List<Widget> _contentWidgets = <Widget>[
    _ScreenContent(
        child: PatrolOfficerDashboardScreen(key: _dashboardScreenKey)),
    _ScreenContent(
        child: SecurityAlertsScreen(
      key: _securityAlertsScreenKey,
    )),
    _ScreenContent(
        child: PatrolMapScreen(
      key: _patrolMapScreenKey,
    )),
    _ScreenContent(child: OfficerProfileScreen(key: _profilePageKey)),
  ];

  // Screen titles
  final List<String> _titles = [
    'Dashboard',
    'Alerts',
    'Map',
    'Profile',
  ];

  // Handle navigation
  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  // Handle duty status change
  void _updateDutyStatus(bool isOnDuty) {
    // Update the dashboard with the new duty status
    if (_dashboardScreenKey.currentState != null) {
      _dashboardScreenKey.currentState!.updateOfficerDutyStatus(isOnDuty);
    }

    // Show feedback to the officer
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isOnDuty ? Icons.work : Icons.work_off,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 12),
            Text(
              isOnDuty ? 'You are now ON DUTY' : 'You are now OFF DUTY',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
          ],
        ),
        backgroundColor: isOnDuty ? Colors.green : Colors.orange,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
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
          'Patrol Officer Portal',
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
        // Add "On Duty" toggle slider
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'On Duty',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 8),
                Transform.scale(
                  scale: 0.8,
                  child: Switch(
                    value: _isOnDuty,
                    onChanged: (bool value) {
                      setState(() {
                        _isOnDuty = value;
                      });
                      _updateDutyStatus(value);
                    },
                    activeColor: Colors.white,
                    activeTrackColor: Colors.white.withOpacity(0.3),
                    inactiveThumbColor: Colors.white.withOpacity(0.7),
                    inactiveTrackColor: Colors.white.withOpacity(0.2),
                  ),
                ),
              ],
            ),
          ),
        ],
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
            _buildNavigationItem(Icons.dashboard_outlined, Icons.dashboard,
                _titles[0], 0 == _selectedIndex, selectedColor),
            _buildNavigationItem(Icons.warning_outlined, Icons.warning,
                _titles[1], 1 == _selectedIndex, selectedColor),
            _buildNavigationItem(Icons.map_outlined, Icons.map, _titles[2],
                2 == _selectedIndex, selectedColor),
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

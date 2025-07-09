import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/pages/create_meet/meet_templates_page.dart';
import 'package:the_meet_app/pages/create_meet/create_meet_page.dart';
import 'package:the_meet_app/widgets/navigation/main_navigation_bar.dart';
import 'package:the_meet_app/widgets/pop-up_dialogs/safe_walk_info_card.dart';

class QuickActions extends StatelessWidget {
  final VoidCallback? onSavedPressed;
  
  const QuickActions({
    super.key,
    this.onSavedPressed,
  });

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final primaryColor = themeProvider.currentCustomTheme?.colorCategories['Primary Colors']?['Primary Color'] ?? const Color(0xFF667eea);
    
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildEnhancedQuickActionButton(
                context,
                Icons.add_location_alt_rounded,
                'Create',
                const Color(0xFFFF6B35),
                () => _navigateToCreateMeet(context),
              ),
              _buildEnhancedQuickActionButton(
                context,
                Icons.explore_rounded,
                'Discover',
                primaryColor,
                () => _navigateToDiscover(context),
              ),
              _buildEnhancedQuickActionButton(
                context,
                Icons.security_rounded,
                'SafeWalk',
                const Color(0xFFE74C3C),
                () => _navigateToSafeWalk(context),
              ),
              _buildEnhancedQuickActionButton(
                context,
                Icons.favorite_rounded,
                'Saved',
                const Color(0xFFE91E63),
                () => onSavedPressed?.call(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedQuickActionButton(
    BuildContext context, 
    IconData icon, 
    String label, 
    Color color, 
    VoidCallback onTap
  ) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 75,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    color.withOpacity(0.15),
                    color.withOpacity(0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: color.withOpacity(0.2),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                icon, 
                color: color, 
                size: 24,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // Navigation methods
  void _navigateToCreateMeet(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MeetTemplatesPage()),
    );
  }

  void _navigateToDiscover(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const MainNavigationBar(),
        settings: const RouteSettings(name: 'MainNavigationBar', arguments: 1),
      ),
    );
  }

  void _navigateToSafeWalk(BuildContext context) {
    final meetProvider = Provider.of<MeetProvider>(context, listen: false);
    
    showDialog(
      context: context,
      builder: (context) => SafeWalkInfoCard(
        onContinue: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreateMeetPage(meetType: 'SafeWalk'),
              settings: const RouteSettings(name: 'SafeWalk'),
            ),
          ).then((value) {
            meetProvider.refreshMeets();
          });
        },
      ),
    );
  }
}

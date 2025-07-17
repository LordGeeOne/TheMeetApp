import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/widgets/safewalk_status_widget.dart';

class ArtCard extends StatelessWidget {
  final double scrollOffset;
  
  const ArtCard({
    super.key,
    this.scrollOffset = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    // Use Consumer for more reactive updates to user data
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        final user = authProvider.user;
        final firstName = user?.displayName.split(' ')[0] ?? 'there';
        
        // Maximum scroll distance to complete the animation
        const double maxScrollDistance = 150.0;
        
        // Delay the start of border radius animation (starts at 40px scroll)
        const double borderRadiusStartOffset = 40.0;
        
        // Calculate animation progress (0.0 to 1.0)
        double progress = (scrollOffset / maxScrollDistance).clamp(0.0, 1.0);
        
        // Calculate border radius animation progress (delayed start)
        double borderRadiusProgress = ((scrollOffset - borderRadiusStartOffset) / (maxScrollDistance - borderRadiusStartOffset)).clamp(0.0, 1.0);
        
        // Calculate border radius (32 to 0 as we scroll up, but starts later)
        double borderRadius = 32.0 * (1.0 - borderRadiusProgress*1.2);
        
        // Calculate content opacity (1.0 to 0.3 as we scroll up)
        double contentOpacity = (1.0 - (progress * 2)).clamp(0, 1);

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: Provider.of<ThemeProvider>(context)
                    .currentCustomTheme
                    ?.getLinearGradient('Cards', 'Home Card') ??
                const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                ),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(borderRadius),
              bottomRight: Radius.circular(borderRadius),
            ),
          ),
          child: Opacity(
            opacity: contentOpacity,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Welcome greeting
                  Text(
                    'Hello, $firstName!',
                    key: ValueKey('greeting-$firstName'), // Key forces rebuild when name changes
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Find meaningful connections today',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 16,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // SafeWalk status widget - the widget itself handles visibility
                  const SafeWalkStatusWidget(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

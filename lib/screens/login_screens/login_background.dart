import 'package:flutter/material.dart';
import 'dart:math';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';

class LoginBackground extends StatefulWidget {
  final bool isSignUp;
  final VoidCallback onToggle;
  final bool showSignUpPrompt;

  const LoginBackground({
    super.key,
    required this.isSignUp,
    required this.onToggle,
    this.showSignUpPrompt = false,
  });

  @override
  State<LoginBackground> createState() => _LoginBackgroundState();
}

class _LoginBackgroundState extends State<LoginBackground> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          painter: _AnimatedDotsPainter(_controller.value),
          child: Container(
            decoration: BoxDecoration(
              color: Provider.of<ThemeProvider>(context)
                      .currentCustomTheme
                      ?.colorCategories['Primary Colors']?['Primary Color'] ??
                  const Color(0xFFCD1338), // Default to SPU primary color
            ),
            child: Stack(
              children: [
                // Decorative geometric elements
                Positioned(
                  top: -50,
                  right: -50,
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.1),
                    ),
                  ),
                ),
                Positioned(
                  top: 100,
                  left: -30,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.05),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 100,
                  right: -40,
                  child: Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.08),
                    ),
                  ),
                ),
                
                // Main content
                Column(
                  children: [
                    const SizedBox(height: 60),
                    // Header with app branding
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // App logo/title
                          const Text(
                            "TheMeetApp",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -0.5,
                            ),
                          ),
                          // Toggle section with text and button
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              // Only show prompt text for invalid login in login mode
                              if (!widget.isSignUp && widget.showSignUpPrompt)
                                Text(
                                  "Don't have an account yet?",
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.8),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              if (!widget.isSignUp && widget.showSignUpPrompt)
                                const SizedBox(height: 4),
                              TextButton(
                                onPressed: widget.onToggle,
                                style: TextButton.styleFrom(
                                  backgroundColor: Colors.white.withOpacity(0.15),
                                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                                child: Text(
                                  widget.isSignUp ? "Sign In" : "Sign Up",
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 40),
                    
                    // This expanded section will be filled by the foreground
                    const Expanded(child: SizedBox.shrink()),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AnimatedDotsPainter extends CustomPainter {
  final double animationValue;

  _AnimatedDotsPainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    const dotRadius = 3.0;
    const stepX = 30.0;
    const stepY = 30.0;

    // Create animated dots
    for (double x = 0; x < size.width; x += stepX) {
      for (double y = 0; y < size.height; y += stepY) {
        // Calculate distance from center for radius variation
        final centerX = size.width / 2;
        final centerY = size.height / 2;
        final distanceToCenter = sqrt(pow(x - centerX, 2) + pow(y - centerY, 2));
        final maxDistance = sqrt(pow(centerX, 2) + pow(centerY, 2));
        final normalizedDistance = distanceToCenter / maxDistance;
        
        // Create wave animation with distance-based offset
        final waveOffset = (animationValue * 2 * pi) + (normalizedDistance * pi);
        final dx = x + sin((x / size.width * 2 * pi) + waveOffset) * 10;
        final dy = y + cos((y / size.height * 2 * pi) + waveOffset) * 10;
        
        // Ensure radius is always positive
        final radiusVariation = sin(waveOffset) * 0.8;
        final animatedRadius = (dotRadius + radiusVariation).clamp(0.5, 6.0);
        
        // Ensure opacity is always valid (0.0 to 1.0)
        final opacityVariation = sin(waveOffset + pi/2) * 0.15;
        final animatedOpacity = (0.2 + opacityVariation).clamp(0.05, 0.4);
        
        final animatedPaint = Paint()
          ..color = Colors.white.withOpacity(animatedOpacity);
        
        // Only draw if coordinates are valid
        if (dx.isFinite && dy.isFinite && animatedRadius > 0) {
          canvas.drawCircle(Offset(dx, dy), animatedRadius, animatedPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AnimatedDotsPainter oldDelegate) {
    return animationValue != oldDelegate.animationValue;
  }
}
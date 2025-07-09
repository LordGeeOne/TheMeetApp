import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';

class AnimatedBackground extends StatefulWidget {
  final bool isDark;
  final Widget child;

  const AnimatedBackground({super.key, required this.isDark, required this.child});

  @override
  _AnimatedBackgroundState createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Get theme color from provider only once per build
    final themeProvider = Provider.of<ThemeProvider>(context);
    final primaryColor = themeProvider.currentCustomTheme?.colorCategories['Primary Colors']?['Primary Color'] ?? const Color(0xFF764ba2);
    
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          painter: _DotsPainter(
            animationValue: _controller.value,
            isDark: widget.isDark,
            primaryColor: primaryColor,
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _DotsPainter extends CustomPainter {
  final double animationValue;
  final bool isDark;
  final Color primaryColor;

  _DotsPainter({
    required this.animationValue, 
    required this.isDark, 
    required this.primaryColor
  });

  @override
  void paint(Canvas canvas, Size size) {
    const dotRadius = 3.0;
    const stepX = 30.0;
    const stepY = 30.0;
    
    // The primary color is passed directly to the painter

    // Create a more sophisticated animation pattern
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
        final dx = x + sin((x / size.width * 2 * pi) + waveOffset) * 12;
        final dy = y + cos((y / size.height * 2 * pi) + waveOffset) * 12;
        
        // Vary dot size and opacity based on animation and distance
        final animatedRadius = dotRadius + sin(waveOffset) * 1.0;
        final animatedOpacity = 0.2 + (sin(waveOffset + pi/2) * 0.25);
        
        // Use only primary color for all dots
        final animatedPaint = Paint()
          ..color = primaryColor.withOpacity(isDark 
            ? 0.3 + animatedOpacity 
            : 0.25 + animatedOpacity);
        
        canvas.drawCircle(Offset(dx, dy), animatedRadius, animatedPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotsPainter oldDelegate) {
    return animationValue != oldDelegate.animationValue || isDark != oldDelegate.isDark;
  }
}

import 'package:flutter/material.dart';

/// A reusable loading screen that matches the app's design system
class StyledLoadingScreen extends StatelessWidget {
  final String? message;
  final bool showAppName;
  final double? size;

  const StyledLoadingScreen({
    super.key,
    this.message,
    this.showAppName = false, // Changed default to false
    this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF667eea), // Primary blue
            Color(0xFF764ba2), // Purple accent
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (showAppName) ...[
              const Text(
                "TheMeetApp",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 32),
            ],
            SizedBox(
              width: size ?? 50,
              height: size ?? 50,
              child: const CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 3,
                strokeCap: StrokeCap.round,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              message ?? "Loading...",
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 16,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A styled loading widget for use within existing containers
class StyledLoadingWidget extends StatelessWidget {
  final String? message;
  final double? size;
  final Color? color;

  const StyledLoadingWidget({
    super.key,
    this.message,
    this.size,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: size ?? 40,
            height: size ?? 40,
            child: CircularProgressIndicator(
              color: color ?? const Color(0xFF667eea),
              strokeWidth: 3,
              strokeCap: StrokeCap.round,
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(
              message!,
              style: TextStyle(
                color: color ?? const Color(0xFF667eea),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

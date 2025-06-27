import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/screen_lock_provider.dart';
import 'package:flutter/services.dart';
import 'dart:async';

/// A full screen overlay that simulates a locked screen
class ScreenLockOverlay extends StatefulWidget {
  const ScreenLockOverlay({super.key});

  @override
  State<ScreenLockOverlay> createState() => _ScreenLockOverlayState();
}

class _ScreenLockOverlayState extends State<ScreenLockOverlay> with SingleTickerProviderStateMixin {
  // Controller for the unlock slider
  double _sliderPosition = 0.0;
  late AnimationController _animationController;
  late Animation<double> _unlockAnimation;
  bool _hasTriggeredUnlock = false;
  
  // How far the user needs to drag to unlock (70% of screen width)
  final double _unlockThreshold = 0.7;
    
  @override
  void initState() {
    super.initState();
    
    // Set system UI options for lock screen
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.black,
      systemNavigationBarIconBrightness: Brightness.light,
    ));
    
    // Set preferred orientations to portrait only while locked
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    
    // Setup animation for slider returning to start
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    
    _unlockAnimation = Tween<double>(
      begin: 0.0,
      end: 0.0, // Will be set when needed
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ))..addListener(() {
      setState(() {
        _sliderPosition = _unlockAnimation.value;
      });
    });
  }
  
  @override
  void dispose() {
    _animationController.dispose();
    
    // Reset orientation options when widget is disposed
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    
    super.dispose();
  }

  void _startUnlockAnimation() {
    // Set animation to go from current position back to 0
    _unlockAnimation = Tween<double>(
      begin: _sliderPosition,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));
    
    _animationController.forward(from: 0.0);
  }
  
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final maxSliderDistance = screenWidth * 0.7; // Maximum distance slider can move
    
    return Consumer<ScreenLockProvider>(
      builder: (context, lockProvider, _) {
        // If not locked, don't show anything
        if (!lockProvider.isLocked) {
          return const SizedBox.shrink();
        }
        
        // Return an Overlay Entry with highest Z-index that fully blocks the screen
        return WillPopScope(
          // Prevent back button from working when locked
          onWillPop: () async => false,
          child: Scaffold(
            // Make sure to use Scaffold to properly block all interactions
            backgroundColor: Colors.black, // Pure black background
            body: AnnotatedRegion<SystemUiOverlayStyle>(
              value: const SystemUiOverlayStyle(
                statusBarColor: Colors.black,
                systemNavigationBarColor: Colors.black,
                statusBarIconBrightness: Brightness.light,
                systemNavigationBarIconBrightness: Brightness.light,
              ),
              child: SafeArea(
                child: Stack(
                  children: [
                    // Solid black layer to ensure screen is fully blacked out
                    Positioned.fill(
                      child: Container(
                        color: Colors.black,
                      ),
                    ),
                    
                    // Time and date display
                    Positioned(
                      top: 60,
                      left: 0,
                      right: 0,
                      child: _buildTimeDisplay(),
                    ),
                    
                    // Lock icon indicator
                    Positioned(
                      top: 20,
                      right: 20,
                      child: Icon(
                        Icons.lock,
                        color: Colors.white.withOpacity(0.7),
                        size: 24,
                      ),
                    ),
                    
                    // SafeWalk status indicator - positioned near the top
                    Positioned(
                      top: 180,
                      left: 0,
                      right: 0,
                      child: _buildSafeWalkStatus(),
                    ),
                    
                    // Battery status info
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 50,
                      child: _buildBatteryStatus(),
                    ),
                    
                    // Emergency info
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 20,
                      child: Center(
                        child: Text(
                          "SafeWalk active - Hardware buttons still work for panic",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    
                    // Block all interactions with a transparent overlay that covers the entire screen
                    Positioned.fill(
                      child: GestureDetector(
                        // Eat all gestures to prevent interaction with underlying UI
                        onTap: () {
                          HapticFeedback.heavyImpact();
                          // Visual feedback to indicate screen is locked
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Screen is locked. Slide to unlock.'),
                              duration: const Duration(seconds: 1),
                              backgroundColor: Colors.redAccent.withOpacity(0.7),
                            ),
                          );
                        },
                        onPanUpdate: (_) => HapticFeedback.lightImpact(),
                        behavior: HitTestBehavior.opaque,
                        child: Container(color: Colors.transparent),
                      ),
                    ),
                    
                    // The unlock slider on top of everything else so it remains interactive
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 80, 
                      child: _buildUnlockSlider(maxSliderDistance, lockProvider),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTimeDisplay() {
    return StreamBuilder<int>(
      stream: Stream.periodic(const Duration(seconds: 1), (x) => x),
      builder: (context, snapshot) {
        final now = DateTime.now();
        final timeString = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
        final dateString = '${_getWeekday(now.weekday)}, ${_getMonth(now.month)} ${now.day}';
        
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              timeString,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 68,
                fontWeight: FontWeight.w300,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              dateString,
              style: TextStyle(
                color: Colors.white.withOpacity(0.8),
                fontSize: 18,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        );
      },
    );
  }
  
  String _getWeekday(int weekday) {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[weekday - 1];
  }
  
  String _getMonth(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }

  Widget _buildSafeWalkStatus() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.shield_outlined,
            color: Colors.green,
            size: 40,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          "SafeWalk Protection Active",
          style: TextStyle(
            color: Colors.green,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          "Panic buttons active",
          style: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
  
  Widget _buildUnlockSlider(double maxSliderDistance, ScreenLockProvider lockProvider) {
    return Column(
      children: [
        Text(
          "Swipe to unlock",
          style: TextStyle(
            color: Colors.white.withOpacity(0.9),
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 16),
        Material(
          color: Colors.transparent,
          child: Container(
            height: 60,
            margin: const EdgeInsets.symmetric(horizontal: 32),
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.2),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withOpacity(0.2),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                // Track with dots
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(
                      5, // Number of dots
                      (index) => Container(
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.3),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ),
                
                // "Slide to unlock" hint text
                Center(
                  child: AnimatedOpacity(
                    opacity: 1.0 - (_sliderPosition / maxSliderDistance),
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      "← Slide →",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),
                
                // Progress indicator
                AnimatedContainer(
                  duration: const Duration(milliseconds: 100),
                  width: _sliderPosition,
                  decoration: BoxDecoration(
                    color: _sliderPosition / maxSliderDistance >= _unlockThreshold
                        ? Colors.green.withOpacity(0.2)
                        : Colors.blue.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: (_sliderPosition / maxSliderDistance >= _unlockThreshold
                            ? Colors.green
                            : Colors.blue).withOpacity(0.3),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                
                // Draggable thumb
                Positioned(
                  left: _sliderPosition,
                  child: GestureDetector(
                    onHorizontalDragStart: (_) {
                      setState(() {
                        _hasTriggeredUnlock = false;
                      });
                      
                      // Provide haptic feedback when starting drag
                      HapticFeedback.selectionClick();
                      
                      debugPrint('🔓 Slider drag started');
                    },
                    onHorizontalDragUpdate: (details) {
                      // Update position but constrain within bounds
                      double newPosition = _sliderPosition + details.delta.dx;
                      if (newPosition < 0) {
                        newPosition = 0;
                      } else if (newPosition > maxSliderDistance) {
                        newPosition = maxSliderDistance;
                      }
                      
                      setState(() {
                        _sliderPosition = newPosition;
                      });
                      
                      // Add light haptic feedback as we get closer to threshold
                      if (_sliderPosition / maxSliderDistance > 0.5 && 
                          _sliderPosition / maxSliderDistance < 0.65 &&
                          details.delta.dx > 0) {
                        HapticFeedback.selectionClick();
                      }
                      
                      // For debugging
                      if (_sliderPosition / maxSliderDistance > 0.5) {
                        debugPrint('🔓 Slider at ${(_sliderPosition / maxSliderDistance * 100).toStringAsFixed(1)}%');
                      }
                      
                      // Check if we've passed the unlock threshold
                      if (!_hasTriggeredUnlock && _sliderPosition / maxSliderDistance >= _unlockThreshold) {
                        debugPrint('🔓 Unlock threshold reached! Unlocking...');
                        _hasTriggeredUnlock = true;
                        HapticFeedback.heavyImpact(); // Stronger feedback for unlock
                        
                        // Unlock with a slight delay to show the complete animation
                        Future.delayed(const Duration(milliseconds: 200), () {
                          if (mounted) {
                            lockProvider.unlockScreen();
                          }
                        });
                      }
                    },
                    onHorizontalDragEnd: (_) {
                      // If we haven't unlocked, animate back to start
                      if (!_hasTriggeredUnlock) {
                        _startUnlockAnimation();
                        HapticFeedback.lightImpact(); // Feedback for slider returning
                      }
                    },
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: _sliderPosition / maxSliderDistance >= _unlockThreshold 
                            ? Colors.green 
                            : Colors.blue,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: (_sliderPosition / maxSliderDistance >= _unlockThreshold 
                                ? Colors.green 
                                : Colors.blue).withOpacity(0.6),
                            blurRadius: 12,
                            spreadRadius: 2,
                          ),
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: Icon(
                        _sliderPosition / maxSliderDistance >= _unlockThreshold 
                            ? Icons.lock_open
                            : Icons.arrow_forward,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
  
  Widget _buildBatteryStatus() {
    // Simple battery status display with current time
    final now = DateTime.now();
    final timeString = '${_formatTwoDigits(now.hour)}:${_formatTwoDigits(now.minute)}';
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Battery icon
            const Icon(
              Icons.battery_full, // would use different icons based on level
              color: Colors.green,
              size: 16,
            ),
            const SizedBox(width: 8),
            // Battery percentage
            Text(
              '82%', // would use actual battery level
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 14,
              ),
            ),
            const SizedBox(width: 16),
            // Time icon
            Icon(
              Icons.access_time,
              color: Colors.white.withOpacity(0.7),
              size: 16,
            ),
            const SizedBox(width: 8),
            // Current time
            Text(
              timeString,
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ],
    );
  }
  
  String _formatTwoDigits(int number) {
    return number.toString().padLeft(2, '0');
  }
}

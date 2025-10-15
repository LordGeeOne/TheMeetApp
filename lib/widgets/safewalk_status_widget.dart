import 'package:flutter/material.dart';
import '../services/global_safewalk_monitor.dart';
import '../models/safe_button.dart';
import 'dart:async';

class SafeWalkStatusWidget extends StatefulWidget {
  final bool mini;

  const SafeWalkStatusWidget({
    super.key,
    this.mini = false,
  });

  @override
  State<SafeWalkStatusWidget> createState() => _SafeWalkStatusWidgetState();
}

class _SafeWalkStatusWidgetState extends State<SafeWalkStatusWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  bool _isPressed = false;
  String? _buttonName;
  Timer? _alertTimer;
  Timer? _timeRemainingTimer;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _animationController.repeat(reverse: true);

    // Update time remaining every 2 minutes instead of every minute for better performance
    // Most users don't need minute-by-minute accuracy for remaining time display
    _timeRemainingTimer = Timer.periodic(const Duration(minutes: 2), (_) {
      if (mounted) {
        setState(() {}); // Just trigger a rebuild to update time remaining
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _alertTimer?.cancel();
    _timeRemainingTimer?.cancel();
    super.dispose();
  }

  void _handleButtonPress(String? buttonName) {
    if (buttonName != null && !_isPressed) {
      setState(() {
        _isPressed = true;
        _buttonName = buttonName;
      });

      // Auto-dismiss after 5 seconds
      _alertTimer?.cancel();
      _alertTimer = Timer(const Duration(seconds: 5), () {
        if (mounted) {
          setState(() {
            _isPressed = false;
            _buttonName = null;
          });
        }
      });
    }
  }

  // Format the time remaining string
  String _formatTimeRemaining(DateTime? endTime) {
    if (endTime == null) return '';

    final now = DateTime.now();
    if (now.isAfter(endTime)) return 'Ending soon';

    final difference = endTime.difference(now);
    final hours = difference.inHours;
    final minutes = difference.inMinutes % 60;

    if (hours > 0) {
      return '${hours}h ${minutes}m left';
    } else {
      return '${minutes}m left';
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, dynamic>>(
      stream: GlobalSafeWalkMonitor().monitoringStream,
      builder: (context, snapshot) {
        // Handle stream errors gracefully
        if (snapshot.hasError) {
          debugPrint("SafeWalkStatusWidget stream error: ${snapshot.error}");
          return const SizedBox.shrink();
        }

        // If still waiting for data, show nothing yet
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        // Use null checks and safe casting to prevent runtime errors
        bool isMonitoring = false;
        int activeMeetCount = 0;

        try {
          isMonitoring = snapshot.data?['isMonitoring'] ?? false;
          activeMeetCount = (snapshot.data?['activeMeetIds'] is List)
              ? (snapshot.data!['activeMeetIds'] as List).length
              : 0;
        } catch (e) {
          debugPrint('Error reading monitoring status: $e');
          // Keep default values if there's an error
        }

        // Get recent meet data for time remaining calculation
        String timeRemaining = '';

        // Calculate time remaining if we have recent meet data
        try {
          if (snapshot.hasData && snapshot.data!.containsKey('recentMeet')) {
            final recentMeetData =
                snapshot.data!['recentMeet'] as Map<String, dynamic>?;

            if (recentMeetData != null &&
                recentMeetData.containsKey('endTime')) {
              final endTimeString = recentMeetData['endTime'] as String?;
              if (endTimeString != null) {
                final endTime = DateTime.parse(endTimeString);
                timeRemaining = _formatTimeRemaining(endTime);
              }
            }
          }
        } catch (e) {
          debugPrint('Error processing time remaining data: $e');
          timeRemaining = '';
        }

        // Check for button press in the stream
        if (snapshot.hasData &&
            snapshot.data!.containsKey('buttonPressed') &&
            snapshot.data!['buttonPressed'] != null) {
          try {
            final buttonData =
                snapshot.data!['buttonPressed'] as Map<String, dynamic>;
            final button = SafeButton.fromMap(buttonData);
            _handleButtonPress(button.name);
          } catch (e) {
            debugPrint('Error processing button press data: $e');
            // Don't allow the error to propagate and crash the UI
          }
        }

        if (!isMonitoring) {
          return const SizedBox.shrink();
        }

        // Determine the background color based on button press state
        final Color bgColor = _isPressed ? Colors.red : Colors.green;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: EdgeInsets.symmetric(
            horizontal: widget.mini ? 8 : 12,
            vertical: widget.mini ? 4 : 6,
          ),
          decoration: BoxDecoration(
            color: bgColor.withOpacity(_isPressed ? 0.9 : 0.7),
            borderRadius: BorderRadius.circular(widget.mini ? 8 : 12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(_isPressed ? 0.2 : 0.1),
                blurRadius: _isPressed ? 4 : 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  AnimatedBuilder(
                    animation: _animationController,
                    builder: (context, child) {
                      return Icon(
                        _isPressed ? Icons.warning : Icons.security,
                        size: widget.mini ? 16 : 20,
                        color: _isPressed
                            ? _animationController.value > 0.5
                                ? Colors.white
                                : Colors.yellow
                            : Colors.white,
                      );
                    },
                  ),
                  SizedBox(width: widget.mini ? 4 : 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _isPressed ? 'Alert Triggered!' : 'SafeWalk Active',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: widget.mini ? 12 : 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (!widget.mini || _isPressed) ...[
                        const SizedBox(height: 2),
                        Text(
                          _isPressed
                              ? 'Button: ${_buttonName ?? "Unknown"}'
                              : '$activeMeetCount active ${activeMeetCount == 1 ? 'meet' : 'meets'}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),

              // Time remaining display (right side)
              if (timeRemaining.isNotEmpty && !_isPressed)
                Row(
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      size: widget.mini ? 14 : 16,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      timeRemaining,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: widget.mini ? 11 : 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

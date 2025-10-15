import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/providers/safewalk_provider.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/widgets/safewalk_status_widget.dart';

class ArtCard extends StatefulWidget {
  final double scrollOffset;

  const ArtCard({
    super.key,
    this.scrollOffset = 0.0,
  });

  @override
  State<ArtCard> createState() => _ArtCardState();
}

class _ArtCardState extends State<ArtCard> {
  Timer? _countdownTimer;
  Duration _remainingTime = Duration.zero;
  Meet? _cachedActiveMeet;
  DateTime? _lastUpdateTime;

  @override
  void initState() {
    super.initState();
    _startCountdownTimer();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Meet? _getActiveSafeWalkMeet() {
    try {
      final meetProvider = Provider.of<MeetProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.uid;

      if (userId == null) return null;

      final now = DateTime.now();

      // Use cached result if available and still valid (within last 30 seconds)
      if (_cachedActiveMeet != null &&
          _lastUpdateTime != null &&
          now.difference(_lastUpdateTime!).inSeconds < 30) {
        // Verify cached meet is still active
        final meetStartTime = _cachedActiveMeet!.time;
        final meetEndTime = meetStartTime.add(const Duration(hours: 1));
        if (meetStartTime.isBefore(now) && meetEndTime.isAfter(now)) {
          return _cachedActiveMeet;
        } else {
          // Cached meet expired, clear it
          _cachedActiveMeet = null;
          _lastUpdateTime = null;
        }
      }

      // Find active SafeWalk meets where user is creator or participant AND the meet is currently active (started but not expired)
      return meetProvider.upcomingMeets.firstWhere(
        (meet) {
          if (meet.type != 'SafeWalk' || meet.meetStatus != 'active')
            return false;
          if (!meet.isCreator(userId) && !meet.isParticipant(userId))
            return false;

          final meetStartTime = meet.time;
          final meetEndTime = meetStartTime.add(const Duration(hours: 1));

          // SafeWalk is active if it has started but hasn't expired yet
          return meetStartTime.isBefore(now) && meetEndTime.isAfter(now);
        },
        orElse: () => throw StateError('No active SafeWalk found'),
      );
    } catch (e) {
      return null;
    }
  }

  void _startCountdownTimer() {
    // Start with immediate update
    _updateCountdown();

    // Use 1-second intervals for smooth countdown display
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _updateCountdown();
    });
  }

  void _updateCountdown() {
    final safewalkProvider =
        Provider.of<SafewalkProvider>(context, listen: false);

    if (!safewalkProvider.isActive) {
      if (_remainingTime != Duration.zero) {
        setState(() {
          _remainingTime = Duration.zero;
          _cachedActiveMeet = null;
        });
      }
      return;
    }

    final now = DateTime.now();

    // Only fetch active meet if cache is invalid (refresh every 30 seconds for better accuracy)
    if (_cachedActiveMeet == null ||
        _lastUpdateTime == null ||
        now.difference(_lastUpdateTime!).inSeconds > 30) {
      _cachedActiveMeet = _getActiveSafeWalkMeet();
      _lastUpdateTime = now;
    }

    if (_cachedActiveMeet == null) {
      if (_remainingTime != Duration.zero) {
        setState(() {
          _remainingTime = Duration.zero;
          _cachedActiveMeet = null;
        });
      }
      return;
    }

    // Calculate end time: meet_time + 1 hour
    final safeWalkEndTime =
        _cachedActiveMeet!.time.add(const Duration(hours: 1));
    final remaining = safeWalkEndTime.difference(now);

    // Update the countdown display
    if (remaining.isNegative || remaining == Duration.zero) {
      if (_remainingTime != Duration.zero) {
        setState(() {
          _remainingTime = Duration.zero;
          _cachedActiveMeet = null;
        });
      }
    } else {
      // Always update the remaining time for smooth countdown
      setState(() {
        _remainingTime = remaining;
      });
    }
  }

  String _formatDuration(Duration duration) {
    if (duration.isNegative || duration == Duration.zero) {
      return '00:00';
    }

    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    } else {
      return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
  }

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
        double progress =
            (widget.scrollOffset / maxScrollDistance).clamp(0.0, 1.0);

        // Calculate border radius animation progress (delayed start)
        double borderRadiusProgress =
            ((widget.scrollOffset - borderRadiusStartOffset) /
                    (maxScrollDistance - borderRadiusStartOffset))
                .clamp(0.0, 1.0);

        // Calculate border radius (32 to 0 as we scroll up, but starts later)
        double borderRadius = 32.0 * (1.0 - borderRadiusProgress * 1.2);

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
                    key: ValueKey(
                        'greeting-$firstName'), // Key forces rebuild when name changes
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

                  // SafeWalk Active Banner with optimized rendering
                  Consumer<SafewalkProvider>(
                    builder: (context, safewalkProvider, child) {
                      if (!safewalkProvider.isActive) {
                        return const SizedBox.shrink();
                      }

                      // Pre-build the static content to avoid rebuilding on every countdown update
                      return child!;
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF059669), // Success green
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF059669).withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.white24,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.security,
                              color: Colors.white,
                              size: 14,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'SAFEWALK ACTIVE',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Use a separate widget for timer to minimize rebuilds
                          _TimerDisplay(
                              remainingTime: _remainingTime,
                              formatDuration: _formatDuration),
                        ],
                      ),
                    ),
                  ),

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

// Separate widget for timer display to minimize rebuilds of the main banner
class _TimerDisplay extends StatelessWidget {
  final Duration remainingTime;
  final String Function(Duration) formatDuration;

  const _TimerDisplay({
    required this.remainingTime,
    required this.formatDuration,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        formatDuration(remainingTime),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

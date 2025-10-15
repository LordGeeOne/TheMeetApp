import 'dart:async';
import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/styles/app_colors.dart';
import 'package:the_meet_app/styles/app_text_styles.dart';
import 'package:the_meet_app/styles/app_dimensions.dart';
import 'package:the_meet_app/widgets/common/styled_badge.dart';

class MeetCard extends StatefulWidget {
  final Meet meet;
  final VoidCallback? onTap;
  final String? userId;
  final bool isCompact;

  const MeetCard({
    super.key,
    required this.meet,
    this.onTap,
    this.userId,
    this.isCompact = false,
  });

  @override
  State<MeetCard> createState() => _MeetCardState();
}

class _MeetCardState extends State<MeetCard> {
  Timer? _updateTimer;

  @override
  void initState() {
    super.initState();
    _startUpdateTimer();
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    super.dispose();
  }

  void _startUpdateTimer() {
    // Update every minute to refresh the time display
    _updateTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      if (mounted) {
        setState(() {
          // This will trigger a rebuild to update the time display
        });
      }
    });
  }

  // Helper function for time calculation
  (String text, bool isStarted) _getTimeRemaining(DateTime meetTime) {
    final now = DateTime.now();
    final difference = meetTime.difference(now);

    // Debug: Print the exact times being compared
    print('DEBUG TIME CALC:');
    print('  Current time: $now');
    print('  Meet time: $meetTime');
    print('  Difference: ${difference.inMinutes} minutes');
    print('  Difference: ${difference.inHours} hours');

    if (difference.isNegative) {
      // Calculate time elapsed since start
      final elapsed = now.difference(meetTime);
      String timeAgo;

      if (elapsed.inDays > 0) {
        timeAgo = '${elapsed.inDays}d ago';
      } else if (elapsed.inHours > 0) {
        timeAgo = elapsed.inHours == 1 ? '1h ago' : '${elapsed.inHours}h ago';
      } else if (elapsed.inMinutes > 0) {
        timeAgo = '${elapsed.inMinutes}m ago';
      } else {
        timeAgo = 'Just started';
      }
      return ('Started $timeAgo', true);
    }

    // Calculate time remaining until meet starts
    String timeRemaining;
    if (difference.inDays > 0) {
      timeRemaining = '${difference.inDays}d ${difference.inHours % 24}h';
    } else if (difference.inHours > 0) {
      final minutes = difference.inMinutes % 60;
      if (minutes > 0) {
        timeRemaining = '${difference.inHours}h ${minutes.abs()}m';
      } else {
        timeRemaining = '${difference.inHours}h';
      }
    } else if (difference.inMinutes > 0) {
      timeRemaining = '${difference.inMinutes}m';
    } else {
      timeRemaining = 'Now';
    }

    return (timeRemaining, false);
  }

  // Helper method to get icon and color based on meet type
  (IconData, Color) _getTypeIconAndColor(String type) {
    switch (type.toLowerCase()) {
      case 'coffee':
        return (Icons.coffee, Colors.brown);
      case 'study':
        return (Icons.school, AppColors.primaryBlue);
      case 'meal':
        return (Icons.restaurant, AppColors.successGreen);
      case 'activity':
        return (Icons.sports_basketball, AppColors.purpleAccent);
      case 'safewalk':
        return (Icons.security, Colors.red);
      default:
        return (Icons.group, AppColors.primaryBlue);
    }
  }

  // Helper method to build badge - uses the StyledBadge widget
  Widget _buildBadge({
    required Color color,
    required IconData icon,
    required String text,
    bool useMinSize = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.15),
        borderRadius: BorderRadius.circular(useMinSize ? 16 : 20),
        border: Border.all(
          color: Colors.white.withOpacity(0.3),
          width: useMinSize ? 0.5 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: StyledBadge(
            color: Colors.white,
            icon: icon,
            text: text,
            useMinSize: useMinSize,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Determine icon and color based on meet type
    final (typeIcon, typeColor) = _getTypeIconAndColor(widget.meet.type);

    return Card(
      elevation: widget.isCompact ? 3 : 5,
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.symmetric(
          horizontal:
              widget.isCompact ? AppDimensions.spaceMd : AppDimensions.spaceLg,
          vertical: AppDimensions.spaceSm),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        side: BorderSide(
          color: Colors.grey.withOpacity(0.2),
          width: 1,
        ),
      ),
      shadowColor: Colors.black.withOpacity(0.15),
      child: InkWell(
        onTap: widget.onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover Image
            _buildCoverImage(typeIcon, typeColor),

            // Content
            Padding(
              padding: const EdgeInsets.all(AppDimensions.spaceLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    widget.meet.title,
                    style: AppTextStyles.headerMedium.copyWith(
                      fontSize: 18,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppDimensions.spaceSm),

                  // Location
                  Row(
                    children: [
                      const Icon(Icons.location_on,
                          size: AppDimensions.iconSmall,
                          color: AppColors.formIconColor),
                      const SizedBox(width: AppDimensions.spaceXs),
                      Expanded(
                        child: Text(
                          widget.meet.location,
                          style: AppTextStyles.bodySecondary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spaceSm),

                  // Date and Time details for additional context
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        size: AppDimensions.iconSmall,
                        color: AppColors.formIconColor,
                      ),
                      const SizedBox(width: AppDimensions.spaceXs),
                      Text(
                        widget.meet.getFormattedDate(),
                        style: AppTextStyles.bodySecondary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.access_time,
                        size: AppDimensions.iconSmall,
                        color: AppColors.formIconColor,
                      ),
                      const SizedBox(width: AppDimensions.spaceXs),
                      Text(
                        () {
                          final (timeText, isStarted) =
                              _getTimeRemaining(widget.meet.time);
                          return isStarted ? timeText : "Starts in: $timeText";
                        }(),
                        style: AppTextStyles.bodySecondary.copyWith(
                          color: () {
                            final (_, isStarted) =
                                _getTimeRemaining(widget.meet.time);
                            return isStarted
                                ? AppColors.errorText
                                : AppColors.successGreen;
                          }(),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoverImage(IconData typeIcon, Color typeColor) {
    return Stack(
      children: [
        // Base container with image
        SizedBox(
          height: 150,
          width: double.infinity,
          child: _buildCoverImageContent(typeIcon, typeColor),
        ),

        // Gradient overlay for text readability
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: EdgeInsets.symmetric(
                horizontal: AppDimensions.spaceMd,
                vertical: widget.isCompact
                    ? AppDimensions.spaceXs
                    : AppDimensions.spaceSm),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.7),
                  Colors.black.withOpacity(0.2),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
            child: Row(
              children: [
                // Meet type badge - styled like the text version
                _buildBadge(
                  color: typeColor,
                  icon: typeIcon,
                  text: widget.meet.type,
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.only(top: 4),
                  child: _buildBadge(
                    color: widget.meet.participantIds.length >=
                            widget.meet.maxParticipants
                        ? AppColors.errorText
                        : AppColors.successGreen,
                    icon: _getParticipantIcon(),
                    text:
                        '${widget.meet.participantIds.length}/${widget.meet.maxParticipants}',
                    useMinSize: true,
                  ),
                ),
              ],
            ),
          ),
        ),
        // Time remaining indicator was moved inline with calendar date
      ],
    );
  }

  // Helper method for cover image content
  Widget _buildCoverImageContent(IconData typeIcon, Color typeColor) {
    return widget.meet.isDefaultImage
        ? Image.asset(
            widget.meet.displayImageUrl,
            fit: BoxFit.cover,
          )
        : CachedNetworkImage(
            imageUrl: widget.meet.displayImageUrl,
            fit: BoxFit.cover,
            placeholder: (context, url) =>
                _buildSimplePlaceholder(typeIcon, typeColor),
            errorWidget: (context, url, error) =>
                _buildErrorPlaceholder(typeIcon, typeColor),
          );
  }

  // Simple placeholder for loading images
  Widget _buildSimplePlaceholder(IconData icon, Color color) {
    return Container(
      color: color.withOpacity(0.1),
      child: Center(
        child: Icon(
          icon,
          size: 40,
          color: color.withOpacity(0.3),
        ),
      ),
    );
  }

  // Error placeholder with gradient background
  Widget _buildErrorPlaceholder(IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withOpacity(0.4),
            color.withOpacity(0.1),
            color.withOpacity(0.2),
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 40,
              color: color.withOpacity(0.6),
            ),
            const SizedBox(height: 8),
            Text(
              'Image unavailable',
              style: TextStyle(
                color: color.withOpacity(0.6),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper to determine participant icon
  IconData _getParticipantIcon() {
    if (widget.userId != null &&
        widget.meet.participantIds.contains(widget.userId)) {
      return Icons.check_circle;
    }
    return widget.meet.participantCount >= widget.meet.maxParticipants
        ? Icons.group_off
        : Icons.group;
  }
}

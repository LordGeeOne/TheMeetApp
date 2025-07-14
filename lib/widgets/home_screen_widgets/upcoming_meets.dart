import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/pages/meet_details/meet_details_page.dart';
import 'package:the_meet_app/screens/home_screens/all_upcoming_meets_screen.dart';

class UpcomingMeets extends StatelessWidget {
  final List<Meet> upcomingMeets;
  final bool isLoading;
  final bool showShimmer;

  const UpcomingMeets({
    super.key,
    required this.upcomingMeets,
    required this.isLoading,
    required this.showShimmer,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildSectionHeader(
          context,
          'Your Upcoming Meets',
          'View All',
          () => _navigateToAllUpcomingMeets(context, upcomingMeets),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 220,
          child: isLoading || showShimmer
              ? _buildEnhancedShimmerLoading()
              : upcomingMeets.isEmpty
                  ? _buildEmptyState(
                      Icons.calendar_today_rounded,
                      'No upcoming meets',
                      'Create your first meet to get started!',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      scrollDirection: Axis.horizontal,
                      itemCount: upcomingMeets.length,
                      itemBuilder: (context, index) {
                        final meet = upcomingMeets[index];
                        return GestureDetector(
                          onTap: () => _navigateToMeetDetails(context, meet),
                          child: _buildEnhancedUpcomingMeetCard(context, meet),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title,
    String actionText,
    VoidCallback onAction,
  ) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final primaryColor = themeProvider.currentCustomTheme?.colorCategories['Primary Colors']?['Primary Color'] ?? const Color(0xFF667eea);
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
              height: 1.3,
            ),
          ),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              backgroundColor: primaryColor.withOpacity(0.1),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: Text(
              actionText,
              style: TextStyle(
                color: primaryColor,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedUpcomingMeetCard(BuildContext context, Meet meet) {
    final IconData typeIcon = _getIconForMeetType(meet.type);
    final Color typeColor = _getColorForMeetType(meet.type);
    
    return Container(
      width: 200,
      margin: const EdgeInsets.only(right: 16),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade100),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 20,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Enhanced image section
              Stack(
                children: [
                  SizedBox(
                    height: 100,
                    width: double.infinity,
                    child: meet.isDefaultImage
                        ? Image.asset(
                            meet.displayImageUrl,
                            fit: BoxFit.cover,
                          )
                        : Image.network(
                            meet.displayImageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stack) => Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [typeColor.withOpacity(0.3), typeColor.withOpacity(0.1)],
                                ),
                              ),
                              child: Icon(Icons.error, size: 24, color: typeColor),
                            ),
                          ),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: typeColor,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: typeColor.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(typeIcon, size: 12, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(
                            meet.type.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _getTimeRemaining(meet.time),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              // Enhanced content section
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meet.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.location_on_rounded, size: 14, color: Colors.grey[500]),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            meet.location,
                            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.access_time_rounded, size: 14, color: Colors.grey[500]),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            DateFormat('MMM dd, h:mm a').format(meet.time),
                            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.group_rounded, size: 14, color: Colors.grey[500]),
                        const SizedBox(width: 4),
                        Text(
                          '${meet.participantIds.length}/${meet.maxParticipants} joined',
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(IconData icon, String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Icon(
                icon,
                size: 32,
                color: Colors.grey[400],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[600],
                height: 1.3,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnhancedShimmerLoading() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      scrollDirection: Axis.horizontal,
      itemCount: 3,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(right: 16.0),
          child: _buildEnhancedShimmerCard(),
        );
      },
    );
  }

  Widget _buildEnhancedShimmerCard() {
    return SizedBox(
      width: 200,
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 16,
                      width: 140,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 12,
                      width: 100,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      height: 12,
                      width: 120,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper methods
  String _getTimeRemaining(DateTime meetTime) {
    final now = DateTime.now();
    final difference = meetTime.difference(now);
    
    if (difference.isNegative) {
      return 'Started';
    }
    
    if (difference.inDays > 0) {
      return '${difference.inDays}d';
    }
    
    if (difference.inHours > 0) {
      if (difference.inHours == 1) {
        return 'about 1h';
      }
      return '${difference.inHours}h';
    }
    
    if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m';
    }
    
    return 'Now';
  }

  IconData _getIconForMeetType(String meetType) {
    switch (meetType.toLowerCase()) {
      case 'study':
        return Icons.school;
      case 'coffee':
        return Icons.coffee;
      case 'meal':
        return Icons.restaurant;
      case 'activity':
        return Icons.sports_basketball;
      case 'custom':
        return Icons.add_circle_outline;
      default:
        return Icons.group;
    }
  }
  
  Color _getColorForMeetType(String meetType) {
    switch (meetType.toLowerCase()) {
      case 'study':
        return Colors.blue;
      case 'coffee':
        return Colors.brown;
      case 'meal':
        return Colors.orange;
      case 'activity':
        return Colors.green;
      case 'custom':
        return Colors.purple;
      default:
        return Colors.blueGrey;
    }
  }

  // Navigation methods
  void _navigateToMeetDetails(BuildContext context, Meet meet) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MeetDetailScreen(meetId: meet.id)),
    );
  }

  void _navigateToAllUpcomingMeets(BuildContext context, List<Meet> upcomingMeets) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AllUpcomingMeetsScreen(upcomingMeets: upcomingMeets),
      ),
    );
  }
}

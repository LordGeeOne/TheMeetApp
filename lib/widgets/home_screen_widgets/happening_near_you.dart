import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/providers/meet_provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/pages/meet_details/meet_details_page.dart';

class HappeningNearYou extends StatelessWidget {
  final List<Meet> nearbyMeets;
  final bool isLoading;
  final bool showShimmer;

  const HappeningNearYou({
    super.key,
    required this.nearbyMeets,
    required this.isLoading,
    required this.showShimmer,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildSectionHeader(
          context,
          'Happening Near You',
          'Refresh',
          () => Provider.of<MeetProvider>(context, listen: false).refreshMeets(),
        ),
        const SizedBox(height: 16),
        isLoading || showShimmer
            ? Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: _buildEnhancedShimmerLoading(),
              )
            : nearbyMeets.isEmpty
                ? _buildEmptyState(
                    Icons.location_off_rounded,
                    'No meets found nearby',
                    'Try refreshing or check back later',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: nearbyMeets.length,
                    itemBuilder: (context, index) {
                      final meet = nearbyMeets[index];
                      return GestureDetector(
                        onTap: () => _navigateToMeetDetails(context, meet),
                        child: _buildEnhancedNearbyMeetItem(context, meet),
                      );
                    },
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

  Widget _buildEnhancedNearbyMeetItem(BuildContext context, Meet meet) {
    final IconData typeIcon = _getIconForMeetType(meet.type);
    final Color typeColor = _getColorForMeetType(meet.type);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade100),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 15,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Enhanced image section
              Stack(
                children: [
                  SizedBox(
                    width: 120,
                    height: 120,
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
                    top: 8,
                    left: 8,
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
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: typeColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(typeIcon, size: 12, color: typeColor),
                                const SizedBox(width: 4),
                                Text(
                                  meet.type.toUpperCase(),
                                  style: TextStyle(
                                    color: typeColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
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
                          Text(
                            DateFormat('MMM dd, h:mm a').format(meet.time),
                            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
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
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 2,
      itemBuilder: (context, index) {
        return _buildEnhancedShimmerListItem();
      },
    );
  }

  Widget _buildEnhancedShimmerListItem() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: Row(
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 16,
                        width: 150,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        height: 12,
                        width: 180,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 8),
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
}

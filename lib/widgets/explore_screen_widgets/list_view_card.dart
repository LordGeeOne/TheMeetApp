import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/meet.dart';
import '../../pages/meet_details/meet_details_page.dart';

class ListViewCard extends StatelessWidget {
  final Meet meet;
  final String userId;

  const ListViewCard({
    super.key,
    required this.meet,
    required this.userId,
  });

  // Helper function for time remaining calculation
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

  @override
  Widget build(BuildContext context) {
    // Determine icon and color based on meet type
    IconData typeIcon;
    Color typeColor;
    
    switch (meet.type.toLowerCase()) {
      case 'coffee':
        typeIcon = Icons.coffee;
        typeColor = Colors.brown;
        break;
      case 'study':
        typeIcon = Icons.school;
        typeColor = Colors.blue;
        break;
      case 'meal':
        typeIcon = Icons.restaurant;
        typeColor = Colors.orange;
        break;
      case 'activity':
        typeIcon = Icons.sports;
        typeColor = Colors.green;
        break;
      default:
        typeIcon = Icons.group;
        typeColor = Colors.blueGrey;
    }
    
    // Check if the user is already a participant
    final bool isParticipant = meet.participantIds.contains(userId);
    
    return Card(
      elevation: 6,
      margin: const EdgeInsets.only(bottom: 20),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      shadowColor: Colors.black.withOpacity(0.1),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => MeetDetailScreen(meetId: meet.id),
            ),
          );
        },
        child: Column(
          children: [
            // Meet Image
            if (meet.imageUrl.isNotEmpty)
              SizedBox(
                height: 150,
                width: double.infinity,
                child: CachedNetworkImage(
                  imageUrl: meet.imageUrl,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    color: Colors.grey[200],
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: Colors.grey[200],
                    child: const Icon(Icons.error),
                  ),
                ),
              ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title and Type Icon
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          meet.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(typeIcon, color: typeColor),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Location
                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 16, color: Colors.grey),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          meet.location,
                          style: TextStyle(color: Colors.grey[600]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 4),

                  // Time and Participants
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Time
                      Row(
                        children: [
                          const Icon(Icons.access_time, size: 16, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(
                            _getTimeRemaining(meet.time),
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ],
                      ),

                      // Participants
                      Row(
                        children: [
                          Icon(
                            isParticipant ? Icons.check_circle : Icons.group,
                            size: 16,
                            color: isParticipant ? Colors.green : Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${meet.participantIds.length}/${meet.maxParticipants}',
                            style: TextStyle(
                              color: meet.participantIds.length >= meet.maxParticipants
                                  ? Colors.red
                                  : Colors.grey[600],
                            ),
                          ),
                        ],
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
}

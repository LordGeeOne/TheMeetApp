import 'package:cloud_firestore/cloud_firestore.dart';

class Meet {
  final String id;
  final String title;
  final String description;
  final String location;
  final double latitude;
  final double longitude;
  final DateTime time;
  final String type;
  final int maxParticipants;
  final String creatorId;
  final List<String> participantIds;
  final String imageUrl;
  double? distance; // in miles, optional

  Meet({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.latitude,
    required this.longitude,
    required this.time,
    required this.type,
    required this.maxParticipants,
    required this.creatorId,
    required this.participantIds,
    required this.imageUrl,
    this.distance,
  });

  // Factory method to create Meet from Firestore DocumentSnapshot
  factory Meet.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final timestamp = data['time'] as Timestamp;
    
    return Meet(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      location: data['location'] ?? '',
      latitude: (data['latitude'] ?? 0).toDouble(),
      longitude: (data['longitude'] ?? 0).toDouble(),
      time: timestamp.toDate(),
      type: data['type'] ?? 'Custom',
      maxParticipants: data['maxParticipants'] ?? 10,
      creatorId: data['creatorId'] ?? '',
      participantIds: List<String>.from(data['participantIds'] ?? []),
      imageUrl: data['imageUrl'] ?? '',
      distance: data['distance']?.toDouble(),
    );
  }

  // Convert Meet object to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
      'time': Timestamp.fromDate(time),
      'type': type,
      'maxParticipants': maxParticipants,
      'creatorId': creatorId,
      'participantIds': participantIds,
      'imageUrl': imageUrl,
    };
  }

  // Get formatted date (e.g., "Today, 3:00 PM" or "Apr 28, 3:00 PM")
  String getFormattedDate() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final meetDate = DateTime(time.year, time.month, time.day);
    
    final timeStr = '${time.hour > 12 ? time.hour - 12 : time.hour}:${time.minute.toString().padLeft(2, '0')} ${time.hour >= 12 ? 'PM' : 'AM'}';
    
    if (meetDate.isAtSameMomentAs(today)) {
      return 'Today, $timeStr';
    } else if (meetDate.isAtSameMomentAs(tomorrow)) {
      return 'Tomorrow, $timeStr';
    } else {
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[time.month - 1]} ${time.day}, $timeStr';
    }
  }
  
  // Get formatted distance (e.g., "0.3 miles away")
  String getFormattedDistance() {
    if (distance == null) return '';
    return '$distance miles away';
  }
  
  // Get number of participants
  int get participantCount => participantIds.length;
  
  // Check if a user is a participant
  bool isParticipant(String userId) => participantIds.contains(userId);
  
  // Check if a user is the creator
  bool isCreator(String userId) => creatorId == userId;

  // Add currentParticipants getter for compatibility
  int get currentParticipants => participantIds.length;

  // Add status getter (example: open/closed based on participant count)
  String get status =>
      participantIds.length >= maxParticipants ? 'Closed' : 'Open';
}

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
  final String chatId; // Added chatId field
  final String meetStatus; // Added meet status field (active/inactive)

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
    this.chatId = '', // Default to empty string
    this.meetStatus = 'active', // Default to active status
  });

  // Factory method to create Meet from Map (for Supabase data)
  factory Meet.fromMap(Map<String, dynamic> data, String id) {
    try {
      // Try both 'meet_time' (database column) and 'time' (legacy)
      final timeString = (data['meet_time'] ?? data['time']) as String?;
      DateTime time;

      if (timeString != null) {
        // Parse the time and treat it as local time instead of UTC
        print('DEBUG MEET PARSING:');
        print('  Original time string: $timeString');

        // Check if the time is in UTC format (either Z or +00:00)
        bool isUTC = timeString.endsWith('Z') || timeString.contains('+00:00');

        if (isUTC) {
          // Remove the UTC timezone indicators and treat it as local time
          String localTimeString =
              timeString.replaceAll('Z', '').replaceAll('+00:00', '');
          time = DateTime.parse(localTimeString);
          print('  Converted UTC to local: $time');
        } else {
          // Parse as is (already local time)
          time = DateTime.parse(timeString);
          print('  Using parsed time: $time');
        }
      } else {
        time = DateTime.now();
        print('  Using current time: $time');
      }

      // Parse participant_ids from meet_participants
      List<String> participantIds = [];
      try {
        final creatorId = data['creator_id']?.toString();

        // First try to get from meet_participants (new structure)
        if (data['meet_participants'] != null) {
          final meetParticipants = data['meet_participants'];
          final participantsList =
              meetParticipants is List ? meetParticipants : [meetParticipants];

          // Get all active participants
          participantIds = participantsList
              .where((p) => p['status'] == 'active')
              .map((p) => p['user_id'].toString())
              .toList();

          // Always ensure creator is in the list
          if (creatorId != null && !participantIds.contains(creatorId)) {
            participantIds.add(creatorId);
          }
        }
        // Fallback to legacy participant_ids if meet_participants is null
        else if (data['participant_ids'] != null) {
          final participantIdsData = data['participant_ids'];
          if (participantIdsData is List) {
            participantIds = participantIdsData.cast<String>();
          }
          // Ensure creator is included in legacy data too
          if (creatorId != null && !participantIds.contains(creatorId)) {
            participantIds.add(creatorId);
          }
        }
        // If no participants data found, at least include the creator
        else if (creatorId != null) {
          participantIds = [creatorId];
        }
      } catch (e) {
        print('Error parsing participant data for meet $id: $e');
        // Fallback: just include creator
        final creatorId = data['creator_id']?.toString();
        if (creatorId != null) {
          participantIds = [creatorId];
        }
      }

      return Meet(
        id: id,
        title: data['title']?.toString() ?? '',
        description: data['description']?.toString() ?? '',
        location: data['location']?.toString() ?? '',
        latitude: (data['latitude'] ?? 0).toDouble(),
        longitude: (data['longitude'] ?? 0).toDouble(),
        time: time,
        type: data['type']?.toString() ?? 'Custom',
        maxParticipants: data['max_participants'] ?? 10,
        creatorId: data['creator_id']?.toString() ?? '',
        participantIds: participantIds,
        imageUrl: data['image_url']?.toString() ?? '',
        chatId: data['chat_id']?.toString() ?? '',
        meetStatus: data['status']?.toString() ?? 'active',
      );
    } catch (e) {
      print('Error creating Meet from data: $e');
      print('Data: $data');
      // Return a fallback Meet object
      return Meet(
        id: id,
        title: 'Error loading meet',
        description: 'This meet had parsing errors',
        location: 'Unknown',
        latitude: 0.0,
        longitude: 0.0,
        time: DateTime.now(),
        type: 'Custom',
        maxParticipants: 10,
        creatorId: '',
        participantIds: [],
        imageUrl: '',
        chatId: '',
        meetStatus: 'active',
      );
    }
  }

  // Factory method for backward compatibility (can be removed later)
  factory Meet.fromSupabase(Map<String, dynamic> data, String id) {
    return Meet.fromMap(data, id);
  }

  // Factory constructor for creating a new meet
  factory Meet.create({
    required String title,
    required String description,
    required String location,
    required double latitude,
    required double longitude,
    required DateTime time,
    required String type,
    required int maxParticipants,
    required String creatorId,
    String? imageUrl,
  }) {
    return Meet(
      id: '', // Empty ID for new meets
      title: title,
      description: description,
      location: location,
      latitude: latitude,
      longitude: longitude,
      time: time,
      type: type,
      maxParticipants: maxParticipants,
      creatorId: creatorId,
      participantIds: [creatorId], // Creator is the first participant
      imageUrl: imageUrl ?? '', // Default to empty string if no image
      meetStatus: 'active', // Default to active for new meets
    );
  }

  // Create a copy of this Meet with some fields replaced
  Meet copyWith({
    String? id,
    String? title,
    String? description,
    String? location,
    double? latitude,
    double? longitude,
    DateTime? time,
    String? type,
    int? maxParticipants,
    String? creatorId,
    List<String>? participantIds,
    String? imageUrl,
    String? chatId, // Added chatId parameter
    String? meetStatus, // Added meetStatus parameter
  }) {
    return Meet(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      location: location ?? this.location,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      time: time ?? this.time,
      type: type ?? this.type,
      maxParticipants: maxParticipants ?? this.maxParticipants,
      creatorId: creatorId ?? this.creatorId,
      participantIds: participantIds ?? this.participantIds,
      imageUrl: imageUrl ?? this.imageUrl,
      chatId: chatId ?? this.chatId, // Added chatId
      meetStatus: meetStatus ?? this.meetStatus, // Added meetStatus
    );
  }

  // Convert Meet object to Map for Supabase
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
      'meet_time': time.toIso8601String(),
      'type': type,
      'max_participants': maxParticipants,
      'creator_id': creatorId,
      'image_url': imageUrl,
      'chat_id': chatId, // Added chatId to the map
      'status':
          meetStatus, // Map meetStatus field to 'status' column in database
      // Note: participant_ids is handled separately via meet_participants table
    };
  }

  // Get formatted date (e.g., "Today, 3:00 PM" or "Apr 28, 3:00 PM")
  String getFormattedDate() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final meetDate = DateTime(time.year, time.month, time.day);

    final timeStr =
        '${time.hour > 12 ? time.hour - 12 : time.hour}:${time.minute.toString().padLeft(2, '0')} ${time.hour >= 12 ? 'PM' : 'AM'}';

    if (meetDate.isAtSameMomentAs(today)) {
      return 'Today, $timeStr';
    } else if (meetDate.isAtSameMomentAs(tomorrow)) {
      return 'Tomorrow, $timeStr';
    } else {
      final months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ];
      return '${months[time.month - 1]} ${time.day}, $timeStr';
    }
  }

  // Get number of participants
  int get participantCount => participantIds.length;

  // Check if a user is a participant
  bool isParticipant(String userId) => participantIds.contains(userId);

  // Check if a user is the creator
  bool isCreator(String userId) => creatorId == userId;

  // Add status getter (open/closed based on participant count)
  String get status =>
      participantIds.length >= maxParticipants ? 'Closed' : 'Open';

  // Helper getter to handle default cover
  String get displayImageUrl {
    // If imageUrl is empty or refers to a default cover, return the local asset path
    if (imageUrl == 'default_cover' ||
        imageUrl.isEmpty ||
        imageUrl.contains('default2.jpg')) {
      // Return SafeWalk-specific image for SafeWalk meets, fallback to default if not available
      if (type.toLowerCase() == 'safewalk') {
        // For now, use the default image but this can be changed to a specific SafeWalk image
        return 'assets/images/meet_images/default.jpg';
      }
      // Using a local asset instead of a remote URL for other meets
      return 'assets/images/meet_images/default.jpg';
    }
    return imageUrl;
  }

  // Helper to determine if this is an asset path or network image
  bool get isDefaultImage {
    return imageUrl == 'default_cover' ||
        imageUrl.isEmpty ||
        imageUrl.contains('default2.jpg') ||
        imageUrl.startsWith('assets/');
  }

  // Getter for creator name (temporary until we have proper user data)
  String get creatorName => 'User $creatorId';

  // Check if meet has a chat
  bool get hasChat => chatId.isNotEmpty;
}

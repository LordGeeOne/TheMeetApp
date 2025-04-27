import '../models/meet.dart';

class DatabaseService {
  final List<Meet> _meets = [];

  Future<void> loadMeets() async {}

  Future<void> saveMeets() async {}

  Future<List<Meet>> getAvailableMeets() async => _meets;

  Future<String> createMeet({
    required String type,
    required String title,
    required String description,
    required DateTime meetTime,
    required Map<String, dynamic> location,
    required int maxParticipants,
    required Map<String, dynamic> requirements,
    Map<String, dynamic>? additionalDetails,
  }) async {
    // Use dummy values for latitude, longitude, and imageUrl if not provided
    final double latitude = location['latitude'] ?? 0.0;
    final double longitude = location['longitude'] ?? 0.0;
    final String imageUrl = additionalDetails?['imageUrl'] ?? '';
    final meet = Meet(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: type,
      title: title,
      description: description,
      location: location['address'] ?? '',
      latitude: latitude,
      longitude: longitude,
      time: meetTime,
      maxParticipants: maxParticipants,
      creatorId: 'local_user',
      participantIds: ['local_user'],
      imageUrl: imageUrl,
    );
    _meets.add(meet);
    return meet.id;
  }

  Future<void> joinMeet(String meetId) async {
    final meet = _meets.firstWhere((m) => m.id == meetId);
    if (!meet.participantIds.contains('local_user')) {
      meet.participantIds.add('local_user');
    }
  }

  Future<void> leaveMeet(String meetId) async {
    final meet = _meets.firstWhere((m) => m.id == meetId);
    meet.participantIds.remove('local_user');
  }

  Future<Map<String, List<Meet>>> getUserMeetsObjects() async {
    final created = _meets.where((m) => m.creatorId == 'local_user').toList();
    final participating = _meets.where((m) => m.participantIds.contains('local_user')).toList();
    return {'created': created, 'participating': participating};
  }
}

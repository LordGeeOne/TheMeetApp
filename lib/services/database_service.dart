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
    final meet = Meet(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: type,
      title: title,
      description: description,
      createdBy: 'local_user',
      createdAt: DateTime.now(),
      meetTime: meetTime,
      location: location,
      maxParticipants: maxParticipants,
      currentParticipants: 1,
      participants: ['local_user'],
      requirements: requirements,
      status: 'open',
      additionalDetails: additionalDetails ?? {},
      lastUpdated: DateTime.now(),
    );
    _meets.add(meet);
    return meet.id;
  }

  Future<void> joinMeet(String meetId) async {
    final meet = _meets.firstWhere((m) => m.id == meetId);
    if (!meet.participants.contains('local_user')) {
      meet.participants.add('local_user');
      meet.currentParticipants++;
    }
  }

  Future<void> leaveMeet(String meetId) async {
    final meet = _meets.firstWhere((m) => m.id == meetId);
    meet.participants.remove('local_user');
    meet.currentParticipants--;
  }

  Future<Map<String, List<Meet>>> getUserMeetsObjects() async {
    final created = _meets.where((m) => m.createdBy == 'local_user').toList();
    final participating = _meets.where((m) => m.participants.contains('local_user')).toList();
    return {'created': created, 'participating': participating};
  }
}

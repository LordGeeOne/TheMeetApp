import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/providers/config_provider.dart';

class MeetService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ConfigProvider _configProvider;
  
  MeetService(this._configProvider);
  
  // Demo data for meets
  final List<Meet> _demoUpcomingMeets = [
    Meet(
      id: 'demo-meet-1',
      title: 'Coffee Chat at Student Union',
      description: 'Let\'s meet for coffee and talk about our courses and upcoming exams.',
      location: 'Student Union Building',
      latitude: 37.7749,
      longitude: -122.4194,
      time: DateTime.now().add(const Duration(hours: 3)),
      type: 'Coffee',
      maxParticipants: 8,
      creatorId: 'demo-user-1',
      participantIds: ['demo-user-1', 'demo-user-2', 'demo-user-3', 'demo-user-4'],
      imageUrl: 'https://images.unsplash.com/photo-1517231925375-bf2cb42917a5',
    ),
    Meet(
      id: 'demo-meet-2',
      title: 'Study Group for Finals',
      description: 'Preparing for final exams in Calculus and Physics. Everyone is welcome!',
      location: 'Library, Room 204',
      latitude: 37.7755,
      longitude: -122.4130,
      time: DateTime.now().add(const Duration(days: 1, hours: 5, minutes: 30)),
      type: 'Study',
      maxParticipants: 5,
      creatorId: 'demo-user-2',
      participantIds: ['demo-user-2', 'demo-user-3', 'demo-user-5'],
      imageUrl: 'https://images.unsplash.com/photo-1543269865-cbf427effbad',
    ),
    Meet(
      id: 'demo-meet-3',
      title: 'Campus Walk',
      description: 'A casual walk around campus to get some fresh air and relax a bit.',
      location: 'Main Quad',
      latitude: 37.7740,
      longitude: -122.4100,
      time: DateTime.now().add(const Duration(days: 2, hours: 16)),
      type: 'Activity',
      maxParticipants: 6,
      creatorId: 'demo-user-3',
      participantIds: ['demo-user-3', 'demo-user-4'],
      imageUrl: 'https://images.unsplash.com/photo-1501196354995-cbb51c65aaea',
    ),
  ];
  
  final List<Meet> _demoNearbyMeets = [
    Meet(
      id: 'demo-meet-4',
      title: 'Lunch Meetup',
      description: 'Getting lunch together at the Student Center. Join us!',
      location: 'Student Center Dining',
      latitude: 37.7753,
      longitude: -122.4183,
      time: DateTime.now().add(const Duration(minutes: 30)),
      type: 'Meal',
      maxParticipants: 6,
      creatorId: 'demo-user-5',
      participantIds: ['demo-user-5', 'demo-user-6', 'demo-user-7'],
      imageUrl: 'https://images.unsplash.com/photo-1600565193348-f74bd3c7ccdf',
      distance: 0.3,
    ),
    Meet(
      id: 'demo-meet-5',
      title: 'Game Night',
      description: 'Board games and card games. Bring your favorite game!',
      location: 'Recreation Center',
      latitude: 37.7765,
      longitude: -122.4165,
      time: DateTime.now().add(const Duration(hours: 7)),
      type: 'Activity',
      maxParticipants: 12,
      creatorId: 'demo-user-4',
      participantIds: ['demo-user-4', 'demo-user-5', 'demo-user-6', 'demo-user-7', 'demo-user-8', 'demo-user-9', 'demo-user-10', 'demo-user-11'],
      imageUrl: 'https://images.unsplash.com/photo-1511882150382-421056c89033',
      distance: 0.5,
    ),
  ];
  
  // Get upcoming meets
  Future<List<Meet>> getUpcomingMeets() async {
    if (_configProvider.isDemo) {
      return _demoUpcomingMeets;
    } else {
      try {
        final snapshot = await _firestore
            .collection('meets')
            .where('time', isGreaterThan: Timestamp.fromDate(DateTime.now()))
            .orderBy('time')
            .limit(10)
            .get();
            
        return snapshot.docs.map((doc) => Meet.fromFirestore(doc)).toList();
      } catch (e) {
        print('Error fetching upcoming meets: $e');
        return [];
      }
    }
  }
  
  // Get nearby meets with calculated distance
  Future<List<Meet>> getNearbyMeets(double userLat, double userLng) async {
    if (_configProvider.isDemo) {
      return _demoNearbyMeets;
    } else {
      try {
        // In a production app, you would use a spatial query or geohashing
        // This is a simplified approach for demo purposes
        final snapshot = await _firestore
            .collection('meets')
            .where('time', isGreaterThan: Timestamp.fromDate(DateTime.now()))
            .orderBy('time')
            .get();
            
        final meets = snapshot.docs.map((doc) => Meet.fromFirestore(doc)).toList();
        
        // Calculate distance for each meet and sort by distance
        for (var meet in meets) {
          meet.distance = _calculateDistance(userLat, userLng, meet.latitude, meet.longitude);
        }
        
        // Sort and filter by distance (less than 5 miles)
        meets.sort((a, b) => (a.distance ?? 999).compareTo(b.distance ?? 999));
        return meets.where((meet) => (meet.distance ?? 999) < 5).take(10).toList();
      } catch (e) {
        print('Error fetching nearby meets: $e');
        return [];
      }
    }
  }
  
  // Get meets by type
  Future<List<Meet>> getMeetsByType(String type) async {
    if (_configProvider.isDemo) {
      return [..._demoUpcomingMeets, ..._demoNearbyMeets]
          .where((meet) => meet.type.toLowerCase() == type.toLowerCase())
          .toList();
    } else {
      try {
        final snapshot = await _firestore
            .collection('meets')
            .where('type', isEqualTo: type)
            .where('time', isGreaterThan: Timestamp.fromDate(DateTime.now()))
            .orderBy('time')
            .limit(10)
            .get();
            
        return snapshot.docs.map((doc) => Meet.fromFirestore(doc)).toList();
      } catch (e) {
        print('Error fetching meets by type: $e');
        return [];
      }
    }
  }
  
  // Get meet details by id
  Future<Meet?> getMeetById(String meetId) async {
    if (_configProvider.isDemo) {
      final allDemoMeets = [..._demoUpcomingMeets, ..._demoNearbyMeets];
      return allDemoMeets.firstWhere((meet) => meet.id == meetId, orElse: () => allDemoMeets.first);
    } else {
      try {
        final doc = await _firestore.collection('meets').doc(meetId).get();
        if (doc.exists) {
          return Meet.fromFirestore(doc);
        }
        return null;
      } catch (e) {
        print('Error fetching meet by id: $e');
        return null;
      }
    }
  }
  
  // Create a new meet
  Future<String?> createMeet(Meet meet) async {
    if (_configProvider.isDemo) {
      // Just return a mock id for demo mode
      return 'demo-meet-${DateTime.now().millisecondsSinceEpoch}';
    } else {
      try {
        final docRef = await _firestore.collection('meets').add(meet.toMap());
        return docRef.id;
      } catch (e) {
        print('Error creating meet: $e');
        return null;
      }
    }
  }
  
  // Join a meet (add user to participants)
  Future<bool> joinMeet(String meetId, String userId) async {
    if (_configProvider.isDemo) {
      // For demo mode, just pretend it worked
      return true;
    } else {
      try {
        await _firestore.collection('meets').doc(meetId).update({
          'participantIds': FieldValue.arrayUnion([userId])
        });
        return true;
      } catch (e) {
        print('Error joining meet: $e');
        return false;
      }
    }
  }
  
  // Leave a meet (remove user from participants)
  Future<bool> leaveMeet(String meetId, String userId) async {
    if (_configProvider.isDemo) {
      // For demo mode, just pretend it worked
      return true;
    } else {
      try {
        await _firestore.collection('meets').doc(meetId).update({
          'participantIds': FieldValue.arrayRemove([userId])
        });
        return true;
      } catch (e) {
        print('Error leaving meet: $e');
        return false;
      }
    }
  }
  
  // Delete a meet
  Future<bool> deleteMeet(String meetId) async {
    if (_configProvider.isDemo) {
      // For demo mode, just pretend it worked
      return true;
    } else {
      try {
        await _firestore.collection('meets').doc(meetId).delete();
        return true;
      } catch (e) {
        print('Error deleting meet: $e');
        return false;
      }
    }
  }
  
  // Calculate distance between two coordinates in miles
  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const R = 3958.8; // Earth's radius in miles
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    
    final a = 
        (sin(dLat / 2) * sin(dLat / 2)) +
        (cos(_toRadians(lat1)) * cos(_toRadians(lat2)) * sin(dLon / 2) * sin(dLon / 2));
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    final distance = R * c;
    
    return double.parse(distance.toStringAsFixed(1)); // Round to 1 decimal place
  }
  
  double _toRadians(double degree) {
    return degree * (pi / 180);
  }
}

// Helper math functions needed for the distance calculation
double sin(double val) {
  return math.sin(val);
}

double cos(double val) {
  return math.cos(val);
}

double sqrt(double val) {
  return math.sqrt(val);
}

double atan2(double y, double x) {
  return math.atan2(y, x);
}

const double pi = math.pi;
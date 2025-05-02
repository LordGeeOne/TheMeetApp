import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:the_meet_app/models/meet.dart';
import 'package:the_meet_app/providers/config_provider.dart';
import 'package:the_meet_app/services/service_locator.dart';

class MeetProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ConfigProvider _configProvider;
  
  MeetProvider({required ConfigProvider configProvider}) : _configProvider = configProvider;
  
  List<Meet> _upcomingMeets = [];
  List<Meet> _nearbyMeets = [];
  List<Meet> _allMeets = [];
  bool _isLoading = false;
  
  // Getters
  List<Meet> get upcomingMeets => _upcomingMeets;
  List<Meet> get nearbyMeets => _nearbyMeets;
  List<Meet> get allMeets => _allMeets;
  bool get isLoading => _isLoading;
  
  // Get all meets, both upcoming and past
  Future<void> refreshMeets() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final userId = authService.currentUser?.uid;
      
      if (userId == null) {
        throw Exception('User not authenticated');
      }
      
      // Get all meets from the database
      final List<Meet> fetchedMeets = await meetService.getMeets();
      
      if (fetchedMeets.isEmpty) {
        _allMeets = [];
        _upcomingMeets = [];
        _nearbyMeets = [];
        _isLoading = false;
        notifyListeners();
        return;
      }
      
      // Process all meets
      _allMeets = fetchedMeets;
      
      // Filter upcoming meets (today and future)
      final now = DateTime.now();
      _upcomingMeets = _allMeets
          .where((meet) => meet.time.isAfter(now))
          .toList();
      
      // Sort upcoming meets by date (soonest first)
      _upcomingMeets.sort((a, b) => a.time.compareTo(b.time));
      
      // Get nearby meets (within 10 miles)
      _nearbyMeets = _upcomingMeets.toList();
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }
  
  // Fetch a single meet by ID
  Future<Meet?> fetchMeetById(String meetId) async {
    try {
      final doc = await _firestore.collection('meets').doc(meetId).get();
      
      if (doc.exists) {
        return Meet.fromMap(doc.data()!, doc.id);
      }
      return null;
    } catch (e) {
      print('Error fetching meet by ID: $e');
      return null;
    }
  }
  
  // Create a new meet
  Future<String?> createMeet(Meet meet) async {
    try {
      final docRef = await _firestore.collection('meets').add(meet.toMap());
      
      // Create chat collection for this meet
      await _firestore.collection('meetChats').doc(docRef.id).set({
        'createdAt': FieldValue.serverTimestamp(),
        'meetId': docRef.id,
      });
      
      // Add the new meet to local lists
      final newMeet = meet.copyWith(id: docRef.id);
      
      if (meet.time.isAfter(DateTime.now())) {
        _upcomingMeets.add(newMeet);
        _upcomingMeets.sort((a, b) => a.time.compareTo(b.time));
      }
      
      notifyListeners();
      return docRef.id;
    } catch (e) {
      print('Error creating meet: $e');
      return null;
    }
  }
  
  // Update an existing meet
  Future<bool> updateMeet(Meet meet) async {
    try {
      await _firestore.collection('meets').doc(meet.id).update(meet.toMap());
      
      // Update local lists
      final upcomingIndex = _upcomingMeets.indexWhere((m) => m.id == meet.id);
      if (upcomingIndex >= 0) {
        _upcomingMeets[upcomingIndex] = meet;
        _upcomingMeets.sort((a, b) => a.time.compareTo(b.time));
      }
      
      final nearbyIndex = _nearbyMeets.indexWhere((m) => m.id == meet.id);
      if (nearbyIndex >= 0) {
        _nearbyMeets[nearbyIndex] = meet;
      }
      
      notifyListeners();
      return true;
    } catch (e) {
      print('Error updating meet: $e');
      return false;
    }
  }
  
  // Delete a meet
  Future<bool> deleteMeet(String meetId) async {
    try {
      // Delete meet document
      await _firestore.collection('meets').doc(meetId).delete();
      
      // Delete meet chat collection
      await _firestore.collection('meetChats').doc(meetId).delete();
      
      // Delete meet chat messages
      final chatMessages = await _firestore
          .collection('meetChats')
          .doc(meetId)
          .collection('messages')
          .get();
      
      final batch = _firestore.batch();
      for (final doc in chatMessages.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      
      // Update local lists
      _upcomingMeets.removeWhere((meet) => meet.id == meetId);
      _nearbyMeets.removeWhere((meet) => meet.id == meetId);
      notifyListeners();
      
      return true;
    } catch (e) {
      print('Error deleting meet: $e');
      return false;
    }
  }
  
  // Join a meet
  Future<bool> joinMeet(String meetId, String userId) async {
    try {
      // Update the meet document
      await _firestore.collection('meets').doc(meetId).update({
        'participantIds': FieldValue.arrayUnion([userId]),
      });
      
      // Update local lists
      final upcomingIndex = _upcomingMeets.indexWhere((m) => m.id == meetId);
      if (upcomingIndex >= 0) {
        final updatedMeet = _upcomingMeets[upcomingIndex].copyWith(
          participantIds: [..._upcomingMeets[upcomingIndex].participantIds, userId],
        );
        _upcomingMeets[upcomingIndex] = updatedMeet;
      }
      
      final nearbyIndex = _nearbyMeets.indexWhere((m) => m.id == meetId);
      if (nearbyIndex >= 0) {
        final updatedMeet = _nearbyMeets[nearbyIndex].copyWith(
          participantIds: [..._nearbyMeets[nearbyIndex].participantIds, userId],
        );
        _nearbyMeets[nearbyIndex] = updatedMeet;
      }
      
      notifyListeners();
      return true;
    } catch (e) {
      print('Error joining meet: $e');
      return false;
    }
  }
  
  // Leave a meet
  Future<bool> leaveMeet(String meetId, String userId) async {
    try {
      // Get the current meet to check if the user is the creator
      final meetDoc = await _firestore.collection('meets').doc(meetId).get();
      if (!meetDoc.exists) return false;
      
      final meetData = meetDoc.data()!;
      if (meetData['creatorId'] == userId) {
        // If the user is the creator, delete the meet
        return await deleteMeet(meetId);
      } else {
        // If not the creator, just remove from participants
        await _firestore.collection('meets').doc(meetId).update({
          'participantIds': FieldValue.arrayRemove([userId]),
        });
        
        // Update local lists
        final upcomingIndex = _upcomingMeets.indexWhere((m) => m.id == meetId);
        if (upcomingIndex >= 0) {
          final updatedParticipants = _upcomingMeets[upcomingIndex].participantIds
              .where((id) => id != userId)
              .toList();
          final updatedMeet = _upcomingMeets[upcomingIndex].copyWith(
            participantIds: updatedParticipants,
          );
          _upcomingMeets[upcomingIndex] = updatedMeet;
        }
        
        final nearbyIndex = _nearbyMeets.indexWhere((m) => m.id == meetId);
        if (nearbyIndex >= 0) {
          final updatedParticipants = _nearbyMeets[nearbyIndex].participantIds
              .where((id) => id != userId)
              .toList();
          final updatedMeet = _nearbyMeets[nearbyIndex].copyWith(
            participantIds: updatedParticipants,
          );
          _nearbyMeets[nearbyIndex] = updatedMeet;
        }
        
        notifyListeners();
        return true;
      }
    } catch (e) {
      print('Error leaving meet: $e');
      return false;
    }
  }
}
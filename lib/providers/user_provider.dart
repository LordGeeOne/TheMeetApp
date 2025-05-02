import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:the_meet_app/models/user_model.dart';
import 'package:the_meet_app/models/meet.dart';

class UserProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  UserModel? _currentUser;
  List<Meet> _createdMeets = [];
  List<Meet> _joinedMeets = [];
  bool _isLoading = false;
  
  // Getters
  UserModel? get currentUser => _currentUser;
  List<Meet> get createdMeets => _createdMeets;
  List<Meet> get joinedMeets => _joinedMeets;
  List<Meet> get participatingMeets => [..._createdMeets, ..._joinedMeets];
  bool get isLoading => _isLoading;
  String? get userId => _auth.currentUser?.uid;
  
  // Initialize user data
  Future<void> initialize() async {
    if (_auth.currentUser != null) {
      await refreshUserData();
    }
    
    // Listen for auth state changes
    _auth.authStateChanges().listen((User? user) async {
      if (user != null && (user.uid != _currentUser?.uid)) {
        await refreshUserData();
      } else if (user == null) {
        _currentUser = null;
        _createdMeets = [];
        _joinedMeets = [];
        notifyListeners();
      }
    });
  }
  
  // Refresh all user data
  Future<void> refreshUserData() async {
    if (_auth.currentUser == null) return;
    
    _isLoading = true;
    notifyListeners();
    
    try {
      await Future.wait([
        _fetchUserDetails(),
        _fetchUserMeets(),
      ]);
    } catch (e) {
      print('Error refreshing user data: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  // Fetch user details from Firestore
  Future<void> _fetchUserDetails() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;
      
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      
      if (userDoc.exists) {
        _currentUser = UserModel.fromMap(userDoc.data()!, user.uid);
      } else {
        // Create user in Firestore if doesn't exist yet
        final newUser = UserModel(
          uid: user.uid,
          email: user.email ?? '',
          displayName: user.displayName ?? '',
          photoURL: user.photoURL ?? '',
        );
        
        await _firestore.collection('users').doc(user.uid).set(newUser.toMap());
        _currentUser = newUser;
      }
    } catch (e) {
      print('Error fetching user details: $e');
    }
  }
  
  // Fetch meets created by and joined by the user
  Future<void> _fetchUserMeets() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;
      
      // Get current timestamp and past timestamp
      final now = DateTime.now();
      
      // Fetch meets created by the user
      final createdMeetsQuery = await _firestore
          .collection('meets')
          .where('creatorId', isEqualTo: user.uid)
          .where('time', isGreaterThanOrEqualTo: now)
          .orderBy('time', descending: false)
          .get();
      
      _createdMeets = createdMeetsQuery.docs
          .map((doc) => Meet.fromMap(doc.data(), doc.id))
          .toList();
      
      // Fetch meets where user is a participant
      final joinedMeetsQuery = await _firestore
          .collection('meets')
          .where('participantIds', arrayContains: user.uid)
          .where('time', isGreaterThanOrEqualTo: now)
          .orderBy('time', descending: false)
          .get();
      
      _joinedMeets = joinedMeetsQuery.docs
          .map((doc) => Meet.fromMap(doc.data(), doc.id))
          .where((meet) => meet.creatorId != user.uid) // Exclude meets created by user
          .toList();
    } catch (e) {
      print('Error fetching user meets: $e');
      _createdMeets = [];
      _joinedMeets = [];
    }
  }
  
  // Get past meets (both created and joined)
  Future<List<Meet>> getPastMeets() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return [];
      
      final now = DateTime.now();
      final thirtyDaysAgo = now.subtract(const Duration(days: 30));
      
      // Get meets where time is in the past
      final pastMeetsQuery = await _firestore
          .collection('meets')
          .where('time', isLessThan: now)
          .where('time', isGreaterThanOrEqualTo: thirtyDaysAgo)
          .orderBy('time', descending: true)
          .get();
      
      final allPastMeets = pastMeetsQuery.docs
          .map((doc) => Meet.fromMap(doc.data(), doc.id))
          .toList();
      
      // Filter to get only meets created by user or where user is a participant
      return allPastMeets.where((meet) {
        return meet.creatorId == user.uid || meet.participantIds.contains(user.uid);
      }).toList();
    } catch (e) {
      print('Error fetching past meets: $e');
      return [];
    }
  }
  
  // Update user profile
  Future<bool> updateUserProfile({
    String? displayName,
    String? photoURL,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;
      
      final updates = <String, dynamic>{};
      
      if (displayName != null) {
        updates['displayName'] = displayName;
      }
      
      if (photoURL != null) {
        updates['photoURL'] = photoURL;
      }
      
      if (updates.isNotEmpty) {
        await _firestore.collection('users').doc(user.uid).update(updates);
        
        // Update local user model
        _currentUser = _currentUser?.copyWith(
          displayName: displayName ?? _currentUser?.displayName,
          photoURL: photoURL ?? _currentUser?.photoURL,
        );
        
        notifyListeners();
      }
      
      return true;
    } catch (e) {
      print('Error updating user profile: $e');
      return false;
    }
  }
  
  // Public method to load user meets - used in home_screen.dart
  Future<void> loadUserMeets() async {
    await _fetchUserMeets();
    notifyListeners();
  }
}
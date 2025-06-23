import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/alert.dart';
import '../models/meet.dart';
import '../models/safe_button.dart';

/// Service to handle Alert operations for SafeWalk
class AlertService {
  static final AlertService _instance = AlertService._internal();
  factory AlertService() => _instance;
  AlertService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final CollectionReference _alertsRef = FirebaseFirestore.instance.collection('alerts');

  /// Save an alert to Firestore
  Future<String> saveAlert({
    required String meetId,
    required SafeButton button,
    required String userId,
    Meet? meet,
  }) async {
    try {
      final now = DateTime.now();
      final alertData = {
        'meetId': meetId,
        'buttonId': button.id,
        'buttonName': button.name,
        'buttonType': button.type,
        'userId': userId,
        'timestamp': Timestamp.fromDate(now),
        'resolved': false,
        'meetTitle': meet?.title ?? 'Unknown meet',
        'meetType': meet?.type ?? 'Unknown',
        'userLocation': await _getCurrentUserLocation(),
      };

      // Add the alert document to Firestore
      final docRef = await _alertsRef.add(alertData);
      debugPrint('AlertService: Saved alert ${docRef.id} for meet $meetId');
      
      return docRef.id;
    } catch (e) {
      debugPrint('AlertService: Error saving alert: $e');
      rethrow;
    }
  }

  /// Get all alerts for a specific meet
  Future<List<Alert>> getAlertsForMeet(String meetId) async {
    try {
      final querySnapshot = await _alertsRef
          .where('meetId', isEqualTo: meetId)
          .orderBy('timestamp', descending: true)
          .get();
      
      return querySnapshot.docs
          .map((doc) => Alert.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('AlertService: Error getting alerts for meet $meetId: $e');
      return [];
    }
  }

  /// Get all alerts for a specific user
  Future<List<Alert>> getAlertsForUser(String userId) async {
    try {
      final querySnapshot = await _alertsRef
          .where('userId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .get();
      
      return querySnapshot.docs
          .map((doc) => Alert.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('AlertService: Error getting alerts for user $userId: $e');
      return [];
    }
  }

  /// Mark an alert as resolved
  Future<bool> resolveAlert(String alertId, String resolvedByUserId) async {
    try {
      await _alertsRef.doc(alertId).update({
        'resolved': true,
        'resolvedAt': Timestamp.fromDate(DateTime.now()),
        'resolvedBy': resolvedByUserId,
      });
      
      debugPrint('AlertService: Resolved alert $alertId by user $resolvedByUserId');
      return true;
    } catch (e) {
      debugPrint('AlertService: Error resolving alert $alertId: $e');
      return false;
    }
  }

  /// Delete an alert
  Future<bool> deleteAlert(String alertId) async {
    try {
      await _alertsRef.doc(alertId).delete();
      debugPrint('AlertService: Deleted alert $alertId');
      return true;
    } catch (e) {
      debugPrint('AlertService: Error deleting alert $alertId: $e');
      return false;
    }
  }

  /// Stream of alerts for a specific meet
  Stream<List<Alert>> streamAlertsForMeet(String meetId) {
    return _alertsRef
        .where('meetId', isEqualTo: meetId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => 
            snapshot.docs.map((doc) => Alert.fromFirestore(doc)).toList());
  }

  /// Stream of unresolved alerts
  Stream<List<Alert>> streamUnresolvedAlerts() {
    return _alertsRef
        .where('resolved', isEqualTo: false)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => 
            snapshot.docs.map((doc) => Alert.fromFirestore(doc)).toList());
  }

  /// Helper method to get current user location data
  /// For safety alerts, it's important to record where the user was
  Future<Map<String, dynamic>> _getCurrentUserLocation() async {
    // This would ideally use a location service, but for simplicity:
    return {
      'timestamp': Timestamp.fromDate(DateTime.now()),
      'known': false,
      // Actual location would be populated by a location service
    };
  }
}

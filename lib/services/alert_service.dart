import 'package:supabase_flutter/supabase_flutter.dart'; // Replace Firebase
import 'package:flutter/material.dart';
import '../models/alert.dart';
import '../models/meet.dart';
import '../models/safe_button.dart';

/// Service to handle Alert operations for SafeWalk
class AlertService {
  static final AlertService _instance = AlertService._internal();
  factory AlertService() => _instance;
  AlertService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;

  /// Save an alert to Supabase
  Future<String> saveAlert({
    required String meetId,
    required SafeButton button,
    required String userId,
    Meet? meet,
  }) async {
    try {
      final now = DateTime.now();
      final alertData = {
        'meet_id': meetId,
        'button_id': button.id,
        'button_name': button.name,
        'button_type': button.type,
        'user_id': userId,
        'timestamp': now.toIso8601String(),
        'resolved': false,
        'meet_title': meet?.title ?? 'Unknown meet',
        'meet_type': meet?.type ?? 'Unknown',
        'user_location': await _getCurrentUserLocation(),
      };

      final response =
          await _supabase.from('alerts').insert(alertData).select().single();

      debugPrint(
          'AlertService: Saved alert ${response['id']} for meet $meetId');
      return response['id'];
    } catch (e) {
      debugPrint('AlertService: Error saving alert: $e');
      rethrow;
    }
  }

  /// Get all alerts for a specific meet
  Future<List<Alert>> getAlertsForMeet(String meetId) async {
    try {
      final data = await _supabase
          .from('alerts')
          .select()
          .eq('meet_id', meetId)
          .order('timestamp', ascending: false);

      return data.map((doc) => Alert.fromMap(doc)).toList();
    } catch (e) {
      debugPrint('AlertService: Error getting alerts for meet $meetId: $e');
      return [];
    }
  }

  /// Get all alerts for a specific user
  Future<List<Alert>> getAlertsForUser(String userId) async {
    try {
      final data = await _supabase
          .from('alerts')
          .select()
          .eq('user_id', userId)
          .order('timestamp', ascending: false);

      return data.map((doc) => Alert.fromMap(doc)).toList();
    } catch (e) {
      debugPrint('AlertService: Error getting alerts for user $userId: $e');
      return [];
    }
  }

  /// Mark an alert as resolved
  Future<bool> resolveAlert(String alertId, String resolvedByUserId) async {
    try {
      await _supabase.from('alerts').update({
        'resolved': true,
        'resolved_at': DateTime.now().toIso8601String(),
        'resolved_by': resolvedByUserId,
      }).eq('id', alertId);

      debugPrint(
          'AlertService: Resolved alert $alertId by user $resolvedByUserId');
      return true;
    } catch (e) {
      debugPrint('AlertService: Error resolving alert $alertId: $e');
      return false;
    }
  }

  /// Delete an alert
  Future<bool> deleteAlert(String alertId) async {
    try {
      await _supabase.from('alerts').delete().eq('id', alertId);

      debugPrint('AlertService: Deleted alert $alertId');
      return true;
    } catch (e) {
      debugPrint('AlertService: Error deleting alert $alertId: $e');
      return false;
    }
  }

  /// Stream of alerts for a specific meet
  /// TODO: Implement with proper Supabase realtime subscriptions
  Stream<List<Alert>> streamAlertsForMeet(String meetId) {
    // For now, return empty stream to prevent compilation errors
    return Stream.value([]);
  }

  /// Get all alerts from the database
  Future<List<Alert>> getAllAlerts() async {
    try {
      final data = await _supabase
          .from('alerts')
          .select()
          .order('timestamp', ascending: false);

      return data.map((doc) => Alert.fromMap(doc)).toList();
    } catch (e) {
      debugPrint('AlertService: Error getting all alerts: $e');
      return [];
    }
  }

  /// Stream of unresolved alerts
  /// TODO: Implement with proper Supabase realtime subscriptions
  Stream<List<Alert>> streamUnresolvedAlerts() {
    // For now, return empty stream to prevent compilation errors
    return Stream.value([]);
  }

  /// Helper method to get current user location data
  /// For safety alerts, it's important to record where the user was
  Future<Map<String, dynamic>> _getCurrentUserLocation() async {
    // This would ideally use a location service, but for simplicity:
    return {
      'timestamp': DateTime.now().toIso8601String(),
      'known': false,
      // Actual location would be populated by a location service
    };
  }
}

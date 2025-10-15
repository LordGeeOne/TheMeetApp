import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:the_meet_app/models/security_alert.dart';
import 'package:the_meet_app/models/incident_report.dart';
import 'package:the_meet_app/models/officer.dart';

class PatrolOfficerService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Security Alerts Methods
  Future<List<SecurityAlert>> getSecurityAlerts({
    String? priority,
    String? status,
  }) async {
    try {
      final response = await _supabase
          .from('security_alerts')
          .select('*')
          .order('timestamp', ascending: false);

      var alerts = (response as List)
          .map((data) => SecurityAlert.fromMap(data, data['id'].toString()))
          .toList();

      // Filter in Dart if needed
      if (priority != null && priority != 'all') {
        alerts = alerts.where((alert) => alert.priority == priority).toList();
      }
      if (status != null && status != 'all') {
        alerts = alerts.where((alert) => alert.status == status).toList();
      }

      return alerts;
    } catch (e) {
      print('Error fetching security alerts: $e');
      return [];
    }
  }

  Future<void> createSecurityAlert(SecurityAlert alert) async {
    try {
      await _supabase.from('security_alerts').insert(alert.toMap());
    } catch (e) {
      print('Error creating security alert: $e');
      rethrow;
    }
  }

  Future<void> updateSecurityAlert(
      String id, Map<String, dynamic> updates) async {
    try {
      await _supabase.from('security_alerts').update(updates).eq('id', id);
    } catch (e) {
      print('Error updating security alert: $e');
      rethrow;
    }
  }

  Future<void> deleteSecurityAlert(String id) async {
    try {
      await _supabase.from('security_alerts').delete().eq('id', id);
    } catch (e) {
      print('Error deleting security alert: $e');
      rethrow;
    }
  }

  // Incident Reports Methods
  Future<List<IncidentReport>> getIncidentReports({
    String? status,
    String? priority,
  }) async {
    try {
      final response = await _supabase
          .from('incident_reports')
          .select('*')
          .order('timestamp', ascending: false);

      var reports = (response as List)
          .map((data) => IncidentReport.fromMap(data, data['id'].toString()))
          .toList();

      // Filter in Dart if needed
      if (status != null && status != 'all') {
        reports = reports.where((report) => report.status == status).toList();
      }
      if (priority != null && priority != 'all') {
        reports =
            reports.where((report) => report.priority == priority).toList();
      }

      return reports;
    } catch (e) {
      print('Error fetching incident reports: $e');
      return [];
    }
  }

  Future<void> createIncidentReport(IncidentReport report) async {
    try {
      await _supabase.from('incident_reports').insert(report.toMap());
    } catch (e) {
      print('Error creating incident report: $e');
      rethrow;
    }
  }

  Future<void> updateIncidentReport(
      String id, Map<String, dynamic> updates) async {
    try {
      await _supabase.from('incident_reports').update(updates).eq('id', id);
    } catch (e) {
      print('Error updating incident report: $e');
      rethrow;
    }
  }

  // Officer Methods
  Future<Officer?> getOfficer(String officerId) async {
    try {
      final response = await _supabase
          .from('officers')
          .select('*')
          .eq('id', officerId)
          .single();

      return Officer.fromMap(response, response['id'].toString());
    } catch (e) {
      print('Error fetching officer: $e');
      return null;
    }
  }

  Future<void> updateOfficer(String id, Map<String, dynamic> updates) async {
    try {
      await _supabase.from('officers').update(updates).eq('id', id);
    } catch (e) {
      print('Error updating officer: $e');
      rethrow;
    }
  }

  // Dashboard Stats from real database tables
  Future<Map<String, int>> getDashboardStats() async {
    try {
      // Get alerts from the main app's alerts table
      final alertsResponse = await _supabase.from('alerts').select('*');
      
      // Get emergency alerts 
      final emergencyResponse = await _supabase.from('emergency_alerts').select('*');
      
      // Get SafeWalk meets
      final safewalksResponse = await _supabase
          .from('meets')
          .select('*')
          .eq('type', 'SafeWalk');
      
      // Get all active meets for patrol monitoring
      final activeMeetsResponse = await _supabase
          .from('meets')
          .select('*')
          .eq('status', 'active');

      final alerts = alertsResponse as List;
      final emergencyAlerts = emergencyResponse as List;
      final safewalks = safewalksResponse as List;
      final activeMeets = activeMeetsResponse as List;

      return {
        'total_alerts': alerts.length,
        'active_alerts': alerts.where((a) => a['resolved'] == false).length,
        'resolved_alerts': alerts.where((a) => a['resolved'] == true).length,
        'emergency_alerts': emergencyAlerts.where((e) => e['status'] == 'active').length,
        'total_safewalks': safewalks.length,
        'active_safewalks': safewalks.where((s) => s['status'] == 'active').length,
        'active_meets': activeMeets.length,
        'total_reports': emergencyAlerts.length,
        'pending_reports': emergencyAlerts.where((r) => r['status'] == 'active').length,
        'completed_reports': emergencyAlerts.where((r) => r['status'] == 'resolved').length,
      };
    } catch (e) {
      print('Error fetching dashboard stats: $e');
      return {
        'total_alerts': 0,
        'active_alerts': 0,
        'resolved_alerts': 0,
        'emergency_alerts': 0,
        'total_safewalks': 0,
        'active_safewalks': 0,
        'active_meets': 0,
        'total_reports': 0,
        'pending_reports': 0,
        'completed_reports': 0,
      };
    }
  }

  // Get SafeWalk meets for monitoring
  Future<List<Map<String, dynamic>>> getActiveSafeWalks() async {
    try {
      final response = await _supabase
          .from('meets')
          .select('''
            *,
            meet_participants!inner (
              user_id,
              status
            )
          ''')
          .eq('type', 'SafeWalk')
          .or('status.eq.active,status.eq.scheduled')
          .order('meet_time', ascending: true);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching active SafeWalks: $e');
      return [];
    }
  }

  // Get emergency alerts for incident reports
  Future<List<Map<String, dynamic>>> getEmergencyAlerts({
    String? status,
  }) async {
    try {
      final queryBuilder = _supabase
          .from('emergency_alerts')
          .select('''
            *,
            meets!emergency_alerts_meet_id_fkey (
              title,
              type,
              location
            )
          ''');

      if (status != null && status != 'all') {
        queryBuilder.eq('status', status);
      }

      final response = await queryBuilder.order('timestamp', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching emergency alerts: $e');
      return [];
    }
  }

  // Update emergency alert status
  Future<bool> updateEmergencyAlertStatus(String alertId, String status) async {
    try {
      await _supabase
          .from('emergency_alerts')
          .update({
            'status': status,
            'response_time': status == 'responded' ? DateTime.now().toIso8601String() : null,
            'resolved_time': status == 'resolved' ? DateTime.now().toIso8601String() : null,
          })
          .eq('id', alertId);
      return true;
    } catch (e) {
      print('Error updating emergency alert status: $e');
      return false;
    }
  }

  // Get officer profile from user_details
  Future<Map<String, dynamic>?> getOfficerProfile(String email) async {
    try {
      final response = await _supabase
          .from('user_details')
          .select('*')
          .eq('email', email)
          .maybeSingle();

      return response;
    } catch (e) {
      print('Error fetching officer profile: $e');
      return null;
    }
  }
}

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

  // Dashboard Stats
  Future<Map<String, int>> getDashboardStats() async {
    try {
      final alertsResponse =
          await _supabase.from('security_alerts').select('*');

      final reportsResponse =
          await _supabase.from('incident_reports').select('*');

      final alerts = alertsResponse as List;
      final reports = reportsResponse as List;

      return {
        'total_alerts': alerts.length,
        'active_alerts': alerts.where((a) => a['status'] == 'active').length,
        'resolved_alerts':
            alerts.where((a) => a['status'] == 'resolved').length,
        'total_reports': reports.length,
        'pending_reports':
            reports.where((r) => r['status'] == 'pending').length,
        'completed_reports':
            reports.where((r) => r['status'] == 'completed').length,
      };
    } catch (e) {
      print('Error fetching dashboard stats: $e');
      return {
        'total_alerts': 0,
        'active_alerts': 0,
        'resolved_alerts': 0,
        'total_reports': 0,
        'pending_reports': 0,
        'completed_reports': 0,
      };
    }
  }
}

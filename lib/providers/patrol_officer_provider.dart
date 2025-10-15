import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:the_meet_app/models/alert.dart';
import 'package:the_meet_app/services/alert_service.dart';
import 'package:the_meet_app/models/meet.dart';

class PatrolOfficerProvider with ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  final AlertService _alertService = AlertService();

  // Dashboard stats
  Map<String, int> _dashboardStats = {};
  Map<String, int> get dashboardStats => _dashboardStats;

  // Security alerts (using real Alert model)
  List<Alert> _securityAlerts = [];
  List<Alert> get securityAlerts => _securityAlerts;

  // Incident reports (using Meet model for actual incidents)
  List<Meet> _incidentReports = [];
  List<Meet> get incidentReports => _incidentReports;

  // Emergency alerts
  List<Map<String, dynamic>> _emergencyAlerts = [];
  List<Map<String, dynamic>> get emergencyAlerts => _emergencyAlerts;

  // SafeWalk logs
  List<Map<String, dynamic>> _safeWalkLogs = [];
  List<Map<String, dynamic>> get safeWalkLogs => _safeWalkLogs;

  // Users data
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> get users => _users;

  // Loading states
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  /// Load all dashboard data
  Future<void> loadDashboardData() async {
    _isLoading = true;
    notifyListeners();

    try {
      await Future.wait([
        _loadDashboardStats(),
        _loadSecurityAlerts(),
        _loadEmergencyAlerts(),
        _loadSafeWalkLogs(),
      ]);
    } catch (e) {
      debugPrint('Error loading dashboard data: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load dashboard statistics
  Future<void> _loadDashboardStats() async {
    try {
      // Get alerts statistics
      final alertsData = await _supabase.from('alerts').select('resolved');
      final totalAlerts = alertsData.length;
      final activeAlerts =
          alertsData.where((alert) => !alert['resolved']).length;
      final resolvedAlerts = totalAlerts - activeAlerts;

      // Get meets statistics (incidents are emergency meets)
      final meetsData = await _supabase
          .from('meets')
          .select('status, emergency_triggered_by')
          .or('status.eq.emergency,emergency_triggered_by.not.is.null');

      final totalReports = meetsData.length;
      final pendingReports = meetsData
          .where((meet) =>
              meet['status'] == 'emergency' ||
              meet['emergency_triggered_by'] != null)
          .length;

      // Get emergency alerts statistics
      final emergencyData =
          await _supabase.from('emergency_alerts').select('status');

      final activeEmergencies =
          emergencyData.where((alert) => alert['status'] == 'active').length;

      // Get active safewalks statistics
      final safewalksData = await _supabase
          .from('meets')
          .select('id')
          .eq('type', 'SafeWalk')
          .eq('status', 'active');

      _dashboardStats = {
        'active_alerts': activeAlerts,
        'resolved_alerts': resolvedAlerts,
        'total_alerts': totalAlerts,
        'pending_reports': pendingReports,
        'total_reports': totalReports,
        'active_emergencies': activeEmergencies,
        'total_emergencies': emergencyData.length,
        'active_safewalks': safewalksData.length,
      };
    } catch (e) {
      debugPrint('Error loading dashboard stats: $e');
      _dashboardStats = {};
    }
  }

  /// Load security alerts from the alerts table
  Future<void> _loadSecurityAlerts() async {
    try {
      _securityAlerts = await _alertService.getAllAlerts();
    } catch (e) {
      debugPrint('Error loading security alerts: $e');
      _securityAlerts = [];
    }
  }

  /// Load emergency alerts
  Future<void> _loadEmergencyAlerts() async {
    try {
      final data = await _supabase.from('emergency_alerts').select('''
            *,
            meets:meet_id (
              title,
              type,
              location
            ),
            user_details:user_id (
              display_name,
              email
            )
          ''').order('timestamp', ascending: false);

      _emergencyAlerts = List<Map<String, dynamic>>.from(data);
    } catch (e) {
      debugPrint('Error loading emergency alerts: $e');
      _emergencyAlerts = [];
    }
  }

  /// Load SafeWalk logs
  Future<void> _loadSafeWalkLogs() async {
    try {
      final data = await _supabase.from('safewalk_logs').select('''
            *,
            meets:meet_id (
              title,
              location,
              meet_time
            )
          ''').order('scheduled_time', ascending: false).limit(50);

      _safeWalkLogs = List<Map<String, dynamic>>.from(data);
    } catch (e) {
      debugPrint('Error loading SafeWalk logs: $e');
      _safeWalkLogs = [];
    }
  }

  /// Load incident reports (emergency meets)
  Future<void> loadIncidentReports() async {
    try {
      final data = await _supabase
          .from('meets')
          .select('*')
          .or('status.eq.emergency,emergency_triggered_by.not.is.null')
          .order('created_at', ascending: false);

      _incidentReports = data
          .map<Meet>((meetData) => Meet.fromMap(meetData, meetData['id']))
          .toList();
    } catch (e) {
      debugPrint('Error loading incident reports: $e');
      _incidentReports = [];
    }
    notifyListeners();
  }

  /// Load user data for monitoring
  Future<void> loadUsers() async {
    try {
      final data = await _supabase.from('user_details').select('''
            *,
            users:id (
              last_sign_in
            )
          ''').order('last_seen', ascending: false).limit(100);

      _users = List<Map<String, dynamic>>.from(data);
    } catch (e) {
      debugPrint('Error loading users: $e');
      _users = [];
    }
    notifyListeners();
  }

  /// Get active SafeWalks
  Future<List<Map<String, dynamic>>> getActiveSafeWalks() async {
    try {
      final data = await _supabase.from('safewalk_logs').select('''
            *,
            meets:meet_id (
              title,
              location,
              meet_time,
              status
            ),
            user_details:creator_id (
              display_name,
              email,
              phone_number
            )
          ''').eq('status', 'active').order('scheduled_time', ascending: true);

      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      debugPrint('Error getting active SafeWalks: $e');
      return [];
    }
  }

  /// Resolve an emergency alert
  Future<bool> resolveEmergencyAlert(String alertId, String officerId) async {
    try {
      await _supabase.from('emergency_alerts').update({
        'status': 'resolved',
        'resolved_time': DateTime.now().toIso8601String(),
        'response_time': DateTime.now().toIso8601String(),
      }).eq('id', alertId);

      // Refresh emergency alerts
      await _loadEmergencyAlerts();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error resolving emergency alert: $e');
      return false;
    }
  }

  /// Update SafeWalk status
  Future<bool> updateSafeWalkStatus(String logId, String newStatus) async {
    try {
      await _supabase.from('safewalk_logs').update({
        'status': newStatus,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', logId);

      // Refresh SafeWalk logs
      await _loadSafeWalkLogs();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error updating SafeWalk status: $e');
      return false;
    }
  }

  /// Get meet details for incident reports
  Future<Map<String, dynamic>?> getMeetDetails(String meetId) async {
    try {
      final data = await _supabase.from('meets').select('''
            *,
            user_details:creator_id (
              display_name,
              email,
              phone_number
            ),
            meet_participants (
              user_id,
              status,
              user_details:user_id (
                display_name,
                email
              )
            ),
            emergency_alerts (
              *
            )
          ''').eq('id', meetId).single();

      return data;
    } catch (e) {
      debugPrint('Error getting meet details: $e');
      return null;
    }
  }

  /// Get chat messages for a meet (for incident investigation)
  Future<List<Map<String, dynamic>>> getChatMessages(String chatId) async {
    try {
      final data = await _supabase.from('messages').select('''
            *,
            user_details:sender_id (
              display_name
            )
          ''').eq('chat_id', chatId).order('created_at', ascending: true);

      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      debugPrint('Error getting chat messages: $e');
      return [];
    }
  }

  /// Search functionality
  Future<List<Map<String, dynamic>>> searchAlerts(String query) async {
    try {
      final data = await _supabase
          .from('alerts')
          .select('''
            *,
            meets:meet_id (
              title,
              type,
              location
            )
          ''')
          .or('button_name.ilike.%$query%,meets.title.ilike.%$query%,meets.location.ilike.%$query%')
          .order('timestamp', ascending: false);

      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      debugPrint('Error searching alerts: $e');
      return [];
    }
  }

  /// Get statistics for a date range
  Future<Map<String, dynamic>> getStatisticsForPeriod({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final startIso = startDate.toIso8601String();
      final endIso = endDate.toIso8601String();

      // Get alerts in period
      final alertsData = await _supabase
          .from('alerts')
          .select('*')
          .gte('timestamp', startIso)
          .lte('timestamp', endIso);

      // Get emergency alerts in period
      final emergencyData = await _supabase
          .from('emergency_alerts')
          .select('*')
          .gte('timestamp', startIso)
          .lte('timestamp', endIso);

      // Get SafeWalks in period
      final safeWalksData = await _supabase
          .from('safewalk_logs')
          .select('*')
          .gte('created_at', startIso)
          .lte('created_at', endIso);

      return {
        'total_alerts': alertsData.length,
        'resolved_alerts':
            alertsData.where((a) => a['resolved'] == true).length,
        'total_emergencies': emergencyData.length,
        'active_emergencies':
            emergencyData.where((e) => e['status'] == 'active').length,
        'total_safewalks': safeWalksData.length,
        'completed_safewalks':
            safeWalksData.where((s) => s['status'] == 'completed').length,
      };
    } catch (e) {
      debugPrint('Error getting statistics for period: $e');
      return {};
    }
  }

  /// Clear all data (for logout or refresh)
  void clearData() {
    _dashboardStats = {};
    _securityAlerts = [];
    _incidentReports = [];
    _emergencyAlerts = [];
    _safeWalkLogs = [];
    _users = [];
    notifyListeners();
  }
}

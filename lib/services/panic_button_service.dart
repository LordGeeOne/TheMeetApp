import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/meet.dart';
import '../models/safe_button.dart';
import '../providers/safe_button_provider.dart';
import '../services/global_safewalk_monitor.dart';
import '../services/global_safewalk_monitor.dart';

class PanicButtonService {
  static final PanicButtonService _instance = PanicButtonService._internal();
  factory PanicButtonService() => _instance;
  PanicButtonService._internal();

  static const platform = MethodChannel('com.echoless.the_meet_app/volume_buttons');
  bool _isActive = false;
  Meet? _activeMeet;
  SafeButtonProvider? _safeButtonProvider;
  
  late FlutterLocalNotificationsPlugin _notificationsPlugin;
  bool _notificationsInitialized = false;
  
  bool get isActive => _isActive;
  Meet? get activeMeet => _activeMeet;

  /// Initialize the service with required dependencies
  void initialize(SafeButtonProvider safeButtonProvider, BuildContext context) {
    _safeButtonProvider = safeButtonProvider;
    _setupPanicButtonListener();
    _initializeNotifications();
  }

  /// Initialize notification system
  Future<void> _initializeNotifications() async {
    if (_notificationsInitialized) return;
    
    try {
      _notificationsPlugin = FlutterLocalNotificationsPlugin();
      
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings();
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );
      
      await _notificationsPlugin.initialize(initSettings);
      _notificationsInitialized = true;
      debugPrint('✅ Panic notification system initialized');
    } catch (e) {
      debugPrint('❌ Failed to initialize notifications: $e');
    }
  }

  /// Setup panic button listener
  void _setupPanicButtonListener() {
    platform.setMethodCallHandler((call) async {
      if (call.method == 'buttonPressed' && _isActive) {
        final String action = call.arguments['action'];
        final String type = call.arguments['type'] ?? 'volume';
        await _handlePanicButtonPress(action, type);
        return true;
      }
      return null;
    });
  }
  /// Handle panic button press
  Future<void> _handlePanicButtonPress(String action, String type) async {
    if (!_isActive || _safeButtonProvider == null || _activeMeet == null) {
      debugPrint('⚠️ Panic button pressed but service not active or not configured');
      return;
    }

    final registeredButton = _findRegisteredButton(action, type);
    if (registeredButton == null) {
      debugPrint('❌ Unregistered button pressed: $action ($type)');
      await _showWarningNotification('⚠️ Unregistered panic button pressed');
      return;
    }

    // Sync the global monitor with the service to ensure it's monitoring the same meet
    // This is CRITICAL to make the UI feedback work
    final monitor = GlobalSafeWalkMonitor();
    monitor.syncWithGlobalService();
    
    // Notify the global monitor to update UI
    await monitor.handlePanicTrigger(registeredButton, _activeMeet!.id);
    
    await handlePanic(registeredButton, _activeMeet!.id);
  }

  /// Handle a panic button trigger
  Future<void> handlePanic(SafeButton button, String meetId) async {
    if (!_isActive || _activeMeet?.id != meetId) {
      debugPrint('❌ PanicButtonService: Ignoring panic for inactive/different meet');
      return;
    }

    try {
      debugPrint('🚨 PANIC BUTTON TRIGGERED');
      debugPrint('   - Button: ${button.name}');
      debugPrint('   - Meet: ${_activeMeet?.title}');

      await _showPanicNotification(
        '🚨 EMERGENCY ALERT',
        'SafeWalk: ${_activeMeet?.title} - ${button.name} triggered'
      );

      await _triggerPanicActions(button);
      
    } catch (e) {
      debugPrint('❌ PanicButtonService: Error handling panic: $e');
      rethrow;
    }
  }

  /// Trigger emergency response actions
  Future<void> _triggerPanicActions(SafeButton button) async {
    final now = DateTime.now();
    final meetId = _activeMeet?.id ?? 'Unknown';
    final meetTitle = _activeMeet?.title ?? 'Unknown SafeWalk';
    final route = _activeMeet?.location ?? 'Unknown Route';
    
    debugPrint('🚨 EMERGENCY RESPONSE INITIATED 🚨');
    debugPrint('═══════════════════════════════════════════════════');
    debugPrint('TIMESTAMP: $now');
    debugPrint('MEET: $meetTitle ($meetId)');
    debugPrint('ROUTE: $route');
    debugPrint('BUTTON: ${button.name}');
    debugPrint('═══════════════════════════════════════════════════');

    // Simulate emergency response
    await Future.delayed(const Duration(milliseconds: 200));
    debugPrint('✅ Emergency contacts notified');
    await Future.delayed(const Duration(milliseconds: 150));
    debugPrint('✅ Campus security alerted');
    await Future.delayed(const Duration(milliseconds: 100));
    debugPrint('✅ Location shared');
    await Future.delayed(const Duration(milliseconds: 150));
    debugPrint('✅ Incident logged');
  }

  /// Find registered safe button
  SafeButton? _findRegisteredButton(String action, String type) {
    if (_safeButtonProvider == null) return null;
    
    try {
      return _safeButtonProvider!.safeButtons.firstWhere(
        (button) => button.action == action && button.type == type,
      );
    } catch (e) {
      return null;
    }
  }

  /// Show panic notification
  Future<void> _showPanicNotification(String title, String body) async {
    if (!_notificationsInitialized) return;

    const androidDetails = AndroidNotificationDetails(
      'panic_channel',
      'Panic Alerts',
      channelDescription: 'High priority alerts for panic button triggers',
      importance: Importance.high,
      priority: Priority.high,
      enableVibration: true,
      enableLights: true,
      ledColor: Color.fromARGB(255, 255, 0, 0),
      ledOnMs: 1000,
      ledOffMs: 500,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
    );
  }

  /// Show warning notification
  Future<void> _showWarningNotification(String message) async {
    if (!_notificationsInitialized) return;

    const androidDetails = AndroidNotificationDetails(
      'warning_channel',
      'Warning Alerts',
      channelDescription: 'Warning notifications',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(
      1002,
      'Warning',
      message,
      details,
    );
  }

  /// Show status notification
  Future<void> _showStatusNotification(String message) async {
    if (!_notificationsInitialized) return;

    const androidDetails = AndroidNotificationDetails(
      'status_channel',
      'SafeWalk Status',
      channelDescription: 'SafeWalk monitoring status',
      importance: Importance.low,
      priority: Priority.low,
      icon: '@mipmap/ic_launcher',
      ongoing: true,
      autoCancel: false,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: false,
      presentBadge: false,
      presentSound: false,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(
      1003,
      'SafeWalk Active',
      message,
      details,
    );
  }

  /// Activate for a meet
  Future<void> activateForMeet(Meet meet) async {
    if (!_isSafeWalkMeet(meet)) {
      debugPrint('❌ Not a SafeWalk meet');
      return;
    }

    _activeMeet = meet;
    _isActive = true;
    
    try {
      await platform.invokeMethod('startListening');
      
      final now = DateTime.now();
      debugPrint('🚨 PANIC MONITORING ACTIVATED');
      debugPrint('   - Meet: ${meet.title} (${meet.id})');
      debugPrint('   - Route: ${meet.location}');
      debugPrint('   - Time: ${meet.time}');
      debugPrint('   - Activated: $now');

      await _showStatusNotification(
        '🚨 SafeWalk Monitoring Active: ${meet.title}'
      );
    } catch (e) {
      debugPrint('❌ Failed to activate: $e');
    }
  }

  /// Deactivate monitoring
  Future<void> deactivate() async {
    if (!_isActive) return;

    try {
      await platform.invokeMethod('stopListening');
      
      final now = DateTime.now();
      debugPrint('🔒 PANIC MONITORING DEACTIVATED');
      debugPrint('   - Meet: ${_activeMeet?.title}');
      debugPrint('   - Time: $now');

      await _showStatusNotification('🔒 SafeWalk Monitoring Stopped');
      
      _isActive = false;
      _activeMeet = null;
    } catch (e) {
      debugPrint('❌ Failed to deactivate: $e');
    }
  }

  /// Test functionality
  Future<void> testPanicButton() async {
    if (_safeButtonProvider != null && _safeButtonProvider!.safeButtons.isNotEmpty) {
      final testButton = _safeButtonProvider!.safeButtons.first;
      await _handlePanicButtonPress(testButton.action, testButton.type);
    }
  }

  /// Check if meet is SafeWalk
  bool _isSafeWalkMeet(Meet meet) {
    return meet.type.toLowerCase() == 'safewalk';
  }

  /// Get service status
  Map<String, dynamic> getStatus() {
    return {
      'isActive': _isActive,
      'activeMeet': _activeMeet?.title,
      'activeMeetId': _activeMeet?.id,
      'registeredButtons': _safeButtonProvider?.safeButtons.length ?? 0,
    };
  }

  /// Cleanup resources
  void dispose() {
    deactivate();
    _safeButtonProvider = null;
  }
}

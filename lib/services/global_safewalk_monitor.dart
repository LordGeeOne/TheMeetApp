import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/meet.dart';
import '../models/safe_button.dart';
import '../services/panic_button_service.dart';
import '../services/alert_service.dart';
import 'global_safewalk_service.dart';

/// A centralized monitoring service for SafeWalk functionality
/// This consolidates monitoring logic that was previously scattered
/// across different components
class GlobalSafeWalkMonitor {  static final GlobalSafeWalkMonitor _instance = GlobalSafeWalkMonitor._internal();
  factory GlobalSafeWalkMonitor() => _instance;
  GlobalSafeWalkMonitor._internal() {
    // Initialize automatically on creation
    _initializeAsync();
  }
  
  // Handle async initialization
  Future<void> _initializeAsync() async {
    await initialize();
  }

  final Set<String> _activeMeetIds = {};
  final Map<String, Meet> _activeMeets = {}; // Store actual Meet objects
  final _monitoringController = StreamController<Map<String, dynamic>>.broadcast();
  Timer? _statusUpdateTimer;
  bool _isInitialized = false;
  DateTime? _lastButtonPressTime;
  SafeButton? _lastButtonPressed;

  // Getters
  Stream<Map<String, dynamic>> get monitoringStream => _monitoringController.stream;
  bool get isMonitoring => _activeMeetIds.isNotEmpty;
  Set<String> get activeMeetIds => Set.from(_activeMeetIds);
  SafeButton? get lastButtonPressed => _lastButtonPressed;
    // Get the most recent SafeWalk meet (closest to current time)
  Meet? get mostRecentActiveMeet {
    if (_activeMeets.isEmpty) return null;
    
    final now = DateTime.now();
    Meet? mostRecent;
    Duration? smallestDiff;
    
    // Find the meet that's closest to current time
    for (final meet in _activeMeets.values) {
      final timeDiff = now.difference(meet.time).abs();
      if (smallestDiff == null || timeDiff < smallestDiff) {
        mostRecent = meet;
        smallestDiff = timeDiff;
      }
    }
    
    return mostRecent;
  }  /// Initialize the monitor
  Future<void> initialize() async {
    if (_isInitialized) return;
    _isInitialized = true;
    _startStatusUpdates();
    
    // Sync with GlobalSafeWalkService on initialization
    await syncWithGlobalService();
    
    debugPrint('GlobalSafeWalkMonitor: Initialized');
  }

  /// Start monitoring a specific SafeWalk meet
  void startMonitoring(Meet meet) {
    if (!_isInitialized) initialize();
    
    if (!_activeMeetIds.contains(meet.id)) {
      _activeMeetIds.add(meet.id);
      _activeMeets[meet.id] = meet; // Add meet to active meets
      _updateMonitoringStatus();
      debugPrint('GlobalSafeWalkMonitor: Started monitoring meet ${meet.id}');
    }
  }

  /// Stop monitoring a specific SafeWalk meet
  void stopMonitoring(String meetId) {
    if (_activeMeetIds.remove(meetId)) {
      _activeMeets.remove(meetId); // Remove meet from active meets
      _updateMonitoringStatus();
      debugPrint('GlobalSafeWalkMonitor: Stopped monitoring meet $meetId');
    }
  }

  /// Validate safe buttons for a meet
  bool validateSafeButtons(List<SafeButton> buttons) {
    if (buttons.isEmpty) {
      debugPrint('GlobalSafeWalkMonitor: No safe buttons configured');
      return false;
    }

    final invalidButtons = buttons.where((button) => !button.isValid()).toList();
    if (invalidButtons.isNotEmpty) {
      debugPrint('GlobalSafeWalkMonitor: Found invalid buttons: ${invalidButtons.map((b) => b.name).join(', ')}');
      return false;
    }

    return true;
  }  /// Handle a panic button trigger
  Future<void> handlePanicTrigger(SafeButton button, String meetId) async {
    // Validate inputs
    if (button.id.isEmpty || meetId.isEmpty) {
      debugPrint('GlobalSafeWalkMonitor: Invalid button or meetId');
      return;
    }
    
    if (!_activeMeetIds.contains(meetId)) {
      debugPrint('GlobalSafeWalkMonitor: Ignoring trigger for inactive meet $meetId');
      return;
    }

    // Check if the button was recently triggered (if the method is available)
    bool recentlyTriggered = false;
    try {
      recentlyTriggered = button.wasRecentlyTriggered();
    } catch (e) {
      debugPrint('GlobalSafeWalkMonitor: Error checking if button was recently triggered: $e');
    }
    
    if (recentlyTriggered) {
      debugPrint('GlobalSafeWalkMonitor: Button ${button.name} was recently triggered, ignoring');
      return;
    }

    try {
      // Store the button press information
      _lastButtonPressed = button;
      _lastButtonPressTime = DateTime.now();
      
      // Get the associated meet data if available
      final meet = _activeMeets[meetId];
      
      // Save the alert to Firestore
      try {
        // Try to get the user ID, defaulting to the meet creator if not available
        final String userId = meet?.creatorId ?? 'unknown';
        
        // Use the AlertService to save the alert
        final alertId = await AlertService().saveAlert(
          meetId: meetId,
          button: button,
          userId: userId,
          meet: meet,
        );
        
        debugPrint('GlobalSafeWalkMonitor: Saved alert $alertId to Firestore');
      } catch (alertError) {
        debugPrint('GlobalSafeWalkMonitor: Error saving alert to Firestore: $alertError');
        // Continue processing even if alert saving fails
      }
      
      // Update status immediately to show the button press
      _updateMonitoringStatus();
      
      // Clear the button press after 5 seconds
      Timer(const Duration(seconds: 5), () {
        _lastButtonPressed = null;
        _updateMonitoringStatus();
      });
      
      await PanicButtonService().handlePanic(button, meetId);
      debugPrint('GlobalSafeWalkMonitor: Handled panic trigger for button ${button.name}');
    } catch (e) {
      debugPrint('GlobalSafeWalkMonitor: Error handling panic trigger: $e');
    }
  }/// Start periodic status updates
  void _startStatusUpdates() {
    _statusUpdateTimer?.cancel();
    _statusUpdateTimer = Timer.periodic(
      const Duration(seconds: 10), // More frequent updates
      (_) async {
        // Sync with service
        await syncWithGlobalService();
        // Update status
        _updateMonitoringStatus();
      },
    );
  }  /// Update the monitoring status
  void _updateMonitoringStatus() {
    if (!_monitoringController.isClosed) {
      try {
        final recentMeet = mostRecentActiveMeet;
        final Map<String, dynamic> recentMeetData = recentMeet != null ? {
          'id': recentMeet.id,
          'title': recentMeet.title,
          'time': recentMeet.time.toIso8601String(),
          'endTime': recentMeet.time.add(const Duration(hours: 2)).toIso8601String(), // Assuming 2 hour duration
        } : {};
        
        // Safely prepare button press data
        Map<String, dynamic>? buttonData;
        if (_lastButtonPressed != null) {
          try {
            buttonData = _lastButtonPressed!.toMap();
          } catch (e) {
            debugPrint('Error serializing button data: $e');
            buttonData = null;
          }
        }
        
        _monitoringController.add({
          'isMonitoring': isMonitoring,
          'activeMeetIds': activeMeetIds.toList(),
          'timestamp': DateTime.now().toIso8601String(),
          'buttonPressed': buttonData,
          'buttonPressTime': _lastButtonPressTime?.toIso8601String(),
          'recentMeet': recentMeetData,
        });
      } catch (e) {
        debugPrint('Error updating monitoring status: $e');
        // Try to send a minimal update to avoid UI errors
        _monitoringController.add({
          'isMonitoring': _activeMeetIds.isNotEmpty,
          'activeMeetIds': _activeMeetIds.toList(),
          'timestamp': DateTime.now().toIso8601String(),
        });
      }
    }
  }

  /// Clean up resources
  void dispose() {
    _statusUpdateTimer?.cancel();
    _monitoringController.close();
    _activeMeetIds.clear();
    _activeMeets.clear(); // Clear active meets map
    _isInitialized = false;
    debugPrint('GlobalSafeWalkMonitor: Disposed');
  }
    /// Simulate a button press for testing the UI feedback
  /// This will also store a test alert in the database
  Future<void> simulatePanicButtonPress(String meetId) async {
    if (!_activeMeetIds.contains(meetId) && _activeMeetIds.isNotEmpty) {
      // Use the first active meet if the specified one isn't found
      meetId = _activeMeetIds.first;
    }
    
    if (_activeMeetIds.isEmpty) {
      debugPrint('GlobalSafeWalkMonitor: No active meets to simulate button press');
      return;
    }
    
    // Create a test button
    final testButton = SafeButton(
      id: 'test-button',
      name: 'Test Panic Button',
      type: 'test',
      action: 'test_panic',
      isActive: true
    );
    
    // Simulate the panic trigger - this will also save test alert data to Firestore
    await handlePanicTrigger(testButton, meetId);
    debugPrint('GlobalSafeWalkMonitor: Simulated panic button press for meet $meetId');
    debugPrint('GlobalSafeWalkMonitor: A test alert was saved to the Firestore "alerts" collection');
  }
  /// Generate test alerts for a meet (for demonstration purposes)
  Future<void> generateTestAlerts(String meetId, int count) async {
    if (!_activeMeetIds.contains(meetId) && _activeMeetIds.isNotEmpty) {
      // Use the first active meet if the specified one isn't found
      meetId = _activeMeetIds.first;
    }
    
    if (_activeMeetIds.isEmpty) {
      debugPrint('GlobalSafeWalkMonitor: No active meets to generate test alerts');
      return;
    }

    debugPrint('GlobalSafeWalkMonitor: Generating $count test alerts for meet $meetId');
    
    final testButtons = [
      SafeButton(id: 'test-button-1', name: 'SOS Button', type: 'emergency', action: 'test_panic', isActive: true),
      SafeButton(id: 'test-button-2', name: 'Volume Down Button', type: 'hardware', action: 'test_panic', isActive: true),
      SafeButton(id: 'test-button-3', name: 'Hidden Panic Button', type: 'software', action: 'test_panic', isActive: true),
    ];
    
    try {
      for (int i = 0; i < count; i++) {
        final buttonIndex = i % testButtons.length;
        await handlePanicTrigger(testButtons[buttonIndex], meetId);
        
        // Simulate some time passed between alerts
        await Future.delayed(const Duration(milliseconds: 300));
      }
      
      debugPrint('GlobalSafeWalkMonitor: Successfully generated $count test alerts');
    } catch (e) {
      debugPrint('GlobalSafeWalkMonitor: Error generating test alerts: $e');
    }
  }
  /// Sync active meets with those in GlobalSafeWalkService
  Future<void> syncWithGlobalService() async {
    // This method creates a connection between GlobalSafeWalkService and this monitor
    final service = GlobalSafeWalkService();
    final serviceMeets = service.activeMeetIds;
    
    // Add any active meets from the service
    if (serviceMeets.isNotEmpty) {
      _activeMeetIds.addAll(serviceMeets);
      
      // Fetch actual meet data for any new meet IDs
      for (final meetId in serviceMeets) {
        if (!_activeMeets.containsKey(meetId)) {
          try {
            final doc = await FirebaseFirestore.instance
                .collection('meets')
                .doc(meetId)
                .get();
                
            if (doc.exists) {
              final meet = Meet.fromFirestore(doc);
              _activeMeets[meetId] = meet;
              debugPrint('GlobalSafeWalkMonitor: Fetched meet data for $meetId');
            }
          } catch (e) {
            debugPrint('GlobalSafeWalkMonitor: Failed to fetch meet data for $meetId: $e');
          }
        }
      }
      
      debugPrint('GlobalSafeWalkMonitor: Synced with GlobalSafeWalkService, active meets: ${serviceMeets.length}');
      
      // Update status after syncing
      _updateMonitoringStatus();
    }
  }
  /// Get recent alerts for a meet
  Future<List<Map<String, dynamic>>> getRecentAlertsForMeet(String meetId) async {
    try {
      final alerts = await AlertService().getAlertsForMeet(meetId);
      return alerts.map((alert) {
        return {
          'id': alert.id,
          'timestamp': alert.timestamp.toIso8601String(),
          'buttonName': alert.buttonName,
          'buttonType': alert.buttonType,
          'resolved': alert.resolved,
        };
      }).toList();
    } catch (e) {
      debugPrint('GlobalSafeWalkMonitor: Error getting alerts for meet $meetId: $e');
      return [];
    }
  }
}
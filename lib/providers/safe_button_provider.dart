import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';  // Added for AppLifecycleState
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';
import 'package:uuid/uuid.dart';

import '../models/safe_button.dart';

class SafeButtonProvider with ChangeNotifier, WidgetsBindingObserver {
  final List<SafeButton> _safeButtons = [];
  bool _isListening = false;
  bool _isRecordingButton = false;
  String? _recordingName;
  String? _lastButtonPressed;
  SafeButton? _lastDetectedButton;
  Timer? _recordingTimer;
  final int _recordingTimeout = 10; // 10 seconds to detect a button press
  int _remainingTime = 10;
  final _uuid = const Uuid();

  // Method channel for native button detection
  static const platform = MethodChannel('com.echoless.the_meet_app/volume_buttons');
    // Getters
  List<SafeButton> get safeButtons => List.unmodifiable(_safeButtons);
  bool get isListening => _isListening;
  bool get isRecordingButton => _isRecordingButton;
  String? get lastButtonPressed => _lastButtonPressed;
  SafeButton? get lastDetectedButton => _lastDetectedButton;
  int get remainingTime => _remainingTime;
  int get recordingTimeout => _recordingTimeout;
  String? get recordingName => _recordingName;  // Constructor
  SafeButtonProvider() {
    _loadButtons();
    _setupButtonListener();
    WidgetsBinding.instance.addObserver(this);  // Observe app lifecycle
      // Request required permissions for the foreground service
    Future.microtask(() async {
      await requestNotificationPermissions();
      await requestForegroundLocationPermissions(); // Add foreground location permission request for Android 12+
    });
    
    // Ensure service state is synchronized at startup with retries
    Future.microtask(() async {
      // Initial delay to let framework settle
      await Future.delayed(const Duration(milliseconds: 500));
      
      // Try multiple times to ensure service sync
      bool success = false;
      for (int i = 0; i < 3 && !success; i++) {
        try {
          debugPrint('🔍 Initial service state check attempt ${i+1}/3');
          await ensureBackgroundServiceState();
          success = true;
        } catch (e) {
          debugPrint('⚠️ Service state check failed: $e');
          await Future.delayed(const Duration(seconds: 1));
        }
      }
      
      // Start periodic checks to ensure service stays connected
      startPeriodicServiceChecks();
    });
  }// Setup the platform channel listener
  void _setupButtonListener() {
    debugPrint('🎯 SafeButtonProvider: Setting up button listener...');
    debugPrint('   Channel: ${platform.name}');
    
    platform.setMethodCallHandler((call) async {
      debugPrint('📱 Received platform method call: ${call.method}');
      
      if (call.method == 'buttonPressed') {
        final String action = call.arguments['action'];
        final String type = call.arguments['type'] ?? 'volume';
        
        debugPrint('� BUTTON DETECTION: Button press received via method channel!');
        debugPrint('   - Action: $action');
        debugPrint('   - Type: $type');
        debugPrint('   - Source: ${call.arguments['source'] ?? 'unknown'}');
        debugPrint('   - Provider state: isListening=$_isListening, isRecording=$_isRecordingButton');
        
        _onButtonEvent(action, type);
        return true;
      } else if (call.method == 'serviceStateChanged') {
        final bool isActive = call.arguments['isActive'] ?? false;
        debugPrint('📱 Service state changed notification: active=$isActive');
        
        if (_isListening != isActive) {
          debugPrint('📱 Updating provider state to match service: $_isListening → $isActive');
          _isListening = isActive;
          notifyListeners();
        }
        
        return true;
      }
      
      debugPrint('⚠️ Unhandled method call: ${call.method}');
      return null;
    });
    
    debugPrint('✅ Button listener setup complete');
  }

  // Load saved buttons from SharedPreferences
  Future<void> _loadButtons() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final buttonsJson = prefs.getStringList('safe_buttons') ?? [];
      
      if (buttonsJson.isNotEmpty) {
        _safeButtons.clear();
        _safeButtons.addAll(
          buttonsJson.map((json) => SafeButton.fromMap(jsonDecode(json))).toList()
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading safe buttons: $e');
    }
  }
  
  // Save buttons to SharedPreferences
  Future<void> _saveButtons() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final buttonsJson = _safeButtons
          .map((button) => jsonEncode(button.toMap()))
          .toList();
      
      await prefs.setStringList('safe_buttons', buttonsJson);
    } catch (e) {
      debugPrint('Error saving safe buttons: $e');
    }
  }
  /// Start recording a new button
  Future<void> startRecording(String name) async {
    if (_isRecordingButton) return;
    
    try {
      _recordingName = name;
      _isRecordingButton = true;
      await startListening();  // Start listening for button presses
      _startRecordingTimer();
      notifyListeners();
      debugPrint('SafeButtonProvider: Started recording for button "$name"');
    } catch (e) {
      debugPrint('Error starting button recording: $e');
      cancelRecording();
    }
  }
  /// Cancel the current recording
  Future<void> cancelRecording() async {
    if (!_isRecordingButton) return;
    _recordingName = null;
    _isRecordingButton = false;
    _recordingTimer?.cancel();
    await stopListening();  // Stop listening for button presses
    notifyListeners();
    debugPrint('SafeButtonProvider: Recording cancelled');
  }
  void _startRecordingTimer() {
    _remainingTime = _recordingTimeout;
    _recordingTimer?.cancel();
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _remainingTime--;
      if (_remainingTime <= 0) {
        timer.cancel();
        cancelRecording();  // This is now async but we can't await in a Timer callback
      }
      notifyListeners();
    });
    debugPrint('SafeButtonProvider: Started recording timer ($_recordingTimeout seconds)');
  }  void _onButtonEvent(String action, String type) {
    debugPrint('🚨 CRITICAL - SafeButtonProvider: Received button event!');
    debugPrint('🚨 CRITICAL - Action: $action');
    debugPrint('🚨 CRITICAL - Type: $type');
    debugPrint('🚨 CRITICAL - isRecording: $_isRecordingButton');
    debugPrint('🚨 CRITICAL - isListening: $_isListening');
    debugPrint('🚨 CRITICAL - recordingName: $_recordingName');
    
    _lastButtonPressed = action;
    
    // Force recording to complete even if _isRecordingButton is somehow not set
    if (_recordingName != null) {
      debugPrint('🚨 CRITICAL - Button recording in progress - completing with button: $action');
      _forceCompleteButtonRecording(action, type);
    } else if (_isListening) {
      debugPrint('🚨 CRITICAL - Handling button press for active monitoring...');
      _handleButtonPress(action, type);
    } else {
      debugPrint('🚨 CRITICAL - Button event ignored - not recording or listening');
    }  }

  void _handleButtonPress(String action, String type) {
    try {
      final matchingButton = _safeButtons.firstWhere(
        (button) => button.action == action && button.type == type,
      );

      _lastDetectedButton = matchingButton.triggered();
      notifyListeners();
    } catch (e) {
      debugPrint('No matching button found for action: $action');
    }
  }

  /// Delete a button by ID
  void deleteButton(String id) {
    _safeButtons.removeWhere((button) => button.id == id);
    _saveButtons();
    notifyListeners();
  }
  
  /// Start listening for button presses with background support
  Future<void> startListening() async {
    if (_isListening) {
      debugPrint('SafeButtonProvider: Already listening for buttons');
      return;
    }
    
    try {
      debugPrint('🎯 SafeButtonProvider: Starting button detection with background support...');
      
      // First ensure we have the necessary permissions
      await requestNotificationPermissions();
      await requestForegroundLocationPermissions();
      
      _isListening = true;  // Set this first so we don't miss any events
      notifyListeners();
      
      // Try up to 3 times if needed (for robustness when initializing)
      int attempts = 0;
      bool success = false;
      Exception? lastError;
      
      while (!success && attempts < 3) {
        try {
          attempts++;
          debugPrint('🎯 Attempt $attempts to start button detection service...');
          final result = await platform.invokeMethod('startListening');
          debugPrint('🎯 Button detection started successfully: $result');
          success = true;
        } catch (e) {
          lastError = e as Exception;
          debugPrint('⚠️ Attempt $attempts failed: $e');
          await Future.delayed(const Duration(milliseconds: 500));
        }
      }
      
      if (!success) {
        throw lastError ?? Exception('Failed to start button detection after multiple attempts');
      }
      
      // Ensure the app will receive future method calls from the background service
      _setupButtonListener();
      
      _lastButtonPressed = null;
      notifyListeners();
      
      // Verify service is actually running after a short delay
      Future.delayed(const Duration(seconds: 1), () async {
        final isRunning = await isBackgroundServiceRunning();
        if (!isRunning && _isListening) {
          debugPrint('⚠️ Service not running after successful start call. State inconsistent!');
        }
      });
    } catch (e) {
      debugPrint('❌ Error starting button detection: $e');
      _isListening = false;  // Reset on error
      notifyListeners();
      rethrow;  // Propagate error to handle it in startRecording
    }
  }
  /// Stop listening for button presses
  Future<void> stopListening() async {
    if (!_isListening) {
      debugPrint('SafeButtonProvider: Not listening, nothing to stop');
      return;
    }
    
    try {
      debugPrint('SafeButtonProvider: Stopping button detection...');
      int attempts = 0;
      bool success = false;
      
      while (!success && attempts < 2) {
        try {
          attempts++;
          await platform.invokeMethod('stopListening');
          success = true;
          debugPrint('✅ Successfully stopped button detection service');
        } catch (e) {
          debugPrint('⚠️ Attempt $attempts to stop listening failed: $e');
          await Future.delayed(const Duration(milliseconds: 300));
        }
      }
      
      // Update state even if service call failed - we consider it stopped
      _isListening = false;
      notifyListeners();
      
      // Verify service actually stopped
      Future.delayed(const Duration(milliseconds: 500), () async {
        final isRunning = await isBackgroundServiceRunning();
        if (isRunning) {
          debugPrint('⚠️ Service still running after stop call! Will re-attempt...');
          try {
            await platform.invokeMethod('stopListening'); // One more attempt
          } catch (e) {
            debugPrint('❌ Final attempt to stop service failed: $e');
          }
        }
      });
    } catch (e) {
      debugPrint('❌ Error stopping button detection: $e');
      // Still update our state to consider it stopped
      _isListening = false;
      notifyListeners();
    }
  }
  
  /// Check if service is running in background
  Future<bool> isBackgroundServiceRunning() async {
    try {
      final result = await platform.invokeMethod<bool>('isServiceRunning') ?? false;
      debugPrint('🔍 Background service status: $result');
      return result;
    } catch (e) {
      debugPrint('❌ Error checking background service status: $e');
      return false;
    }
  }

  /// Add a button directly (for debugging purposes)
  Future<void> addButtonDirectly(SafeButton button) async {
    try {
      debugPrint('🔧 DEBUG: Adding button directly: ${button.name} (${button.action})');
      
      // Stop any ongoing recording
      if (_isRecordingButton) {
        _recordingName = null;
        _isRecordingButton = false;
        _recordingTimer?.cancel();
      }
      
      // Stop listening
      if (_isListening) {
        await stopListening();
      }
      
      // Add the button
      _safeButtons.add(button);
      await _saveButtons();
      
      notifyListeners();
      debugPrint('✅ DEBUG: Button added successfully');
    } catch (e) {
      debugPrint('❌ DEBUG: Failed to add button directly: $e');
      rethrow;
    }
  }

  /// Force completion of button recording, regardless of current state
  void _forceCompleteButtonRecording(String action, String type) {
    debugPrint('🚨 FORCING button recording completion!');
    debugPrint('🚨 Action: $action, Type: $type');
    
    if (_recordingName == null) {
      debugPrint('⚠️ No recording name set, cannot complete recording');
      return;
    }

    try {
      // Create the button regardless of current state
      final newButton = SafeButton(
        id: _uuid.v4(),
        name: _recordingName!,
        type: type,
        action: action,
      );

      // Add to collection and save
      _safeButtons.add(newButton);
      _saveButtons(); // Don't await since we're in a synchronous method
      
      // Reset recording state
      _recordingName = null;
      _isRecordingButton = false;
      _recordingTimer?.cancel();
      
      // Stop listening in the background
      Future.microtask(() => stopListening());
      
      notifyListeners();
      debugPrint('✅ FORCED button recording completed successfully: ${newButton.name}');
    } catch (e) {
      debugPrint('❌ ERROR forcing button completion: $e');
    }
  }

  /// Simulate a button press for debugging
  void simulateButtonPress(String action, String type) {
    debugPrint('🔧 DEBUG: Simulating button press');
    debugPrint('   - Action: $action');
    debugPrint('   - Type: $type');
    
    _onButtonEvent(action, type);
  }  /// Resume listening if it was active before
  Future<void> resumeListeningIfNeeded() async {
    try {
      debugPrint('🔄 SafeButtonProvider: Checking if service was active before...');
      final isServiceActive = await isBackgroundServiceRunning();
      
      debugPrint('🔄 Service status: active=$isServiceActive, provider listening=$_isListening');
      
      if (isServiceActive && !_isListening) {
        debugPrint('🔄 Background service is active but provider state is not listening. Syncing state...');
        _isListening = true;
        notifyListeners();
        debugPrint('✅ Provider state updated to match active service');
      } else if (!isServiceActive && _isListening) {
        debugPrint('⚠️ Provider thinks we\'re listening but service is not active. Resetting state...');
        _isListening = false;
        notifyListeners();
        debugPrint('✅ Provider state updated to match inactive service');
      }
    } catch (e) {
      debugPrint('❌ Error checking/resuming button detection: $e');
    }
  }
    /// Request notification permissions for Android 13+
  Future<void> requestNotificationPermissions() async {
    try {
      await platform.invokeMethod('requestNotificationPermissions');
      debugPrint('✅ Notification permissions requested');
    } catch (e) {
      debugPrint('❌ Error requesting notification permissions: $e');
    }
  }
  
  /// Request foreground location permissions for Android 12+
  Future<void> requestForegroundLocationPermissions() async {
    try {
      await platform.invokeMethod('requestForegroundLocationPermissions');
      debugPrint('✅ Foreground location permissions requested');
    } catch (e) {
      debugPrint('❌ Error requesting foreground location permissions: $e');
    }
  }

  /// Ensure the background service is running correctly
  Future<void> ensureBackgroundServiceState() async {
    try {
      debugPrint('🔄 SafeButtonProvider: Ensuring correct background service state...');
      
      // Get the current service status from the native side
      final isServiceRunning = await isBackgroundServiceRunning();
      
      // If we think we're listening but service isn't running
      if (_isListening && !isServiceRunning) {
        debugPrint('⚠️ Inconsistent state: Provider thinks listening is active but service is not running');
        debugPrint('   Restarting listening...');
        
        // Reset state and restart listening
        _isListening = false;
        await startListening();
        
      } 
      // If service is running but we don't think we're listening
      else if (!_isListening && isServiceRunning) {
        debugPrint('⚠️ Inconsistent state: Service is running but provider doesn\'t think so');
        debugPrint('   Updating provider state to match service...');
        
        // Update our state to match
        _isListening = true;
        notifyListeners();
      }
      
      debugPrint('✅ Background service state synchronized');
    } catch (e) {
      debugPrint('❌ Error ensuring background service state: $e');
    }
  }

  /// Start periodic background service status checks
  void startPeriodicServiceChecks() {
    // Check service status every 30 seconds when listening is active
    Future.delayed(const Duration(seconds: 30), () async {
      if (_isListening) {
        debugPrint('🔄 Periodic service check: verifying background service status...');
        await ensureBackgroundServiceState();
      }
      
      // Schedule next check if provider is still active
      if (!_disposed) {
        startPeriodicServiceChecks();
      }
    });
  }
  
  bool _disposed = false;

  /// Handle app lifecycle transitions smoothly
  void handleAppLifecycleTransition(AppLifecycleState state) {
    debugPrint('🔄 SafeButtonProvider: Handling lifecycle transition to $state');
    
    // When app comes to foreground, check and sync state
    if (state == AppLifecycleState.resumed) {
      Future.microtask(() async {
        await resumeListeningIfNeeded();
        await ensureBackgroundServiceState();
      });
    }
  }
    @override
  void dispose() {
    _recordingTimer?.cancel();
    stopListening();
    WidgetsBinding.instance.removeObserver(this);  // Remove observer on dispose
    _disposed = true;  // Mark as disposed to stop periodic checks
    super.dispose();
  }@override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('💡 SafeButtonProvider: App lifecycle state changed to: $state');
    
    if (state == AppLifecycleState.paused) {
      logBackgrounding('lifecycle_observer');
    }
    
    // Let our helper method handle the lifecycle transition
    handleAppLifecycleTransition(state);
  }

  /// Log app backgrounding event
  void logBackgrounding(String source) {
    debugPrint('📱 App backgrounding detected from $source');
    debugPrint('   - isListening: $_isListening');
    debugPrint('   - isRecording: $_isRecordingButton');
    
    // Check background service on next tick
    Future.microtask(() async {
      final isServiceRunning = await isBackgroundServiceRunning();
      debugPrint('   - Background service running: $isServiceRunning');
    });
  }

  /// Test background button detection (for debugging)
  Future<void> testBackgroundDetection() async {
    try {
      debugPrint('🧪 Testing background button detection...');
      
      // First, ensure service is actually running
      await ensureBackgroundServiceState();
      
      // Simulate button press with a delay (to check while app is backgrounded)
      Timer(const Duration(seconds: 5), () {
        platform.invokeMethod('simulateButtonPress', {
          'action': 'volume_up',
          'type': 'volume',
          'source': 'background_test',
        });
        debugPrint('🧪 Simulated background button press');
      });
      
      // Return early since the actual test happens after delay
      debugPrint('🧪 Test scheduled - button press will simulate in 5 seconds');
      debugPrint('🧪 Background and turn off screen to test detection');
      return;
    } catch (e) {
      debugPrint('❌ Test background detection failed: $e');
    }
  }
}
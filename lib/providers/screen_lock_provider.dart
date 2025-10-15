import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'dart:async';

class ScreenLockProvider with ChangeNotifier, WidgetsBindingObserver {
  bool _isLocked = false;
  bool _isInitialized = false;
  bool _autoLockWhenBackgrounded =
      false; // Disabled by default to prevent unwanted lock screens

  // Getters
  bool get isLocked => _isLocked;
  bool get isInitialized => _isInitialized;
  bool get autoLockWhenBackgrounded => _autoLockWhenBackgrounded;

  // Setters
  set autoLockWhenBackgrounded(bool value) {
    // Note: Auto-lock is disabled by design - only manual lock/unlock is allowed
    // This setter is kept for compatibility but auto-lock will remain disabled
    _autoLockWhenBackgrounded = false; // Force to false regardless of input
    notifyListeners();
  }

  // Constructor
  ScreenLockProvider() {
    _initialize();
    // Register for lifecycle events
    WidgetsBinding.instance.addObserver(this);

    // Only manual lock/unlock is allowed - no automatic locking
  }

  Future<void> _initialize() async {
    try {
      // Make sure wakelock is disabled initially
      await WakelockPlus.disable();
      _isInitialized = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to initialize ScreenLockProvider: $e');
    }
  } // Lock screen - enable wakelock to keep screen on when locked

  Future<void> lockScreen() async {
    print('🔒 lockScreen() called. Current state: $_isLocked');
    if (_isLocked) {
      print('🔒 Already locked, returning');
      return;
    }

    try {
      print('🔒 Setting locked state to true and notifying listeners...');
      // First, set the locked state to ensure the UI updates immediately
      _isLocked = true;
      notifyListeners();
      print('🔒 Listeners notified. Lock state: $_isLocked');

      // Use system UI overlay style to force black background
      SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
        statusBarColor: Colors.black,
        systemNavigationBarColor: Colors.black,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarIconBrightness: Brightness.light,
      ));
      // Keep screen on with wakelock (don't await to prevent blocking if it fails)
      WakelockPlus.enable().catchError((e) {
        debugPrint('Wakelock enable error (non-fatal): $e');
      });

      // Start a periodic ping to keep the device awake
      _startKeepAwakeTimer();

      // Force screen brightness up to ensure visibility - do this last and don't block on failure
      // Only try this if the app has been running for a bit (platform channels might not be ready immediately)
      if (_isInitialized) {
        Future.delayed(const Duration(milliseconds: 300), () {
          try {
            const platform =
                MethodChannel('com.echoless.the_meet_app/screen_brightness');
            platform.invokeMethod(
                'setBrightness', {'brightness': 1.0}).catchError((e) {
              debugPrint('Could not adjust brightness (non-fatal): $e');
            });
          } catch (e) {
            // If platform-specific brightness control fails, that's ok
            debugPrint('Error setting up brightness channel (non-fatal): $e');
          }
        });
      }

      print('✅ Screen locked successfully');
    } catch (e) {
      // If there was an error, make sure we still lock the screen
      _isLocked = true;
      notifyListeners();
      print('⚠️ Error during screen lock (continuing anyway): $e');
    }
  }

  // Timer to periodically keep the device awake
  Timer? _keepAwakeTimer;

  void _startKeepAwakeTimer() {
    _keepAwakeTimer?.cancel();
    _keepAwakeTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
      try {
        // Ping the wakelock to ensure it stays active
        if (_isLocked) {
          final isEnabled = await WakelockPlus.enabled;
          if (!isEnabled) {
            debugPrint('⚠️ Wakelock disabled unexpectedly! Re-enabling...');
            await WakelockPlus.enable();
          }
        }
      } catch (e) {
        debugPrint('Error in keep-awake timer: $e');
      }
    });
  } // Unlock screen - disable wakelock

  Future<void> unlockScreen() async {
    if (!_isLocked) return;

    // First update the state immediately to ensure UI responds quickly
    _isLocked = false;
    notifyListeners();

    try {
      // Stop the keep-awake timer
      _keepAwakeTimer?.cancel();
      _keepAwakeTimer = null;
      // Allow screen to turn off - don't block even if this fails
      WakelockPlus.disable().catchError((e) {
        debugPrint('Error disabling wakelock (non-fatal): $e');
      });

      // Reset system UI overlay style
      SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ));

      // Reset brightness if needed - do this in the background
      Future.microtask(() {
        try {
          const platform =
              MethodChannel('com.echoless.the_meet_app/screen_brightness');
          platform.invokeMethod('resetBrightness').catchError((e) {
            debugPrint('Could not reset brightness (non-fatal): $e');
          });
        } catch (e) {
          debugPrint('Error accessing brightness channel (non-fatal): $e');
        }
      });

      debugPrint('✅ Screen unlocked successfully');
    } catch (e) {
      // Error happened but we still want screen to be unlocked
      debugPrint('⚠️ Error during unlock process (continuing anyway): $e');
    }
  }

  // Toggle lock state
  Future<void> toggleLock() async {
    print(
        '🔒 ScreenLockProvider.toggleLock() called. Current state: $_isLocked');

    if (_isLocked) {
      print('🔒 Unlocking screen...');
      await unlockScreen();
    } else {
      print('🔒 Locking screen...');
      await lockScreen();
    }

    print('🔒 ToggleLock completed. New state: $_isLocked');
  }

  // App lifecycle event  @override
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('App lifecycle state changed: $state');

    // Auto-lock is disabled - only manual lock/unlock is allowed
    // No automatic locking based on app lifecycle or device state
  }

  @override
  void dispose() {
    // Stop timer if running
    _keepAwakeTimer?.cancel();
    // Ensure wakelock is disabled when provider is disposed
    try {
      WakelockPlus.disable();
    } catch (e) {
      debugPrint('Error disabling wakelock during dispose: $e');
    }

    // Unregister from lifecycle events
    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }
}

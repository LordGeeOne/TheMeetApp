import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';
import 'package:uuid/uuid.dart';

import '../models/safe_button.dart';

class SafeButtonProvider with ChangeNotifier {
  final List<SafeButton> _safeButtons = [];
  bool _isListening = false;
  bool _isRecordingButton = false;
  String? _recordingName;
  String? _lastButtonPressed;
  SafeButton? _lastDetectedButton;
  Timer? _recordingTimer;
  final int _recordingTimeout = 10;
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
  }// Setup the platform channel listener
  void _setupButtonListener() {
    platform.setMethodCallHandler((call) async {
      if (call.method == 'buttonPressed') {
        final String action = call.arguments['action'];
        final String type = call.arguments['type'] ?? 'volume';
        
        _onButtonEvent(action, type);
        return true;
      }
      
      return null;
    });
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
      // Handle error silently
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
      // Handle error silently
    }
  }
  /// Start recording a new button
  Future<void> startRecording(String name) async {
    if (_isRecordingButton) return;
    
    _recordingName = name;
    _isRecordingButton = true;
    _isListening = true;
    _startRecordingTimer();
    notifyListeners();
  }
  /// Cancel the current recording
  Future<void> cancelRecording() async {
    if (!_isRecordingButton) return;
    _recordingName = null;
    _isRecordingButton = false;
    _isListening = false;
    _recordingTimer?.cancel();
    notifyListeners();
  }
  void _startRecordingTimer() {
    _remainingTime = _recordingTimeout;
    _recordingTimer?.cancel();
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _remainingTime--;
      if (_remainingTime <= 0) {
        timer.cancel();
        cancelRecording();
      }
      notifyListeners();
    });
  }  void _onButtonEvent(String action, String type) {
    _lastButtonPressed = action;
    
    // Force recording to complete even if _isRecordingButton is somehow not set
    if (_recordingName != null) {
      _forceCompleteButtonRecording(action, type);
    } else if (_isListening) {
      _handleButtonPress(action, type);
    }
  }

  void _handleButtonPress(String action, String type) {
    try {
      final matchingButton = _safeButtons.firstWhere(
        (button) => button.action == action && button.type == type,
      );

      _lastDetectedButton = matchingButton.triggered();
      notifyListeners();
    } catch (e) {
      // No matching button found
    }
  }

  /// Delete a button by ID
  void deleteButton(String id) {
    _safeButtons.removeWhere((button) => button.id == id);
    _saveButtons();
    notifyListeners();
  }
  
  /// Force completion of button recording, regardless of current state
  void _forceCompleteButtonRecording(String action, String type) {
    if (_recordingName == null) return;

    final newButton = SafeButton(
      id: _uuid.v4(),
      name: _recordingName!,
      type: type,
      action: action,
    );

    _safeButtons.add(newButton);
    _saveButtons();
    
    _recordingName = null;
    _isRecordingButton = false;
    _isListening = false;
    _recordingTimer?.cancel();
    
    notifyListeners();
  }

  /// Add a button directly (for debugging purposes)
  Future<void> addButtonDirectly(SafeButton button) async {
    try {
      // Stop any ongoing recording
      if (_isRecordingButton) {
        _recordingName = null;
        _isRecordingButton = false;
        _recordingTimer?.cancel();
      }
      
      // Add the button
      _safeButtons.add(button);
      await _saveButtons();
      
      notifyListeners();
    } catch (e) {
      // Handle error silently
    }
  }



  // Method to rename a button
  void renameButton(String buttonId, String newName) {
    final index = _safeButtons.indexWhere((button) => button.id == buttonId);
    if (index != -1) {
      _safeButtons[index] = _safeButtons[index].copyWith(name: newName);
      notifyListeners();
      _saveButtons();
    }
  }

  // Update the simulateButtonPress method to set automatic names
  void simulateButtonPress(String action, String type) {
    if (!_isRecordingButton || _recordingName == null) return;

    // Set automatic name based on button type
    String autoName;
    switch (action) {
      case 'volume_up':
        autoName = 'Volume Up';
        break;
      case 'volume_down':
        autoName = 'Volume Down';
        break;
      case 'power':
        autoName = 'Power Button';
        break;
      default:
        autoName = 'Custom Button';
    }

    final button = SafeButton(
      id: _uuid.v4(),
      name: autoName,  // Use automatic name instead of recording name
      action: action,
      type: type,
    );
    
    _safeButtons.add(button);
    _recordingName = null;
    _isRecordingButton = false;
    _isListening = false;
    _recordingTimer?.cancel();
    notifyListeners();
    _saveButtons();
  }

  void stopRecording() {
    if (!_isRecordingButton) return;
    
    _isRecordingButton = false;
    _isListening = false;
    _recordingName = null;
    _recordingTimer?.cancel();
    notifyListeners();
  }
}
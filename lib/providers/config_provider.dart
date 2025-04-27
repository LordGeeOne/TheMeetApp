import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppMode {
  demo,
  production
}

class ConfigProvider with ChangeNotifier {
  AppMode _currentMode = AppMode.demo;
  bool _isLoading = false;
  late SharedPreferences _prefs;
  
  AppMode get currentMode => _currentMode;
  bool get isLoading => _isLoading;
  bool get isDemo => _currentMode == AppMode.demo;
  
  ConfigProvider() {
    _loadSettings();
  }
  
  Future<void> _loadSettings() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      _prefs = await SharedPreferences.getInstance();
      final savedMode = _prefs.getString('app_mode');
      
      if (savedMode != null) {
        _currentMode = savedMode == 'production' ? AppMode.production : AppMode.demo;
      } else {
        // Default to demo mode if not set
        _currentMode = AppMode.demo;
      }
    } catch (e) {
      print('Error loading settings: $e');
      // Default to demo mode on error
      _currentMode = AppMode.demo;
    }
    
    _isLoading = false;
    notifyListeners();
  }
  
  Future<void> setAppMode(AppMode mode) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      _currentMode = mode;
      await _prefs.setString('app_mode', mode == AppMode.production ? 'production' : 'demo');
    } catch (e) {
      print('Error saving app mode: $e');
    }
    
    _isLoading = false;
    notifyListeners();
  }
  
  // Toggle between demo and production modes
  Future<void> toggleAppMode() async {
    await setAppMode(_currentMode == AppMode.demo ? AppMode.production : AppMode.demo);
  }
}
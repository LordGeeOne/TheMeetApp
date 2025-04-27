import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ConfigProvider with ChangeNotifier {
  bool _isLoading = false;
  late SharedPreferences _prefs;
  
  bool get isLoading => _isLoading;
  bool get isDemo => false; // Always return false to keep app in production mode
  
  ConfigProvider() {
    _initSettings();
  }
  
  Future<void> _initSettings() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      _prefs = await SharedPreferences.getInstance();
      // Always set to production mode
      await _prefs.setString('app_mode', 'production');
    } catch (e) {
      print('Error initializing settings: $e');
    }
    
    _isLoading = false;
    notifyListeners();
  }
}
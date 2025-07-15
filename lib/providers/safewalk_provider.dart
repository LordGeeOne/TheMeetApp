import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SafewalkProvider with ChangeNotifier {
  bool _isActive = false;
  bool _hasShownInfoCard = false;

  bool get isActive => _isActive;
  bool get hasShownInfoCard => _hasShownInfoCard;

  SafewalkProvider() {
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _hasShownInfoCard = prefs.getBool('hasShownLockInfoCard') ?? false;
    } catch (e) {
      debugPrint('Error loading safewalk preferences: $e');
    }
  }

  Future<void> setHasShownInfoCard(bool value) async {
    _hasShownInfoCard = value;
    notifyListeners();
    
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('hasShownLockInfoCard', value);
    } catch (e) {
      debugPrint('Error saving safewalk preferences: $e');
    }
  }

  void setActive(bool value) {
    if (_isActive != value) {
      _isActive = value;
      notifyListeners();
    }
  }
}

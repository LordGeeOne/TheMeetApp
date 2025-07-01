import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_meet_app/models/user_model.dart';

class UserCacheService {
  static const String _userCacheKey = 'cached_user_data';
  final SharedPreferences _prefs;

  UserCacheService(this._prefs);

  Future<void> cacheUserData(UserModel userData) async {
    await _prefs.setString(_userCacheKey, jsonEncode(userData.toJson()));
  }

  UserModel? getCachedUserData() {
    final cachedJson = _prefs.getString(_userCacheKey);
    if (cachedJson == null) return null;

    try {
      return UserModel.fromJson(jsonDecode(cachedJson));
    } catch (e) {
      clearCache();
      return null;
    }
  }

  Future<void> clearCache() async {
    await _prefs.remove(_userCacheKey);
  }

  bool hasCache() {
    return _prefs.containsKey(_userCacheKey);
  }
}

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:the_meet_app/models/user_model.dart';
import 'package:the_meet_app/services/auth_service.dart';
import 'package:the_meet_app/providers/config_provider.dart';

class AuthProvider with ChangeNotifier {
  final ConfigProvider _configProvider;
  final AuthService _authService;
  UserModel? _user;
  bool _isLoading = false;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;

  AuthProvider(this._configProvider) : 
    _authService = AuthService(_configProvider) {
    // Initialize by checking if user is already signed in
    _initializeUser();
  }

  void _initializeUser() {
    final currentUser = _authService.currentUser;
    if (currentUser != null) {
      _user = UserModel(
        uid: currentUser.uid,
        email: currentUser.email ?? '',
        displayName: currentUser.displayName ?? '',
        photoURL: currentUser.photoURL ?? '',
      );
    }
    
    // Listen for auth state changes
    _authService.userStream.listen((User? firebaseUser) {
      if (firebaseUser == null) {
        _user = null;
      } else {
        _user = UserModel(
          uid: firebaseUser.uid,
          email: firebaseUser.email ?? '',
          displayName: firebaseUser.displayName ?? '',
          photoURL: firebaseUser.photoURL ?? '',
        );
      }
      notifyListeners();
    });
  }

  Future<bool> signInWithGoogle() async {
    try {
      _isLoading = true;
      notifyListeners();

      final user = await _authService.signInWithGoogle();
      _isLoading = false;
      notifyListeners();
      
      return user != null;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();
    
    await _authService.signOut();
    
    _isLoading = false;
    notifyListeners();
  }

  // Get the current user with complete profile data
  Future<void> refreshUserData() async {
    if (_user == null) return;
    
    try {
      _isLoading = true;
      notifyListeners();
      
      final updatedUser = await _authService.getCurrentUser();
      if (updatedUser != null) {
        _user = updatedUser;
      }
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      print('Error refreshing user data: $e');
      _isLoading = false;
      notifyListeners();
    }
  }
  
  // Update the user's profile information
  Future<bool> updateProfile({
    String? displayName,
    String? photoURL,
    String? bio,
    List<String>? interests,
    String? school,
    String? major,
    String? graduationYear,
  }) async {
    if (_user == null) return false;
    
    try {
      _isLoading = true;
      notifyListeners();
      
      final updatedUser = _user!.copyWith(
        displayName: displayName,
        photoURL: photoURL,
        bio: bio,
        interests: interests,
        school: school,
        major: major,
        graduationYear: graduationYear,
      );
      
      final result = await _authService.updateUserProfile(updatedUser);
      if (result) {
        _user = updatedUser;
      }
      
      _isLoading = false;
      notifyListeners();
      return result;
    } catch (e) {
      print('Error updating profile: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
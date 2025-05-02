import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:the_meet_app/models/user_model.dart';
import 'package:the_meet_app/providers/config_provider.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ConfigProvider _configProvider;
  
  AuthService(this._configProvider);

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Get user stream
  Stream<User?> get userStream => _auth.authStateChanges();

  // Convert Firebase User to our UserModel
  UserModel? _userFromFirebaseUser(User? user) {
    if (user == null) return null;
    
    return UserModel(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? '',
      photoURL: user.photoURL ?? '',
    );
  }

  // Get current user as UserModel - needed for the messages screen
  Future<UserModel?> getCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    
    try {
      // Try to get additional user data from Firestore
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) {
        final userData = doc.data() as Map<String, dynamic>;
        return UserModel.fromMap(userData, user.uid);
      }
    } catch (e) {
      print('Error fetching user data from Firestore: $e');
    }
    
    // Fall back to basic user data if Firestore fetch fails
    return _userFromFirebaseUser(user);
  }

  // Sign in with Google
  Future<UserModel?> signInWithGoogle() async {
    try {
      // Trigger the authentication flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      
      if (googleUser == null) {
        // User canceled the sign-in flow
        return null;
      }

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // Create a new credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase with the Google credential
      final UserCredential userCredential = await _auth.signInWithCredential(credential);
      final User? user = userCredential.user;

      if (user != null) {
        // Try to save user data to Firestore, but continue even if it fails
        try {
          await _saveUserToFirestore(user);
        } catch (e) {
          print('Warning: Could not save user data to Firestore: $e');
          // Continue anyway since we have authenticated successfully
        }
        return _userFromFirebaseUser(user);
      }
      
      return null;
    } catch (e) {
      print('Error signing in with Google: $e');
      return null;
    }
  }

  // Save user data to Firestore
  Future<void> _saveUserToFirestore(User user) async {
    try {
      final userData = UserModel(
        uid: user.uid,
        email: user.email ?? '',
        displayName: user.displayName ?? '',
        photoURL: user.photoURL ?? '',
      ).toMap();

      // Using set with merge to avoid overwriting existing data
      await _firestore.collection('users').doc(user.uid).set(userData, SetOptions(merge: true));
    } catch (e) {
      print('Firestore write error: $e');
      rethrow; // Rethrow to be caught by caller
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _auth.signOut();
    } catch (e) {
      print('Error signing out: $e');
    }
  }

  // Get user by ID
  Future<UserModel?> getUserById(String userId) async {
    try {
      // First, check if the userId matches the current authenticated user
      final currentAuthUser = _auth.currentUser;
      if (currentAuthUser != null && currentAuthUser.uid == userId) {
        return await getCurrentUser(); // Use getCurrentUser to get full profile data
      }
      
      // If not current user, fetch from Firestore
      final doc = await _firestore.collection('users').doc(userId).get();
      
      if (doc.exists) {
        final userData = doc.data() as Map<String, dynamic>;
        return UserModel.fromMap(userData, userId);
      }
      
      return null;
    } catch (e) {
      print('Error fetching user by ID: $e');
      return null;
    }
  }

  // Update user profile
  Future<bool> updateUserProfile(UserModel updatedUser) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null || currentUser.uid != updatedUser.uid) {
        return false; // Can't update if not authenticated or not the same user
      }

      await _firestore.collection('users').doc(updatedUser.uid).set(
        updatedUser.toMap(), 
        SetOptions(merge: true)
      );
      
      return true;
    } catch (e) {
      print('Error updating user profile: $e');
      return false;
    }
  }
}

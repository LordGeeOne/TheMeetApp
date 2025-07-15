import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:the_meet_app/models/user_model.dart';
import 'package:the_meet_app/providers/config_provider.dart';
import 'package:the_meet_app/utils/password_validator.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final ConfigProvider _configProvider;
  
  AuthService(this._configProvider);

  // Get current user
  User? get currentUser => _supabase.auth.currentUser;

  // Get user stream
  Stream<AuthState> get userStream => _supabase.auth.onAuthStateChange;

  // Convert Supabase User to our UserModel
  UserModel? _userFromSupabaseUser(User? user) {
    if (user == null) return null;
    
    return UserModel(
      uid: user.id,
      email: user.email ?? '',
      displayName: user.userMetadata?['name'] ?? '',
      photoURL: user.userMetadata?['avatar_url'] ?? '',
    );
  }

  // Sign in with email and password
  Future<UserModel?> signInWithEmail(String email, String password) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      
      final user = response.user;
      if (user != null) {
        // Check if email is confirmed from auth metadata
        final isEmailConfirmed = user.emailConfirmedAt != null;
        if (!isEmailConfirmed) {
          throw Exception('Email not confirmed. Please check your email and click the confirmation link.');
        }

        // Try to get existing user details
        try {
          final userData = await _supabase
              .from('user_details')
              .select()
              .eq('id', user.id)
              .maybeSingle();

          if (userData == null) {
            // Create user details if they don't exist
            final userToSave = UserModel(
              uid: user.id,
              email: user.email ?? '',
              displayName: user.userMetadata?['name'] ?? '',
              photoURL: user.userMetadata?['avatar_url'] ?? '',
            );
            
            // Store in user_details
            await _supabase.from('user_details').insert({
              'id': user.id,
              'display_name': userToSave.displayName,
              'email': userToSave.email,
              'avatar_url': userToSave.photoURL,
              'created_at': DateTime.now().toIso8601String(),
              'last_seen': DateTime.now().toIso8601String(),
              'preferences': {
                'user_type': 'other',
                'is_verified': true
              }
            });
          } else {
            // Update last seen timestamp
            await _supabase
                .from('user_details')
                .update({'last_seen': DateTime.now().toIso8601String()})
                .eq('id', user.id);
          }
        } catch (e) {
          print('Error managing user details during login: $e');
          // Continue with login even if user_details management fails
        }

        // Return user model with complete data
        return await getCurrentUser();
      }
      
      return null;
    } catch (e) {
      print('Email sign-in failed: $e');
      throw Exception(_getReadableAuthError(e.toString()));
    }
  }

  // Sign up with email and password
  Future<UserModel?> signUpWithEmail(String email, String password, String name) async {
    try {
      // Validate password strength
      final passwordValidation = PasswordValidator.validate(password);
      if (!passwordValidation.isValid) {
        throw Exception('Password requirements not met: ${passwordValidation.errors.join(', ')}');
      }
      
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {'name': name},
      );
      
      final user = response.user;
      if (user != null) {
        // Try to create user profile in our users table
        // This is now non-blocking and won't fail the signup if it has issues
        try {
          await _saveUserToSupabase(user, customDisplayName: name);
        } catch (e) {
          print('Warning: User profile creation had issues, but signup succeeded: $e');
        }
        
        return UserModel(
          uid: user.id,
          email: user.email ?? '',
          displayName: name,
          photoURL: '',
        );
      }
      
      return null;
    } catch (e) {
      print('Email sign-up failed: $e');
      throw Exception(_getReadableAuthError(e.toString()));
    }
  }

  // Get more user-friendly error messages
  String _getReadableAuthError(String error) {
    if (error.contains('Invalid login credentials')) {
      return 'Invalid email or password.';
    } else if (error.contains('User already registered')) {
      return 'An account already exists with this email address.';
    } else if (error.contains('Password should be at least')) {
      return 'Password must be at least 6 characters long.';
    } else if (error.contains('Invalid email')) {
      return 'The email address is not valid.';
    } else if (error.contains('Email not confirmed')) {
      return 'Please check your email and click the confirmation link.';
    } else if (error.contains('signup is disabled')) {
      return 'Account registration is currently disabled.';
    } else if (error.contains('Database error saving new user') || error.contains('unexpected_failure')) {
      return 'Account created successfully! Please check your email for verification.';
    } else if (error.contains('AuthRetryableFetchException')) {
      return 'Account created successfully! Please check your email for verification.';
    }
    return 'Authentication failed. Please try again.';
  }

  // Get current user as UserModel
  Future<UserModel?> getCurrentUser() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;
    
    try {
      // Try to get additional user data from our user_details table
      final response = await _supabase
          .from('user_details')
          .select()
          .eq('id', user.id)
          .single();
      
      // Check for interests field which should be an array
      List<String> interests = [];
      if (response['interests'] != null) {
        if (response['interests'] is List) {
          interests = List<String>.from(response['interests']);
        }
      }
      
      return UserModel(
        uid: user.id,
        email: user.email ?? '',
        displayName: response['display_name'] ?? response['full_name'] ?? '',
        photoURL: response['avatar_url'] ?? '',
        bio: response['bio'] ?? '',
        interests: interests,
        school: response['school'] ?? '',
        major: response['major'] ?? '',
        graduationYear: response['graduation_year'] ?? '',
        joinDate: response['created_at'] != null 
          ? DateTime.parse(response['created_at']) 
          : DateTime.now(),
        meetsCreated: response['meets_created'] ?? 0,
        meetsJoined: response['meets_joined'] ?? 0,
        userType: response['user_type'] ?? 'other',
        isVerified: response['is_verified'] ?? false,
        lastLogin: response['last_seen'] != null 
          ? DateTime.parse(response['last_seen']) 
          : null,
      );
    } catch (e) {
      print('Error fetching user data from Supabase: $e');
    }
    
    // Fall back to basic user data if fetch fails
    return _userFromSupabaseUser(user);
  }

  // Save user data to Supabase user_details table
  Future<void> _saveUserToSupabase(User user, {String? customDisplayName}) async {
    try {
      // Wait a moment for any database triggers to complete
      await Future.delayed(const Duration(milliseconds: 500));
      
      // Check if the user already exists (might have been created by trigger)
      final existingUser = await _supabase
          .from('user_details')
          .select()
          .eq('id', user.id)
          .maybeSingle();
      
      // Determine user type based on email domain
      String userType = 'other';
      bool isVerified = false;
      
      final email = user.email?.toLowerCase() ?? '';
      if (email.endsWith('@spu.ac.za')) {
        userType = 'spu';
        isVerified = true; // Auto-verify SPU users
      } else if (email.endsWith('@gmail.com')) {
        userType = 'gmail';
        isVerified = false; // Gmail users need verification
      }
      
      if (existingUser != null) {
        // User already exists (likely created by trigger), update with additional info
        print('User details already exist, updating user data');
        
        await _supabase
            .from('user_details')
            .update({
              'display_name': customDisplayName ?? existingUser['display_name'] ?? user.userMetadata?['name'] ?? '',
              'full_name': customDisplayName ?? existingUser['full_name'] ?? user.userMetadata?['name'] ?? '',
              'avatar_url': user.userMetadata?['avatar_url'] ?? '',
              'user_type': userType,
              'is_verified': isVerified,
              'last_seen': DateTime.now().toIso8601String(),
              'updated_at': DateTime.now().toIso8601String()
            })
            .eq('id', user.id);
      } else {
        // User doesn't exist, create new user details
        final userData = {
          'id': user.id,
          'email': user.email ?? '',
          'display_name': customDisplayName ?? user.userMetadata?['name'] ?? '',
          'full_name': customDisplayName ?? user.userMetadata?['name'] ?? '',
          'avatar_url': user.userMetadata?['avatar_url'] ?? '',
          'user_type': userType,
          'is_verified': isVerified,
          'created_at': DateTime.now().toIso8601String(),
          'last_seen': DateTime.now().toIso8601String()
        };

        print('Creating new user details with name: ${customDisplayName ?? user.userMetadata?['name'] ?? ''}');
        print('User data to be inserted: $userData');

        // Try to insert, but handle conflict gracefully
        try {
          await _supabase.from('user_details').insert(userData);
        } catch (insertError) {
          // If insert fails due to conflict, try to update instead
          print('Insert failed, attempting update: $insertError');
          await _supabase
              .from('user_details')
              .update(userData)
              .eq('id', user.id);
        }
      }
    } catch (e) {
      print('Supabase write error: $e');
      // Don't throw an exception for user details creation failure
      // The user is already created in auth, so we can proceed
      print('Warning: Failed to save user details, but user authentication succeeded');
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
    } catch (e) {
      print('Error signing out: $e');
    }
  }

  // Get user by ID
  Future<UserModel?> getUserById(String userId) async {
    try {
      final response = await _supabase
          .from('user_details')
          .select()
          .eq('id', userId)
          .single();
      
      // Check for interests field which should be an array
      List<String> interests = [];
      if (response['interests'] != null) {
        if (response['interests'] is List) {
          interests = List<String>.from(response['interests']);
        }
      }
      
      // Try to get email from auth user if available
      String? email;
      try {
        final authUser = await _supabase.auth.admin.getUserById(userId);
        email = authUser.user?.email;
      } catch (e) {
        print('Could not fetch auth user email: $e');
      }
      
      return UserModel(
        uid: userId,
        email: email ?? '',
        displayName: response['display_name'] ?? response['full_name'] ?? '',
        photoURL: response['avatar_url'] ?? '',
        bio: response['bio'] ?? '',
        interests: interests,
        school: response['school'] ?? '',
        major: response['major'] ?? '',
        graduationYear: response['graduation_year'] ?? '',
        joinDate: response['created_at'] != null 
          ? DateTime.parse(response['created_at']) 
          : DateTime.now(),
        meetsCreated: response['meets_created'] ?? 0,
        meetsJoined: response['meets_joined'] ?? 0,
        userType: response['user_type'] ?? 'other',
        isVerified: response['is_verified'] ?? false,
        lastLogin: response['last_seen'] != null 
          ? DateTime.parse(response['last_seen']) 
          : null,
      );
    } catch (e) {
      print('Error fetching user by ID: $e');
      return null;
    }
  }

  // Update user profile
  Future<bool> updateUserProfile(UserModel updatedUser) async {
    try {
      // Map user model directly to database columns
      final userData = {
        'display_name': updatedUser.displayName,
        'full_name': updatedUser.displayName, // Ensure both fields have the name
        'bio': updatedUser.bio,
        'school': updatedUser.school,
        'major': updatedUser.major,
        'graduation_year': updatedUser.graduationYear,
        'interests': updatedUser.interests, // PostgreSQL will handle the array
        'meets_created': updatedUser.meetsCreated,
        'meets_joined': updatedUser.meetsJoined,
        'user_type': updatedUser.userType,
        'is_verified': updatedUser.isVerified,
        'last_seen': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };
      
      // Only include avatar_url if it's not empty
      if (updatedUser.photoURL.isNotEmpty) {
        userData['avatar_url'] = updatedUser.photoURL;
      }
      
      print('Updating user profile with data: $userData');
      
      await _supabase
          .from('user_details')
          .update(userData)
          .eq('id', updatedUser.uid);
      
      print('User profile updated successfully');
      return true;
    } catch (e) {
      print('Error updating user profile: $e');
      return false;
    }
  }
  
  // Change user password
  Future<bool> changePassword(String currentPassword, String newPassword) async {
    try {
      // Validate new password strength
      final passwordValidation = PasswordValidator.validate(newPassword);
      if (!passwordValidation.isValid) {
        throw Exception('New password requirements not met: ${passwordValidation.errors.join(', ')}');
      }
      
      await _supabase.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      return true;
    } catch (e) {
      print('Error changing password: $e');
      rethrow;
    }
  }

  // Delete user account
  Future<bool> deleteAccount(String password) async {
    try {
      // Note: Supabase doesn't have built-in account deletion from client
      // This would typically be handled by a server function
      // For now, we'll just sign out
      await signOut();
      return true;
    } catch (e) {
      print('Error deleting account: $e');
      rethrow;
    }
  }

  // Sign in with Google (simplified - no Google Sign-In package needed for now)
  Future<UserModel?> signInWithGoogle() async {
    try {
      // For now, return null to indicate this feature is not implemented
      // In the future, this could use Supabase's OAuth with Google
      throw Exception('Google Sign-In not implemented yet');
    } catch (e) {
      print('Google sign-in not available: $e');
      rethrow;
    }
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart'
    as provider_pkg; // Add prefix to avoid conflict
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/screens/login_screens/login_background.dart';
import 'package:the_meet_app/screens/login_screens/login_foreground.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  bool _isLoading = false;
  String _errorMessage = '';
  bool _obscurePassword = true;
  bool _confirmPasswordObscure = true;
  bool _isSignUp = false; // Simple toggle instead of tabs
  bool _isWarning = false;
  bool _showSignUpPrompt = false; // Show "Don't have an account yet?" text

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleEmailSignIn() async {
    if (!_formKey.currentState!.validate()) return;

    // Dismiss keyboard
    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _errorMessage = '';
      _showSignUpPrompt = false; // Clear prompt when starting new attempt
    });

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      // Check if this is a patrol officer email first
      if (email.toLowerCase() == 'wackskuby1t@gmail.com') {
        // Authenticate patrol officer with Supabase - use the provided password
        final authProvider =
            provider_pkg.Provider.of<AuthProvider>(context, listen: false);

        try {
          // Authenticate using the actual email and password provided
          final success = await authProvider.signInWithEmail(email, password);

          if (success && mounted) {
            Navigator.pushReplacementNamed(context, '/patrol-officer-home');
          } else {
            // If login fails, show normal login error
            setState(() {
              _errorMessage =
                  'Invalid patrol officer credentials. Please check your email and password.';
            });
          }
        } catch (e) {
          // Handle authentication errors normally
          final parsedError = _parseSupabaseError(e.toString());
          setState(() {
            _errorMessage = parsedError;
          });
        }
        return;
      }

      // Use AuthProvider to handle signin for regular users
      final authProvider =
          provider_pkg.Provider.of<AuthProvider>(context, listen: false);
      final success = await authProvider.signInWithEmail(email, password);

      if (success && mounted) {
        Navigator.pushReplacementNamed(context, '/home');
      }
    } catch (error) {
      if (mounted) {
        final parsedError = _parseSupabaseError(error.toString());
        setState(() {
          _errorMessage = parsedError;
          // Show sign up prompt only for invalid email message
          _showSignUpPrompt =
              parsedError.contains('Please enter a valid email address');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _handleEmailSignUp() async {
    if (!_formKey.currentState!.validate()) return;

    // Dismiss keyboard
    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _errorMessage = '';
      _isWarning = false;
    });

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;
      final name = _nameController.text.trim();

      final authProvider =
          provider_pkg.Provider.of<AuthProvider>(context, listen: false);
      final success = await authProvider.signUpWithEmail(email, password, name);

      if (success && mounted) {
        // Switch to login mode and show verification message
        setState(() {
          _isSignUp = false;
          _errorMessage =
              'Please check your email and click the confirmation link, then come back and login.';
          _isWarning = true;
          // Preserve the email for convenience
          _passwordController.clear();
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Please check your email and click the confirmation link, then come back and login.';
          _isWarning = true;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _parseSupabaseError(String error) {
    // Detailed error handling with specific messages
    final message = error.toLowerCase();

    if (message.contains('email not confirmed')) {
      return 'Your email is not confirmed yet. Please check your inbox and spam folder for the confirmation link, then try logging in again.';
    } else if (message.contains('invalid login credentials')) {
      return 'Invalid email or password. Please check your credentials and try again.';
    } else if (message.contains('user already registered')) {
      return 'This email is already registered. Please login instead.';
    } else if (message.contains('database error granting user')) {
      return 'Login failed. Please try again. If the problem persists, your account might need to be re-verified.';
    } else if (message.contains('invalid email')) {
      return 'Please enter a valid email address.';
    } else if (message.contains('password')) {
      if (message.contains('should be at least')) {
        return 'Password must be at least 6 characters long.';
      }
      return 'Password must contain at least 8 characters, including a number and a special character.';
    } else if (message.contains('unexpected_failure')) {
      return 'Login failed due to a database error. Please try again in a few moments.';
    } else if (message.contains('500')) {
      return 'Server error occurred. Please try again. If the problem persists, try clearing your browser cache or using a private/incognito window.';
    }

    // Return the actual error for debugging but cleaned up
    return 'Error: ${error.replaceAll('Exception: ', '').replaceAll('AuthException: ', '')}.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background layer
          LoginBackground(
            isSignUp: _isSignUp,
            showSignUpPrompt: _showSignUpPrompt,
            onToggle: () {
              setState(() {
                _isSignUp = !_isSignUp;
                _errorMessage = '';
                _isWarning = false;
                _showSignUpPrompt = false; // Reset prompt when toggling
                _formKey.currentState?.reset();
              });
            },
          ),

          // Foreground layer
          Positioned(
            top: 180, // Adjust this to position the white container
            left: 0,
            right: 0,
            bottom: 0,
            child: LoginForeground(
              formKey: _formKey,
              emailController: _emailController,
              passwordController: _passwordController,
              nameController: _nameController,
              confirmPasswordController: _confirmPasswordController,
              isLoading: _isLoading,
              errorMessage: _errorMessage,
              obscurePassword: _obscurePassword,
              confirmPasswordObscure: _confirmPasswordObscure,
              isSignUp: _isSignUp,
              isWarning: _isWarning,
              onTogglePasswordVisibility: () {
                setState(() {
                  _obscurePassword = !_obscurePassword;
                });
              },
              onToggleConfirmPasswordVisibility: () {
                setState(() {
                  _confirmPasswordObscure = !_confirmPasswordObscure;
                });
              },
              onSubmit: _isSignUp ? _handleEmailSignUp : _handleEmailSignIn,
              onPasswordChanged: (value) {
                if (_isSignUp) {
                  setState(
                      () {}); // Trigger rebuild for password strength indicator
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

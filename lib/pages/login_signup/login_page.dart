import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as provider_pkg; // Add prefix to avoid conflict
import 'package:the_meet_app/providers/auth_provider.dart';
import 'package:the_meet_app/screens/profile_setup_screen.dart';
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
  final TextEditingController _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
  String _errorMessage = '';
  bool _obscurePassword = true;
  bool _confirmPasswordObscure = true;
  bool _isSignUp = false; // Simple toggle instead of tabs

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
    
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    
    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;
      
      // Use AuthProvider to handle signin
      final authProvider = provider_pkg.Provider.of<AuthProvider>(context, listen: false);
      final success = await authProvider.signInWithEmail(email, password);
      
      if (success && mounted) {
        Navigator.pushReplacementNamed(context, '/home');
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = _parseSupabaseError(error.toString());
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
    
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    
    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;
      final name = _nameController.text.trim();
      
      // Use AuthProvider to handle signup with validation
      final authProvider = provider_pkg.Provider.of<AuthProvider>(context, listen: false);
      final success = await authProvider.signUpWithEmail(email, password, name);
      
      if (success && mounted) {
        // Check if user needs profile setup
        if (authProvider.needsProfileSetup) {
          final setupData = authProvider.profileSetupData;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => ProfileSetupScreen(
                userId: setupData['uid'] ?? '',
                email: setupData['email'] ?? email,
                name: setupData['name'] ?? name,
                userType: setupData['userType'] ?? 'other',
              ),
            ),
          );
        } else {
          setState(() {
            _errorMessage = 'Please check your email and click the confirmation link, then come back and login.';
            _isSignUp = false; // Switch to sign in mode
          });
        }
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = _parseSupabaseError(error.toString());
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
    // Clean up common Supabase error messages
    if (error.contains('Invalid login credentials')) {
      return 'Invalid email or password';
    } else if (error.contains('User already registered')) {
      return 'An account with this email already exists';
    } else if (error.contains('Password requirements not met')) {
      return error.replaceAll('Exception: ', '').replaceAll('Password requirements not met: ', 'Password requirements not met:\n');
    } else if (error.contains('Password should be at least')) {
      return 'Password must be at least 6 characters long';
    } else if (error.contains('Invalid email')) {
      return 'Please enter a valid email address';
    } else if (error.contains('Email not confirmed')) {
      return 'Please check your email and click the confirmation link, then come back and login';
    } else if (error.contains('signup is disabled')) {
      return 'Account registration is currently disabled';
    } else if (error.contains('Account not verified')) {
      return 'Please complete the verification process for your account';
    }
    return error.replaceAll('Exception: ', '').replaceAll('AuthException: ', '');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background layer
          LoginBackground(
            isSignUp: _isSignUp,
            onToggle: () {
              setState(() {
                _isSignUp = !_isSignUp;
                _errorMessage = '';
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
                  setState(() {}); // Trigger rebuild for password strength indicator
                }
              },
            ),
          ),
        ],
      ),
    );
  }
  
}

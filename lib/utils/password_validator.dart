import 'package:flutter/material.dart';

enum PasswordStrength {
  weak,
  fair,
  good,
  strong,
}

class PasswordValidationResult {
  final bool isValid;
  final PasswordStrength strength;
  final List<String> errors;
  final String strengthText;
  final Color strengthColor;
  final double strengthScore;

  PasswordValidationResult({
    required this.isValid,
    required this.strength,
    required this.errors,
    required this.strengthText,
    required this.strengthColor,
    required this.strengthScore,
  });
}

class PasswordValidator {
  static const int minLength = 8;
  
  static PasswordValidationResult validate(String password) {
    final errors = <String>[];
    int score = 0;
    
    // Check minimum length
    if (password.length < minLength) {
      errors.add('Password must be at least $minLength characters long');
    } else {
      score += 1;
    }
    
    // Check for at least one letter
    if (!RegExp(r'[a-zA-Z]').hasMatch(password)) {
      errors.add('Password must contain at least one letter');
    } else {
      score += 1;
    }
    
    // Check for at least one number
    if (!RegExp(r'[0-9]').hasMatch(password)) {
      errors.add('Password must contain at least one number');
    } else {
      score += 1;
    }
    
    // Additional strength checks
    if (RegExp(r'[A-Z]').hasMatch(password)) {
      score += 1; // Uppercase letter
    }
    
    if (RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(password)) {
      score += 1; // Special character
    }
    
    if (password.length >= 12) {
      score += 1; // Longer length
    }
    
    // Determine strength
    PasswordStrength strength;
    String strengthText;
    Color strengthColor;
    double strengthScore;
    
    if (score <= 2) {
      strength = PasswordStrength.weak;
      strengthText = 'Weak';
      strengthColor = Colors.red;
      strengthScore = 0.25;
    } else if (score <= 3) {
      strength = PasswordStrength.fair;
      strengthText = 'Fair';
      strengthColor = Colors.orange;
      strengthScore = 0.5;
    } else if (score <= 4) {
      strength = PasswordStrength.good;
      strengthText = 'Good';
      strengthColor = Colors.blue;
      strengthScore = 0.75;
    } else {
      strength = PasswordStrength.strong;
      strengthText = 'Strong';
      strengthColor = Colors.green;
      strengthScore = 1.0;
    }
    
    final isValid = errors.isEmpty;
    
    return PasswordValidationResult(
      isValid: isValid,
      strength: strength,
      errors: errors,
      strengthText: strengthText,
      strengthColor: strengthColor,
      strengthScore: strengthScore,
    );
  }
  
  static List<String> getPasswordRequirements() {
    return [
      'At least $minLength characters long',
      'Contains at least one letter (a-z, A-Z)',
      'Contains at least one number (0-9)',
      'For stronger security, use uppercase letters and special characters',
    ];
  }
}

import 'package:flutter/material.dart';

class AppTheme {
  // Primary Colors
  static const Color primaryColor = Color(0xFF2196F3);  // Blue
  static const Color primaryLight = Color(0xFF64B5F6);  // Light Blue
  static const Color primaryDark = Color(0xFF1976D2);   // Dark Blue
  static const Color accentColor = Color(0xFF7C4DFF);   // Purple

  // Background Colors
  static const Color backgroundColor = Color(0xFFFAFAFA);
  static const Color surfaceColor = Color(0xFFFFFFFF);
  static const Color secondaryBackground = Color(0xFFF5F5F5);
  static const Color scaffoldBackground = Color(0xFFFFFFFF);

  // Text Colors
  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);
  static const Color textLight = Color(0xFFFFFFFF);
  static const Color textDisabled = Color(0xFFBDBDBD);

  // Interactive Elements
  static const Color buttonPrimary = primaryColor;
  static const Color buttonSecondary = Color(0xFF757575);
  static const Color linkColor = primaryColor;
  static const Color selectionColor = Color(0xFFE3F2FD);

  // Status Colors
  static const Color success = Color(0xFF4CAF50);
  static const Color error = Color(0xFFFF5252);
  static const Color warning = Color(0xFFFFC107);
  static const Color info = Color(0xFF2196F3);

  // UI Element Colors
  static const Color dividerColor = Color(0xFFE0E0E0);
  static const Color borderColor = Color(0xFFE0E0E0);
  static final Color shadowColor = Colors.black.withOpacity(0.1);
  static const Color iconPrimary = Color(0xFF757575);
  static const Color iconSecondary = Color(0xFFBDBDBD);

  // Meet-Specific Colors
  static const Color meetTypeCoffee = Color(0xFF795548);  // Brown
  static const Color meetTypeStudy = primaryColor;        // Blue
  static const Color meetTypeMeal = Color(0xFF4CAF50);    // Green
  static const Color meetTypeActivity = Color(0xFF7C4DFF); // Purple
  static const Color participantIndicator = Color(0xFF4CAF50);
  static const Color availabilityIndicator = Color(0xFFFF5252);

  // Input/Form Colors
  static const Color inputBackground = Color(0xFFFAFAFA);
  static const Color inputBorder = Color(0xFFE0E0E0);
  static const Color inputFocused = primaryColor;
  static const Color placeholderText = Color(0xFF9E9E9E);

  // Dark Theme Colors (to be used when implementing dark mode)
  static const Color darkPrimaryColor = Color(0xFF1976D2);
  static const Color darkBackgroundColor = Color(0xFF121212);
  static const Color darkSurfaceColor = Color(0xFF1E1E1E);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xFFB0B0B0);

  // Get theme data
  static ThemeData getLightTheme() {
    return ThemeData(
      primaryColor: primaryColor,
      primaryColorLight: primaryLight,
      primaryColorDark: primaryDark,
      scaffoldBackgroundColor: scaffoldBackground,
      colorScheme: const ColorScheme.light(
        primary: primaryColor,
        secondary: accentColor,
        surface: surfaceColor,
        background: backgroundColor,
        error: error,
      ),
      appBarTheme: const AppBarTheme(
        color: primaryColor,
        foregroundColor: textLight,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(color: textPrimary),
        displayMedium: TextStyle(color: textPrimary),
        displaySmall: TextStyle(color: textPrimary),
        headlineMedium: TextStyle(color: textPrimary),
        headlineSmall: TextStyle(color: textPrimary),
        titleLarge: TextStyle(color: textPrimary),
        bodyLarge: TextStyle(color: textPrimary),
        bodyMedium: TextStyle(color: textPrimary),
        labelLarge: TextStyle(color: textPrimary),
      ).apply(
        fontFamily: 'Montserrat',
      ),
      iconTheme: const IconThemeData(
        color: iconPrimary,
      ),
      dividerTheme: const DividerThemeData(
        color: dividerColor,
      ),
      cardTheme: CardTheme(
        color: surfaceColor,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: borderColor),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        fillColor: inputBackground,
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: inputFocused),
        ),
      ),
    );
  }

  // Dark theme to be implemented later
  static ThemeData getDarkTheme() {
    // TODO: Implement dark theme
    return getLightTheme();
  }
}

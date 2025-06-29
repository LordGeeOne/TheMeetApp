import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ThemeType {
  light
}

class ThemeProvider with ChangeNotifier {
  final ThemeType _currentTheme = ThemeType.light;
  late SharedPreferences _prefs;
  bool _isInitialized = false;
  
  // Cached theme data to avoid rebuilding
  ThemeData? _lightTheme;

  ThemeType get currentTheme => _currentTheme;
  bool get isInitialized => _isInitialized;

  // Static method to preload theme before app starts
  static Future<ThemeProvider> preloadTheme() async {
    final provider = ThemeProvider(loadSync: true);
    await provider._loadThemeSync();
    return provider;
  }

  // Search bar color getter
  Color get searchBarColor => Colors.white;

  // Search bar icon color getter
  Color get searchBarIconColor => Colors.grey[600]!;

  // Background color for filter chips
  Color get filterChipBackgroundColor => Colors.grey[300]!;

  // Secondary text color
  Color get secondaryTextColor => Colors.grey[700]!;

  // Card background color
  Color get cardBackgroundColor => Colors.white;

  // Secondary background color
  Color get secondaryBackgroundColor => Colors.grey[200]!;

  // Card border color
  Color get cardBorderColor => Colors.grey[200]!;

  // Icon color
  Color get iconColor => Colors.grey[600]!;

  // Border color
  Color get borderColor => Colors.grey[300]!;

  // Theme data getter - Use lazy loading
  ThemeData get theme => _lightTheme ??= _createLightTheme();

  // Method to get ThemeData for a specific ThemeType
  ThemeData getThemeDataByType(ThemeType type) => _lightTheme ??= _createLightTheme();

  // Helper to get string name for a theme type
  String getThemeName(ThemeType type) => 'Light';

  // Constructor with optional sync loading
  ThemeProvider({bool loadSync = false}) {
    if (!loadSync) {
      _loadTheme();
    }
  }

  // Load the saved theme
  Future<void> _loadTheme() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      _isInitialized = true;
      notifyListeners();
    } catch (e) {
      print('Error loading theme: $e');
    }
  }

  // Synchronous version of load theme for preloading
  Future<void> _loadThemeSync() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      _isInitialized = true;
    } catch (e) {
      print('Error loading theme synchronously: $e');
    }
  }

  // Set theme method - simplified since we only have light theme
  Future<void> setTheme(ThemeType theme) async {
    // No need to do anything since we only have light theme
    return;
  }

  // Create light theme
  ThemeData _createLightTheme() {
    return ThemeData.light().copyWith(
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF667eea), // Brand Blue from style guide
        secondary: Color(0xFF764ba2), // Purple Accent from style guide
        surface: Colors.white,
        error: Colors.red,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: Colors.black,
        onError: Colors.white,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: Color(0xFF667eea), // Brand Blue from style guide
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      cardTheme: CardTheme(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF667eea),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: const Color(0xFF667eea),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: Color(0xFF667eea),
        unselectedItemColor: Colors.grey,
      ),
      scaffoldBackgroundColor: const Color(0xFFF8F8F8),
      inputDecorationTheme: InputDecorationTheme(
        fillColor: Colors.white,
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
  }
}
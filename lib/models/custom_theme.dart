import 'dart:convert';
import 'package:flutter/material.dart';

class CustomTheme {
  final String name;
  final Map<String, Map<String, Color>> colorCategories;
  final Map<String, Map<String, List<Color>>> gradients;

  CustomTheme({
    required this.name,
    required this.colorCategories,
    Map<String, Map<String, List<Color>>>? gradients,
  }) : gradients = gradients ?? {
    'Cards': {
      'Home Card': [const Color(0xFF667eea), const Color(0xFF764ba2)],
      'Meet Card': [const Color(0xFF6B8DD6), const Color(0xFF8E37D7)],
    },
  };

  // Convert to JSON for storage
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'colorCategories': colorCategories.map(
        (category, colors) => MapEntry(
          category,
          colors.map(
            (name, color) => MapEntry(
              name,
              '#${color.value.toRadixString(16).padLeft(8, '0')}',
            ),
          ),
        ),
      ),
      'gradients': gradients.map(
        (category, gradientMap) => MapEntry(
          category,
          gradientMap.map(
            (name, colors) => MapEntry(
              name,
              colors.map((c) => '#${c.value.toRadixString(16).padLeft(8, '0')}').toList(),
            ),
          ),
        ),
      ),
    };
  }

  // Create from JSON for loading
  factory CustomTheme.fromJson(Map<String, dynamic> json) {
    final gradientsJson = json['gradients'] as Map<String, dynamic>?;
    
    return CustomTheme(
      name: json['name'],
      colorCategories: (json['colorCategories'] as Map<String, dynamic>).map(
        (category, colors) => MapEntry(
          category,
          (colors as Map<String, dynamic>).map(
            (name, colorString) => MapEntry(
              name,
              Color(int.parse((colorString as String).substring(1), radix: 16)),
            ),
          ),
        ),
      ),
      gradients: gradientsJson?.map(
        (category, gradientMap) => MapEntry(
          category,
          (gradientMap as Map<String, dynamic>).map(
            (name, colorList) => MapEntry(
              name,
              (colorList as List<dynamic>).map(
                (colorString) => Color(
                  int.parse((colorString as String).substring(1), radix: 16),
                ),
              ).toList(),
            ),
          ),
        ),
      ),
    );
  }

  // Get a gradient by name
  List<Color>? getGradient(String category, String name) {
    return gradients[category]?[name];
  }

  // Get a LinearGradient by name with default settings
  LinearGradient? getLinearGradient(String category, String name, {
    AlignmentGeometry begin = Alignment.topLeft,
    AlignmentGeometry end = Alignment.bottomRight,
  }) {
    final colors = gradients[category]?[name];
    if (colors == null || colors.isEmpty) {
      return null;
    }
    return LinearGradient(
      begin: begin,
      end: end,
      colors: colors,
    );
  }

  // Helper to get all gradient categories
  List<String> get gradientCategories => gradients.keys.toList();
  
  // Helper to get all gradient names in a category
  List<String>? getGradientNames(String category) => gradients[category]?.keys.toList();

  // Create a ThemeData from this custom theme
  ThemeData toThemeData() {
    return ThemeData(
      primaryColor: colorCategories['Primary Colors']?['Primary Color'] ?? Colors.blue,
      colorScheme: ColorScheme(
        brightness: Brightness.light,
        primary: colorCategories['Primary Colors']?['Primary Color'] ?? Colors.blue,
        onPrimary: colorCategories['Text Colors']?['Text Light'] ?? Colors.white,
        secondary: colorCategories['Primary Colors']?['Accent Color'] ?? Colors.blueAccent,
        onSecondary: colorCategories['Text Colors']?['Text Light'] ?? Colors.white,
        error: colorCategories['Status Colors']?['Error'] ?? Colors.red,
        onError: colorCategories['Text Colors']?['Text Light'] ?? Colors.white,
        background: colorCategories['Background Colors']?['Background'] ?? Colors.white,
        onBackground: colorCategories['Text Colors']?['Text Primary'] ?? Colors.black,
        surface: colorCategories['Background Colors']?['Surface'] ?? Colors.white,
        onSurface: colorCategories['Text Colors']?['Text Primary'] ?? Colors.black,
      ),
      scaffoldBackgroundColor: colorCategories['Background Colors']?['Scaffold Background'],
      textTheme: TextTheme(
        bodyLarge: TextStyle(color: colorCategories['Text Colors']?['Text Primary']),
        bodyMedium: TextStyle(color: colorCategories['Text Colors']?['Text Primary']),
        bodySmall: TextStyle(color: colorCategories['Text Colors']?['Text Secondary']),
      ).apply(
        fontFamily: 'Montserrat',
      ),
      iconTheme: IconThemeData(
        color: colorCategories['UI Elements']?['Icon Primary'],
      ),
      dividerTheme: DividerThemeData(
        color: colorCategories['UI Elements']?['Divider'],
      ),
      buttonTheme: ButtonThemeData(
        buttonColor: colorCategories['Interactive Elements']?['Button Primary'],
      ),
      inputDecorationTheme: InputDecorationTheme(
        fillColor: colorCategories['Form Colors']?['Input Background'],
        focusColor: colorCategories['Form Colors']?['Input Focused'],
      ),
    );
  }
}

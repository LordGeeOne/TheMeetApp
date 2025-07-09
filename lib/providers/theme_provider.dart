import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_meet_app/models/custom_theme.dart';

enum ThemeType {
  spu1,  // SPU Theme 1 (Default)
  nwu1,  // NWU Theme 1
  wsu1,  // WSU Theme 1
  vut1,  // VUT Theme 1
  dut1,  // DUT Theme 1
  wits1, // WITS Theme 1
  cput1, // CPUT Theme 1
  cut1,  // CUT Theme 1
  uct1,  // UCT Theme 1
  up1,   // UP Theme 1
  uj1,   // UJ Theme 1
  ul1,   // UL Theme 1
  ufs1,  // UFS Theme 1
  uwc1,  // UWC Theme 1
}

class ThemeProvider with ChangeNotifier {
  ThemeType _currentTheme = ThemeType.spu1; // Default to SPU 1 theme
  bool _isInitialized = false;
  ThemeData? _themeData;
  CustomTheme? _customTheme;
  
  // Hardcoded themes with specified colors
  final Map<ThemeType, CustomTheme> _hardcodedThemes = {
    ThemeType.spu1: CustomTheme(
      name: "SPU 1",
      colorCategories: {
        'Primary Colors': {
          'Primary Color': const Color(0xFFCD1338),
          'Accent Color': const Color(0xFFF26522),
        },
        'Text Colors': {
          'Text Primary': Colors.black87,
          'Text Secondary': Colors.black54,
          'Text Light': Colors.white,
        },
        'Background Colors': {
          'Background': Colors.white,
          'Surface': Colors.white,
          'Scaffold Background': const Color(0xFFF5F5F5),
        },
        'Status Colors': {
          'Error': Colors.red,
          'Success': Colors.green,
          'Warning': Colors.orange,
          'Info': Colors.blue,
        },
        'UI Elements': {
          'Icon Primary': const Color(0xFFCD1338),
          'Divider': Colors.grey[300]!,
        },
        'Interactive Elements': {
          'Button Primary': const Color(0xFFCD1338),
        },
        'Form Colors': {
          'Input Background': Colors.grey[100]!,
          'Input Focused': const Color(0xFFCD1338).withOpacity(0.1),
        },
      },
      gradients: {
        'Cards': {
          'Home Card': [const Color(0xFFF26522), const Color(0xFFCD1338)],
          'Meet Card': [const Color(0xFFF26522), const Color(0xFFCD1338)],
        },
      },
    ),
    ThemeType.nwu1: CustomTheme(
      name: "NWU 1",
      colorCategories: {
        'Primary Colors': {
          'Primary Color': const Color(0xFF6A097A),
          'Accent Color': const Color(0xFF205487),
        },
        'Text Colors': {
          'Text Primary': Colors.black87,
          'Text Secondary': Colors.black54,
          'Text Light': Colors.white,
        },
        'Background Colors': {
          'Background': Colors.white,
          'Surface': Colors.white,
          'Scaffold Background': const Color(0xFFF5F5F5),
        },
        'Status Colors': {
          'Error': Colors.red,
          'Success': Colors.green,
          'Warning': Colors.orange,
          'Info': Colors.blue,
        },
        'UI Elements': {
          'Icon Primary': const Color(0xFF6A097A),
          'Divider': Colors.grey[300]!,
        },
        'Interactive Elements': {
          'Button Primary': const Color(0xFF6A097A),
        },
        'Form Colors': {
          'Input Background': Colors.grey[100]!,
          'Input Focused': const Color(0xFF6A097A).withOpacity(0.1),
        },
      },
      gradients: {
        'Cards': {
          'Home Card': [const Color(0xFF205487), const Color(0xFF6A097A)],
          'Meet Card': [const Color(0xFF205487), const Color(0xFF6A097A)],
        },
      },
    ),
    ThemeType.wsu1: CustomTheme(
      name: "WSU 1",
      colorCategories: {
        'Primary Colors': {
          'Primary Color': const Color(0xFF28232A),
          'Accent Color': const Color(0xFF8E8D8F),
        },
        'Text Colors': {
          'Text Primary': Colors.black87,
          'Text Secondary': Colors.black54,
          'Text Light': Colors.white,
        },
        'Background Colors': {
          'Background': Colors.white,
          'Surface': Colors.white,
          'Scaffold Background': const Color(0xFFF5F5F5),
        },
        'Status Colors': {
          'Error': Colors.red,
          'Success': Colors.green,
          'Warning': Colors.orange,
          'Info': Colors.blue,
        },
        'UI Elements': {
          'Icon Primary': const Color(0xFF28232A),
          'Divider': Colors.grey[300]!,
        },
        'Interactive Elements': {
          'Button Primary': const Color(0xFF28232A),
        },
        'Form Colors': {
          'Input Background': Colors.grey[100]!,
          'Input Focused': const Color(0xFF28232A).withOpacity(0.1),
        },
      },
      gradients: {
        'Cards': {
          'Home Card': [const Color(0xFF8E8D8F), const Color(0xFF28232A)],
          'Meet Card': [const Color(0xFF8E8D8F), const Color(0xFF28232A)],
        },
      },
    ),
    ThemeType.vut1: CustomTheme(
      name: "VUT 1",
      colorCategories: {
        'Primary Colors': {
          'Primary Color': const Color(0xFF193768),
          'Accent Color': const Color(0xFFCF8D2A),
        },
        'Text Colors': {
          'Text Primary': Colors.black87,
          'Text Secondary': Colors.black54,
          'Text Light': Colors.white,
        },
        'Background Colors': {
          'Background': Colors.white,
          'Surface': Colors.white,
          'Scaffold Background': const Color(0xFFF5F5F5),
        },
        'Status Colors': {
          'Error': Colors.red,
          'Success': Colors.green,
          'Warning': Colors.orange,
          'Info': Colors.blue,
        },
        'UI Elements': {
          'Icon Primary': const Color(0xFF193768),
          'Divider': Colors.grey[300]!,
        },
        'Interactive Elements': {
          'Button Primary': const Color(0xFF193768),
        },
        'Form Colors': {
          'Input Background': Colors.grey[100]!,
          'Input Focused': const Color(0xFF193768).withOpacity(0.1),
        },
      },
      gradients: {
        'Cards': {
          'Home Card': [const Color(0xFFCF8D2A), const Color(0xFF193768)],
          'Meet Card': [const Color(0xFFCF8D2A), const Color(0xFF193768)],
        },
      },
    ),
    ThemeType.dut1: CustomTheme(
      name: "DUT 1",
      colorCategories: {
        'Primary Colors': {
          'Primary Color': const Color(0xFF363435),
          'Accent Color': const Color(0xFFD2333C),
        },
        'Text Colors': {
          'Text Primary': Colors.black87,
          'Text Secondary': Colors.black54,
          'Text Light': Colors.white,
        },
        'Background Colors': {
          'Background': Colors.white,
          'Surface': Colors.white,
          'Scaffold Background': const Color(0xFFF5F5F5),
        },
        'Status Colors': {
          'Error': Colors.red,
          'Success': Colors.green,
          'Warning': Colors.orange,
          'Info': Colors.blue,
        },
        'UI Elements': {
          'Icon Primary': const Color(0xFF363435),
          'Divider': Colors.grey[300]!,
        },
        'Interactive Elements': {
          'Button Primary': const Color(0xFF363435),
        },
        'Form Colors': {
          'Input Background': Colors.grey[100]!,
          'Input Focused': const Color(0xFF363435).withOpacity(0.1),
        },
      },
      gradients: {
        'Cards': {
          'Home Card': [const Color(0xFFD2333C), const Color(0xFF363435)],
          'Meet Card': [const Color(0xFFD2333C), const Color(0xFF363435)],
        },
      },
    ),
    ThemeType.wits1: CustomTheme(
      name: "WITS 1",
      colorCategories: {
        'Primary Colors': {
          'Primary Color': const Color(0xFF16307F),
          'Accent Color': const Color(0xFF927145),
        },
        'Text Colors': {
          'Text Primary': Colors.black87,
          'Text Secondary': Colors.black54,
          'Text Light': Colors.white,
        },
        'Background Colors': {
          'Background': Colors.white,
          'Surface': Colors.white,
          'Scaffold Background': const Color(0xFFF5F5F5),
        },
        'Status Colors': {
          'Error': Colors.red,
          'Success': Colors.green,
          'Warning': Colors.orange,
          'Info': Colors.blue,
        },
        'UI Elements': {
          'Icon Primary': const Color(0xFF16307F),
          'Divider': Colors.grey[300]!,
        },
        'Interactive Elements': {
          'Button Primary': const Color(0xFF16307F),
        },
        'Form Colors': {
          'Input Background': Colors.grey[100]!,
          'Input Focused': const Color(0xFF16307F).withOpacity(0.1),
        },
      },
      gradients: {
        'Cards': {
          'Home Card': [const Color(0xFF927145), const Color(0xFF16307F)],
          'Meet Card': [const Color(0xFF927145), const Color(0xFF16307F)],
        },
      },
    ),
    ThemeType.cput1: CustomTheme(
      name: "CPUT 1",
      colorCategories: {
        'Primary Colors': {
          'Primary Color': const Color(0xFF213C8B),
          'Accent Color': const Color(0xFF0099CF),
        },
        'Text Colors': {
          'Text Primary': Colors.black87,
          'Text Secondary': Colors.black54,
          'Text Light': Colors.white,
        },
        'Background Colors': {
          'Background': Colors.white,
          'Surface': Colors.white,
          'Scaffold Background': const Color(0xFFF5F5F5),
        },
        'Status Colors': {
          'Error': Colors.red,
          'Success': Colors.green,
          'Warning': Colors.orange,
          'Info': Colors.blue,
        },
        'UI Elements': {
          'Icon Primary': const Color(0xFF213C8B),
          'Divider': Colors.grey[300]!,
        },
        'Interactive Elements': {
          'Button Primary': const Color(0xFF213C8B),
        },
        'Form Colors': {
          'Input Background': Colors.grey[100]!,
          'Input Focused': const Color(0xFF213C8B).withOpacity(0.1),
        },
      },
      gradients: {
        'Cards': {
          'Home Card': [const Color(0xFF0099CF), const Color(0xFF213C8B)],
          'Meet Card': [const Color(0xFF0099CF), const Color(0xFF213C8B)],
        },
      },
    ),
    ThemeType.cut1: CustomTheme(
      name: "CUT 1",
      colorCategories: {
        'Primary Colors': {
          'Primary Color': const Color(0xFFA70E13),
          'Accent Color': const Color(0xFF20629A),
        },
        'Text Colors': {
          'Text Primary': Colors.black87,
          'Text Secondary': Colors.black54,
          'Text Light': Colors.white,
        },
        'Background Colors': {
          'Background': Colors.white,
          'Surface': Colors.white,
          'Scaffold Background': const Color(0xFFF5F5F5),
        },
        'Status Colors': {
          'Error': Colors.red,
          'Success': Colors.green,
          'Warning': Colors.orange,
          'Info': Colors.blue,
        },
        'UI Elements': {
          'Icon Primary': const Color(0xFFA70E13),
          'Divider': Colors.grey[300]!,
        },
        'Interactive Elements': {
          'Button Primary': const Color(0xFFA70E13),
        },
        'Form Colors': {
          'Input Background': Colors.grey[100]!,
          'Input Focused': const Color(0xFFA70E13).withOpacity(0.1),
        },
      },
      gradients: {
        'Cards': {
          'Home Card': [const Color(0xFF20629A), const Color(0xFFA70E13)],
          'Meet Card': [const Color(0xFF20629A), const Color(0xFFA70E13)],
        },
      },
    ),
    ThemeType.uct1: CustomTheme(
      name: "UCT 1",
      colorCategories: {
        'Primary Colors': {
          'Primary Color': const Color(0xFF231F20),
          'Accent Color': const Color(0xFF0090D0),
        },
        'Text Colors': {
          'Text Primary': Colors.black87,
          'Text Secondary': Colors.black54,
          'Text Light': Colors.white,
        },
        'Background Colors': {
          'Background': Colors.white,
          'Surface': Colors.white,
          'Scaffold Background': const Color(0xFFF5F5F5),
        },
        'Status Colors': {
          'Error': Colors.red,
          'Success': Colors.green,
          'Warning': Colors.orange,
          'Info': Colors.blue,
        },
        'UI Elements': {
          'Icon Primary': const Color(0xFF231F20),
          'Divider': Colors.grey[300]!,
        },
        'Interactive Elements': {
          'Button Primary': const Color(0xFF231F20),
        },
        'Form Colors': {
          'Input Background': Colors.grey[100]!,
          'Input Focused': const Color(0xFF231F20).withOpacity(0.1),
        },
      },
      gradients: {
        'Cards': {
          'Home Card': [const Color(0xFF0090D0), const Color(0xFF231F20)],
          'Meet Card': [const Color(0xFF0090D0), const Color(0xFF231F20)],
        },
      },
    ),
    ThemeType.up1: CustomTheme(
      name: "UP 1",
      colorCategories: {
        'Primary Colors': {
          'Primary Color': const Color(0xFF003AE9),
          'Accent Color': const Color(0xFFEFAB02),
        },
        'Text Colors': {
          'Text Primary': Colors.black87,
          'Text Secondary': Colors.black54,
          'Text Light': Colors.white,
        },
        'Background Colors': {
          'Background': Colors.white,
          'Surface': Colors.white,
          'Scaffold Background': const Color(0xFFF5F5F5),
        },
        'Status Colors': {
          'Error': Colors.red,
          'Success': Colors.green,
          'Warning': Colors.orange,
          'Info': Colors.blue,
        },
        'UI Elements': {
          'Icon Primary': const Color(0xFF003AE9),
          'Divider': Colors.grey[300]!,
        },
        'Interactive Elements': {
          'Button Primary': const Color(0xFF003AE9),
        },
        'Form Colors': {
          'Input Background': Colors.grey[100]!,
          'Input Focused': const Color(0xFF003AE9).withOpacity(0.1),
        },
      },
      gradients: {
        'Cards': {
          'Home Card': [const Color(0xFFEFAB02), const Color(0xFF003AE9)],
          'Meet Card': [const Color(0xFFEFAB02), const Color(0xFF003AE9)],
        },
      },
    ),
    ThemeType.uj1: CustomTheme(
      name: "UJ 1",
      colorCategories: {
        'Primary Colors': {
          'Primary Color': const Color(0xFFF2651C),
          'Accent Color': const Color(0xFFBF4200),
        },
        'Text Colors': {
          'Text Primary': Colors.black87,
          'Text Secondary': Colors.black54,
          'Text Light': Colors.white,
        },
        'Background Colors': {
          'Background': Colors.white,
          'Surface': Colors.white,
          'Scaffold Background': const Color(0xFFF5F5F5),
        },
        'Status Colors': {
          'Error': Colors.red,
          'Success': Colors.green,
          'Warning': Colors.orange,
          'Info': Colors.blue,
        },
        'UI Elements': {
          'Icon Primary': const Color(0xFFF2651C),
          'Divider': Colors.grey[300]!,
        },
        'Interactive Elements': {
          'Button Primary': const Color(0xFFF2651C),
        },
        'Form Colors': {
          'Input Background': Colors.grey[100]!,
          'Input Focused': const Color(0xFFF2651C).withOpacity(0.1),
        },
      },
      gradients: {
        'Cards': {
          'Home Card': [const Color(0xFFBF4200), const Color(0xFFF2651C)],
          'Meet Card': [const Color(0xFFBF4200), const Color(0xFFF2651C)],
        },
      },
    ),
    ThemeType.ul1: CustomTheme(
      name: "UL 1",
      colorCategories: {
        'Primary Colors': {
          'Primary Color': const Color(0xFFC7A93F),
          'Accent Color': const Color(0xFF2156A5),
        },
        'Text Colors': {
          'Text Primary': Colors.black87,
          'Text Secondary': Colors.black54,
          'Text Light': Colors.white,
        },
        'Background Colors': {
          'Background': Colors.white,
          'Surface': Colors.white,
          'Scaffold Background': const Color(0xFFF5F5F5),
        },
        'Status Colors': {
          'Error': Colors.red,
          'Success': Colors.green,
          'Warning': Colors.orange,
          'Info': Colors.blue,
        },
        'UI Elements': {
          'Icon Primary': const Color(0xFFC7A93F),
          'Divider': Colors.grey[300]!,
        },
        'Interactive Elements': {
          'Button Primary': const Color(0xFFC7A93F),
        },
        'Form Colors': {
          'Input Background': Colors.grey[100]!,
          'Input Focused': const Color(0xFFC7A93F).withOpacity(0.1),
        },
      },
      gradients: {
        'Cards': {
          'Home Card': [const Color(0xFF2156A5), const Color(0xFFC7A93F)],
          'Meet Card': [const Color(0xFF2156A5), const Color(0xFFC7A93F)],
        },
      },
    ),
    ThemeType.ufs1: CustomTheme(
      name: "UFS 1",
      colorCategories: {
        'Primary Colors': {
          'Primary Color': const Color(0xFF001D63),
          'Accent Color': const Color(0xFFC41130),
        },
        'Text Colors': {
          'Text Primary': Colors.black87,
          'Text Secondary': Colors.black54,
          'Text Light': Colors.white,
        },
        'Background Colors': {
          'Background': Colors.white,
          'Surface': Colors.white,
          'Scaffold Background': const Color(0xFFF5F5F5),
        },
        'Status Colors': {
          'Error': Colors.red,
          'Success': Colors.green,
          'Warning': Colors.orange,
          'Info': Colors.blue,
        },
        'UI Elements': {
          'Icon Primary': const Color(0xFF001D63),
          'Divider': Colors.grey[300]!,
        },
        'Interactive Elements': {
          'Button Primary': const Color(0xFF001D63),
        },
        'Form Colors': {
          'Input Background': Colors.grey[100]!,
          'Input Focused': const Color(0xFF001D63).withOpacity(0.1),
        },
      },
      gradients: {
        'Cards': {
          'Home Card': [const Color(0xFFC41130), const Color(0xFF001D63)],
          'Meet Card': [const Color(0xFFC41130), const Color(0xFF001D63)],
        },
      },
    ),
    ThemeType.uwc1: CustomTheme(
      name: "UWC 1",
      colorCategories: {
        'Primary Colors': {
          'Primary Color': const Color(0xFF09195C),
          'Accent Color': const Color(0xFFBEAA75),
        },
        'Text Colors': {
          'Text Primary': Colors.black87,
          'Text Secondary': Colors.black54,
          'Text Light': Colors.white,
        },
        'Background Colors': {
          'Background': Colors.white,
          'Surface': Colors.white,
          'Scaffold Background': const Color(0xFFF5F5F5),
        },
        'Status Colors': {
          'Error': Colors.red,
          'Success': Colors.green,
          'Warning': Colors.orange,
          'Info': Colors.blue,
        },
        'UI Elements': {
          'Icon Primary': const Color(0xFF09195C),
          'Divider': Colors.grey[300]!,
        },
        'Interactive Elements': {
          'Button Primary': const Color(0xFF09195C),
        },
        'Form Colors': {
          'Input Background': Colors.grey[100]!,
          'Input Focused': const Color(0xFF09195C).withOpacity(0.1),
        },
      },
      gradients: {
        'Cards': {
          'Home Card': [const Color(0xFFBEAA75), const Color(0xFF09195C)],
          'Meet Card': [const Color(0xFFBEAA75), const Color(0xFF09195C)],
        },
      },
    ),
  };

  ThemeProvider({bool loadSync = false}) {
    if (!loadSync) {
      _loadTheme();
    }
  }

  ThemeType get currentTheme => _currentTheme;
  bool get isInitialized => _isInitialized;
  ThemeData get theme => _themeData ?? _getDefaultTheme();
  CustomTheme? get currentCustomTheme => _customTheme;

  // Color getters for easy access
  Color get cardBackgroundColor => _themeData?.cardColor ?? Colors.white;
  Color get borderColor => _themeData?.dividerColor ?? Colors.grey[300]!;
  Color get iconColor => _themeData?.iconTheme.color ?? Colors.grey[600]!;
  Color get secondaryTextColor => _themeData?.textTheme.bodySmall?.color ?? Colors.grey[700]!;

  // Load theme settings
  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Load current theme
    final savedThemeString = prefs.getString('theme');
    
    if (savedThemeString != null && savedThemeString.startsWith('ThemeType.')) {
      // Handle hardcoded themes
      final themeString = savedThemeString.replaceAll('ThemeType.', '');
      try {
        _currentTheme = ThemeType.values.firstWhere(
          (type) => type.toString() == 'ThemeType.$themeString',
          orElse: () => ThemeType.spu1, // Default to SPU1 if not found
        );
      } catch (e) {
        print('Error loading theme: $e');
        _currentTheme = ThemeType.spu1; // Default to SPU1 if error
      }
    } else {
      // Default to SPU1 if no saved theme or not valid
      _currentTheme = ThemeType.spu1;
    }
    
    _customTheme = _hardcodedThemes[_currentTheme];
    _updateThemeData();
    
    _isInitialized = true;
    notifyListeners();
  }

  // Update theme data based on current theme type
  void _updateThemeData() {
    // Use the hardcoded theme
    _customTheme = _hardcodedThemes[_currentTheme];
    _themeData = _customTheme?.toThemeData();
  }
  
  // Apply a hardcoded theme
  Future<void> applyHardcodedTheme(ThemeType themeType) async {
    try {
      if (_hardcodedThemes.containsKey(themeType)) {
        // Update preferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('theme', themeType.toString());
        
        // Update the theme state
        _currentTheme = themeType;
        _customTheme = _hardcodedThemes[themeType];
        _updateThemeData();
        
        // Notify listeners after a short delay
        await Future.delayed(const Duration(milliseconds: 50));
        notifyListeners();
      }
    } catch (e) {
      print('Error applying hardcoded theme: $e');
    }
  }

  // Get theme name for display
  String getThemeName(ThemeType type) {
    switch (type) {
      case ThemeType.spu1:
        return 'SPU Theme 1';
      case ThemeType.nwu1:
        return 'NWU Theme 1';
      case ThemeType.wsu1:
        return 'WSU Theme 1';
      case ThemeType.vut1:
        return 'VUT Theme 1';
      case ThemeType.dut1:
        return 'DUT Theme 1';
      case ThemeType.wits1:
        return 'WITS Theme 1';
      case ThemeType.cput1:
        return 'CPUT Theme 1';
      case ThemeType.cut1:
        return 'CUT Theme 1';
      case ThemeType.uct1:
        return 'UCT Theme 1';
      case ThemeType.up1:
        return 'UP Theme 1';
      case ThemeType.uj1:
        return 'UJ Theme 1';
      case ThemeType.ul1:
        return 'UL Theme 1';
      case ThemeType.ufs1:
        return 'UFS Theme 1';
      case ThemeType.uwc1:
        return 'UWC Theme 1';
    }
  }
  
  // Get default theme
  ThemeData _getDefaultTheme() {
    final defaultCustomTheme = _hardcodedThemes[ThemeType.spu1]!;
    return defaultCustomTheme.toThemeData();
  }

  // Static method to preload theme before app starts
  static Future<ThemeProvider> preloadTheme() async {
    final provider = ThemeProvider(loadSync: true);
    await provider._loadTheme();
    return provider;
  }
}
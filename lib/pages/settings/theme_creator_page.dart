import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/styles/app_theme.dart';
import 'package:the_meet_app/models/custom_theme.dart';

class ThemeCreatorPage extends StatefulWidget {
  const ThemeCreatorPage({super.key});

  @override
  State<ThemeCreatorPage> createState() => _ThemeCreatorPageState();
}

class _ThemeCreatorPageState extends State<ThemeCreatorPage> {
  final TextEditingController _themeNameController = TextEditingController();
  late Map<String, Map<String, Color>> _colorCategories;
  late Map<String, Map<String, List<Color>>> _gradients;
  bool _isNew = true;
  String? _selectedThemeName;

  @override
  void initState() {
    super.initState();
    _initializeColorCategories();
    _initializeGradients();
    
    // Need to use addPostFrameCallback because we can't call Provider in initState directly
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCurrentTheme();
    });
  }

  // Load the current theme settings if a custom theme is active
  void _loadCurrentTheme() {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final currentTheme = themeProvider.currentCustomTheme;
    
    if (currentTheme != null) {
      setState(() {
        _selectedThemeName = currentTheme.name;
        _isNew = false;
        _themeNameController.text = currentTheme.name;
        _colorCategories = currentTheme.colorCategories;
        _gradients = currentTheme.gradients;
      });
    }
  }

  void _initializeColorCategories() {
    _colorCategories = {
      'Primary Colors': {
        'Primary Color': AppTheme.primaryColor,
        'Primary Light': AppTheme.primaryLight,
        'Primary Dark': AppTheme.primaryDark,
        'Accent Color': AppTheme.accentColor,
      },
      'Background Colors': {
        'Background': AppTheme.backgroundColor,
        'Surface': AppTheme.surfaceColor,
        'Secondary Background': AppTheme.secondaryBackground,
        'Scaffold Background': AppTheme.scaffoldBackground,
      },
      'Text Colors': {
        'Text Primary': AppTheme.textPrimary,
        'Text Secondary': AppTheme.textSecondary,
        'Text Light': AppTheme.textLight,
        'Text Disabled': AppTheme.textDisabled,
      },
      'Interactive Elements': {
        'Button Primary': AppTheme.buttonPrimary,
        'Button Secondary': AppTheme.buttonSecondary,
        'Link Color': AppTheme.linkColor,
        'Selection Color': AppTheme.selectionColor,
      },
      'Status Colors': {
        'Success': AppTheme.success,
        'Error': AppTheme.error,
        'Warning': AppTheme.warning,
        'Info': AppTheme.info,
      },
      'UI Elements': {
        'Divider': AppTheme.dividerColor,
        'Border': AppTheme.borderColor,
        'Shadow': Colors.black.withOpacity(0.1),
        'Icon Primary': AppTheme.iconPrimary,
        'Icon Secondary': AppTheme.iconSecondary,
      },
      'Meet Types': {
        'Coffee Meet': AppTheme.meetTypeCoffee,
        'Study Meet': AppTheme.meetTypeStudy,
        'Meal Meet': AppTheme.meetTypeMeal,
        'Activity Meet': AppTheme.meetTypeActivity,
      },
      'Form Colors': {
        'Input Background': AppTheme.inputBackground,
        'Input Border': AppTheme.inputBorder,
        'Input Focused': AppTheme.inputFocused,
        'Placeholder Text': AppTheme.placeholderText,
      },
    };
  }

  void _initializeGradients() {
    _gradients = {
      'Cards': {
        'Home Card': [const Color(0xFF667eea), const Color(0xFF764ba2)],
        'Meet Card': [const Color(0xFF6B8DD6), const Color(0xFF8E37D7)],
      },
    };
  }

  void _showColorPicker(String category, String colorName) {
    final currentColor = _colorCategories[category]![colorName]!;
    final TextEditingController hexController = TextEditingController(
      text: _colorToHex(currentColor),
    );
    Color pickerColor = currentColor;
    Color tempSelectedColor = currentColor; // Store the selected color temporarily
    String? errorText;

    showDialog<void>(
      context: context,
      barrierDismissible: false, // Prevent dismissing by tapping outside
      builder: (BuildContext context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('Pick color for $colorName'),
          content: SingleChildScrollView(
            child: _buildColorPickerContent(
              pickerColor,
              (color) {
                setState(() {
                  pickerColor = color;
                  tempSelectedColor = color;
                  hexController.text = _colorToHex(color);
                  errorText = null;
                });
              },
              hexController,
              errorText,
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(context).pop();
                // Reset to original color after dialog closes
                Future.microtask(() {
                  if (mounted) {
                    this.setState(() {
                      _colorCategories[category]![colorName] = currentColor;
                    });
                  }
                });
              },
            ),
            TextButton(
              child: const Text('OK'),
              onPressed: () {
                Navigator.of(context).pop();
                // Apply selected color after dialog closes
                Future.microtask(() {
                  if (mounted) {
                    this.setState(() {
                      _colorCategories[category]![colorName] = tempSelectedColor;
                    });
                  }
                });
              },
            ),
          ],
        ),
      ),
    ).then((_) => hexController.dispose());
  }

  void _showGradientPicker(String category, String gradientName) {
    final currentGradient = _gradients[category]?[gradientName] ?? [Colors.blue, Colors.purple];
    // Create a copy of the current gradient for temporary edits
    List<Color> editingGradient = List.from(currentGradient);
    // Keep a backup of the original gradient
    final List<Color> originalGradient = List.from(currentGradient);

    void showColorPickerDialog(int index) {
      final currentColor = editingGradient[index];
      final TextEditingController hexController = TextEditingController(
        text: _colorToHex(currentColor),
      );
      Color pickerColor = currentColor;
      String? errorText;

      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text('Pick Color ${index + 1}'),
            content: SingleChildScrollView(
              child: _buildColorPickerContent(
                pickerColor,
                (color) {
                  setDialogState(() {
                    pickerColor = color;
                    editingGradient[index] = color;
                    hexController.text = _colorToHex(color);
                    errorText = null;
                  });
                },
                hexController,
                errorText,
              ),
            ),
            actions: <Widget>[
              TextButton(
                child: const Text('OK'),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ).then((_) => hexController.dispose());
    }

    showDialog<void>(
      context: context,
      builder: (BuildContext context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: Text('Edit gradient for $gradientName'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < editingGradient.length; i++) ...[
                  ListTile(
                    title: Text('Color ${i + 1}'),
                    trailing: _buildColorDisplay(
                      editingGradient[i],
                      () => showColorPickerDialog(i),
                    ),
                    subtitle: Text('#${_colorToHex(editingGradient[i], includeAlpha: false)}',
                        style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                  ),
                  if (i < editingGradient.length - 1) const Divider(),
                ],
                const SizedBox(height: 16),
                // Preview
                _buildGradientPreview(editingGradient),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Add Color'),
              onPressed: () {
                setStateDialog(() {
                  editingGradient.add(Colors.purple);
                });
              },
            ),
            if (editingGradient.length > 2)
              TextButton.icon(
                icon: const Icon(Icons.remove),
                label: const Text('Remove Color'),
                onPressed: () {
                  setStateDialog(() {
                    editingGradient.removeLast();
                  });
                },
              ),
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(context).pop();
                // Restore original gradient
                Future.microtask(() {
                  if (mounted) {
                    setState(() {
                      _gradients[category]?[gradientName] = List.from(originalGradient);
                    });
                  }
                });
              },
            ),
            TextButton(
              child: const Text('OK'),
              onPressed: () {
                Navigator.of(context).pop();
                // Apply edited gradient after dialog closes
                Future.microtask(() {
                  if (mounted) {
                    setState(() {
                      _gradients[category]?[gradientName] = List.from(editingGradient);
                    });
                  }
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  // Helper method to create a gradient preview
  Widget _buildGradientPreview(List<Color> colors) {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
    );
  }

  // Helper method to create a color display
  Widget _buildColorDisplay(Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Theme Creator'),
        elevation: 0,
        actions: [
          // Save without applying
          Tooltip(
            message: 'Save without applying',
            child: TextButton.icon(
              icon: const Icon(Icons.save_outlined),
              label: const Text('Save'),
              onPressed: _saveThemeOnly,
            ),
          ),
          const SizedBox(width: 8),
          // Save and apply
          Tooltip(
            message: 'Save and apply theme',
            child: ElevatedButton.icon(
              icon: const Icon(Icons.save),
              label: const Text('Save & Apply'),
              onPressed: _saveTheme,
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  spreadRadius: 1,
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Theme Settings', 
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7)
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _themeNameController,
                        decoration: InputDecoration(
                          labelText: 'Theme Name',
                          hintText: 'Enter a name for your theme',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          filled: true,
                          fillColor: theme.colorScheme.surface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: theme.colorScheme.primary.withOpacity(0.5)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButton<String>(
                        value: _isNew ? null : _selectedThemeName,
                        hint: const Text('  Load Theme  '),
                        underline: Container(),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        items: [
                          const DropdownMenuItem(
                            value: 'default',
                            child: Text('Default Light'),
                          ),
                          ...Provider.of<ThemeProvider>(context)
                              .savedThemes
                              .map((name) => DropdownMenuItem(
                                    value: name,
                                    child: Text(name),
                                  ))
                              .toList(),
                        ],
                        onChanged: _loadTheme,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              children: [
                // Color Categories Section
                Container(
                  margin: const EdgeInsets.only(top: 8, bottom: 16),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: theme.colorScheme.primary.withOpacity(0.2), width: 1),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.palette, color: theme.colorScheme.primary),
                      const SizedBox(width: 8),
                      Text(
                        'Colors',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                ...List.generate(_colorCategories.length, (categoryIndex) {
                  final category = _colorCategories.keys.elementAt(categoryIndex);
                  final colors = _colorCategories[category]!;
                  
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(color: theme.colorScheme.outline.withOpacity(0.3)),
                    ),
                    child: ExpansionTile(
                      title: Text(
                        category,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      backgroundColor: theme.colorScheme.surface,
                      collapsedBackgroundColor: theme.colorScheme.surface,
                      initiallyExpanded: categoryIndex == 0, // Open the first category by default
                      children: colors.entries.map((entry) {
                        return ListTile(
                          title: Text(entry.key),
                          subtitle: Text('#${_colorToHex(entry.value, includeAlpha: false)}', 
                              style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                          trailing: _buildColorDisplay(entry.value, () => _showColorPicker(category, entry.key)),
                        );
                      }).toList(),
                    ),
                  );
                }),

                // Gradients Section
                Container(
                  margin: const EdgeInsets.only(top: 24, bottom: 16),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: theme.colorScheme.primary.withOpacity(0.2), width: 1),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.gradient, color: theme.colorScheme.primary),
                      const SizedBox(width: 8),
                      Text(
                        'Gradients',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                ...List.generate(_gradients.length, (categoryIndex) {
                  final category = _gradients.keys.elementAt(categoryIndex);
                  final gradients = _gradients[category]!;
                  
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(color: theme.colorScheme.outline.withOpacity(0.3)),
                    ),
                    child: ExpansionTile(
                      title: Text(
                        category,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      backgroundColor: theme.colorScheme.surface,
                      collapsedBackgroundColor: theme.colorScheme.surface,
                      initiallyExpanded: true, // Open gradient category by default
                      children: gradients.entries.map((entry) {
                        return ListTile(
                          title: Text(entry.key),
                          subtitle: Text('${entry.value.length} colors', 
                              style: const TextStyle(fontSize: 12)),
                          trailing: SizedBox(
                            width: 80,
                            child: InkWell(
                              onTap: () => _showGradientPicker(category, entry.key),
                              child: _buildGradientPreview(entry.value),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _saveTheme() async {
    if (_themeNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a theme name')),
      );
      return;
    }

    final theme = CustomTheme(
      name: _themeNameController.text,
      colorCategories: _colorCategories,
      gradients: _gradients,
    );

    try {
      // Save and apply theme with proper error handling
      final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
      await themeProvider.saveCustomTheme(theme);
      
      // Pop the page before applying the theme to avoid state conflicts
      if (mounted) {
        Navigator.pop(context);
        
        // Show a loading indicator while applying theme
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Applying theme...'), duration: Duration(seconds: 1)),
        );
        
        // Small delay to ensure navigation is complete before theme change
        await Future.delayed(const Duration(milliseconds: 300));
        
        // Apply theme after navigation completes
        await themeProvider.applyCustomTheme(theme.name);
        
        // Notify success after theme is applied
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Theme saved and applied')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving theme: $e')),
        );
      }
    }
  }
  // Save theme without applying it
  void _saveThemeOnly() async {
    if (_themeNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a theme name')),
      );
      return;
    }

    final theme = CustomTheme(
      name: _themeNameController.text,
      colorCategories: _colorCategories,
      gradients: _gradients,
    );

    try {
      final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
      await themeProvider.saveCustomTheme(theme);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Theme saved (not applied)')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving theme: $e')),
        );
      }
    }
  }

  void _loadTheme(String? themeName) async {
    if (themeName == null) return;

    setState(() {
      _selectedThemeName = themeName;
      _isNew = false;
      _themeNameController.text = themeName;
    });
    
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    
    if (themeName == 'default') {
      setState(() {
        _initializeColorCategories();
        _initializeGradients();
      });
      // Apply the default light theme
      await themeProvider.applyLightTheme();
    } else {
      final theme = themeProvider.getCustomTheme(themeName);
      if (theme != null) {
        setState(() {
          _colorCategories = theme.colorCategories;
          _gradients = theme.gradients;
        });
        
        // Preview the theme immediately
        await themeProvider.applyCustomTheme(themeName);
        
        // Show feedback to the user
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Theme applied')),
          );
        }
      }
    }
  }

  // Helper method to convert color to hex string
  String _colorToHex(Color color, {bool includeAlpha = true}) {
    if (includeAlpha) {
      return color.value.toRadixString(16).toUpperCase().padLeft(8, '0');
    } else {
      return color.value.toRadixString(16).toUpperCase().padLeft(8, '0').substring(2);
    }
  }

  // Helper method to parse hex string to color
  Color? _tryParseHexColor(String hex) {
    try {
      if (hex.length == 6) {
        // Handle 6-digit hex (RRGGBB)
        return Color(int.parse('0xFF$hex'));
      } else if (hex.length == 8) {
        // Handle 8-digit hex (AARRGGBB)
        return Color(int.parse('0x$hex'));
      }
    } catch (e) {
      // Invalid hex format
    }
    return null;
  }



  @override
  void dispose() {
    _themeNameController.dispose();
    super.dispose();
  }

  // Helper method to create a color picker dialog
  Widget _buildColorPickerContent(
    Color pickerColor, 
    Function(Color) onColorChanged,
    TextEditingController hexController,
    String? errorText,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Hex Input Field
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Row(
            children: [
              const Text('Hex: #'),
              Expanded(
                child: Builder(
                  builder: (context) {
                    return TextField(
                      controller: hexController,
                      decoration: InputDecoration(
                        hintText: 'RRGGBB or AARRGGBB',
                        isDense: true,
                        errorText: errorText,
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.copy),
                          tooltip: 'Copy hex value',
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: hexController.text));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Hex value copied to clipboard')),
                              );
                            }
                          },
                        ),
                        helperText: 'Format: RRGGBB (opaque) or AARRGGBB (with alpha)',
                      ),
                      style: const TextStyle(fontFamily: 'monospace'),
                      maxLength: 8,
                      onChanged: (value) {
                        // Validate hex format
                        String? error;
                        if (value.length != 6 && value.length != 8) {
                          error = 'Invalid hex format';
                        } else {
                          try {
                            int.parse(value, radix: 16);
                            error = null;
                          } catch (e) {
                            error = 'Invalid hex characters';
                          }
                        }
                        
                        // Only update color if valid hex
                        if (error == null) {
                          final color = _tryParseHexColor(value);
                          if (color != null) {
                            onColorChanged(color);
                          }
                        }
                      },
                    );
                  }
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Color Picker
        ColorPicker(
          pickerColor: pickerColor,
          onColorChanged: onColorChanged,
          pickerAreaHeightPercent: 0.8,
          enableAlpha: true,
          hexInputBar: false,
          displayThumbColor: true,
          portraitOnly: true,
        ),
      ],
    );
  }
}

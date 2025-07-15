import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/safe_button_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/safe_module_widgets/timed_animation.dart';

class ModuleSetupScreen extends StatefulWidget {
  const ModuleSetupScreen({super.key});

  @override
  State<ModuleSetupScreen> createState() => _ModuleSetupScreenState();
}

class _ModuleSetupScreenState extends State<ModuleSetupScreen> {
  // Helper method to get gradient from theme provider
  LinearGradient _getGradientFromTheme(BuildContext context, bool isRecording) {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final customTheme = themeProvider.currentCustomTheme;
    
    // Get theme gradient colors or use fallback colors
    List<Color> gradientColors;
    
    if (customTheme?.gradients != null && 
        customTheme!.gradients['Cards'] != null && 
        customTheme.gradients['Cards']!['Home Card'] != null) {
      // Use theme gradient
      gradientColors = List<Color>.from(customTheme.gradients['Cards']!['Home Card']!);
    } else {
      // Fallback gradient
      gradientColors = [const Color(0xFF667eea), const Color(0xFF764ba2)];
    }
    
    // If recording, replace the second color with orange
    if (isRecording && gradientColors.length > 1) {
      gradientColors[1] = Colors.orange;
    }
    
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: gradientColors,
    );
  }
  
  // Helper method to get shadow color from theme
  Color _getShadowColor(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final customTheme = themeProvider.currentCustomTheme;
    
    // Get primary color from theme or use fallback
    Color primaryColor;
    
    if (customTheme?.colorCategories != null && 
        customTheme!.colorCategories['Primary Colors'] != null && 
        customTheme.colorCategories['Primary Colors']!['Primary Color'] != null) {
      primaryColor = customTheme.colorCategories['Primary Colors']!['Primary Color']!;
    } else {
      primaryColor = Theme.of(context).primaryColor;
    }
    
    return primaryColor.withOpacity(0.3);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SafeButtonProvider>(
      builder: (context, provider, child) {
        final buttonCount = provider.safeButtons.length;
        final canAddMore = buttonCount < 3;  // Limit to 3 buttons
        
        return Stack(
          children: [
            // Background animation
            Positioned.fill(
              child: TimedAnimation(
                isActive: provider.isRecordingButton,
                onTimerComplete: () {
                  // Stop recording when timer completes
                  if (provider.isRecordingButton) {
                    provider.stopRecording();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Recording timed out'),
                        backgroundColor: Colors.orange,
                      ),
                    );
                  }
                },
              ),
            ),
            
            if (canAddMore)
              Positioned.fill(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Fixed position text
                    Positioned(
                      top: MediaQuery.of(context).size.height * 0.2,
                      left: 20,
                      right: 20,
                      child: Column(
                        children: [
                          Text(
                            provider.isRecordingButton
                                ? 'Waiting for button press'
                                : 'Add a New Button',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[800],
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            provider.isRecordingButton
                                ? 'Press Volume Up/Down or connected Bluetooth buttons'
                                : 'Press the button below to start recording',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    
                    // Fixed position button
                    Positioned(
                      top: MediaQuery.of(context).size.height * 0.38,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: _getGradientFromTheme(context, provider.isRecordingButton),
                          boxShadow: [
                            BoxShadow(
                              color: _getShadowColor(context),
                              blurRadius: 15,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: provider.isRecordingButton
                                ? null
                                : () async {
                                    setState(() {});
                                    await _startButtonSetup(provider);
                                  },
                            borderRadius: BorderRadius.circular(60),
                            child: Center(
                              child: Icon(
                                provider.isRecordingButton 
                                    ? Icons.motion_photos_on
                                    : Icons.add,
                                size: 48,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    
                    // Quick setup options at fixed position
                    if (provider.isRecordingButton)
                      Positioned(
                        top: MediaQuery.of(context).size.height * 0.6,
                        left: 16,
                        right: 16,
                        child: Card(
                          color: Colors.blue.shade50,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.speed,
                                      size: 20,
                                      color: Colors.blue.shade700,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Quick Setup',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.blue.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Can\'t press the physical button? Use these options:',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.blue.shade600,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () => _forceCompleteRecording(provider, "volume_up", "volume"),
                                        icon: const Icon(Icons.volume_up, size: 18),
                                        label: const Text("Volume Up"),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.blue.shade600,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(vertical: 12),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () => _forceCompleteRecording(provider, "volume_down", "volume"),
                                        icon: const Icon(Icons.volume_down, size: 18),
                                        label: const Text("Volume Down"),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.blue.shade600,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(vertical: 12),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              )
            else
              Positioned(
                top: MediaQuery.of(context).size.height * 0.3,
                left: 16,
                right: 16,
                child: Card(
                  color: Colors.green.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: Colors.green.shade700,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'All buttons configured!',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.green.shade700,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'You can manage your buttons using the icons above.',
                                style: TextStyle(
                                  color: Colors.green.shade600,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _startButtonSetup(SafeButtonProvider provider) async {
    try {
      await provider.startRecording('Detecting...');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to start recording: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _forceCompleteRecording(SafeButtonProvider provider, String action, String type) {
    if (!provider.isRecordingButton || provider.recordingName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Not currently recording a button'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    try {
      provider.simulateButtonPress(action, type);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Simulated $action button press'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to simulate button press: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
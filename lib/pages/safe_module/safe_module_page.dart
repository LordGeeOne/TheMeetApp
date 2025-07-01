import 'package:flutter/material.dart';
import '../../screens/safe_module_screens/module_setup_screen.dart';
import '../../widgets/navigation/consistent_app_bar.dart';
import '../../widgets/safe_module_widgets/button_manager_widget.dart';

class SafeModuleScreen extends StatelessWidget {
  const SafeModuleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ConsistentAppBar(
        title: 'Safe Module',
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () => _showHelp(context),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Main Content
          const Positioned.fill(
            child: ModuleSetupScreen(),
          ),
          
          // Button Manager Card overlaid at the top
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: ButtonManagerWidget(),
            ),
          ),
        ],
      ),
    );
  }

  void _showHelp(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Safe Module Help'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'What are Safe Buttons?',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Safe buttons are physical buttons (like Volume Up/Down) that can silently trigger emergency alerts during SafeWalk meetings.',
              ),
              SizedBox(height: 16),
              Text(
                'Managing Your Buttons',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 8),
              Text(
                '• You can set up to 3 safe buttons\n'
                '• Active buttons show as purple circles\n'
                '• Recently triggered buttons show as orange\n'
                '• Use the edit (✏️) icon to rename buttons\n'
                '• Use the delete (🗑️) icon to remove buttons',
              ),
              SizedBox(height: 16),
              Text(
                'Setting Up a Button',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 8),
              Text(
                '1. Tap the large purple button to start recording\n'
                '2. Press any physical button on your device\n'
                '3. The button will be saved automatically\n\n'
                'Can\'t press a button? Use the Quick Setup options that appear during recording.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}
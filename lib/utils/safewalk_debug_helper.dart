import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/safe_button_provider.dart';

/// Debug helper for testing and monitoring SafeWalk functionality
class SafeWalkDebugHelper {
  static void showDebugInfo(BuildContext context) {
    // Stub: SafeWalk debug information
    final safeButtonProvider = Provider.of<SafeButtonProvider>(context, listen: false);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('🔍 SafeWalk Debug Info (Stubbed)'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildSection('Monitor Status', [
                'Monitoring Active: ❌ (Stubbed)',
                'Active Meets: 0',
                'Last Update: N/A',
              ]),
              const SizedBox(height: 16),
              _buildSection('Safe Buttons', [
                'Registered Buttons: ${safeButtonProvider.safeButtons.length}',
                ...safeButtonProvider.safeButtons.map((button) => 
                  '${button.name} (Ready - Stubbed)'
                ),
              ]),
              const SizedBox(height: 16),
              _buildSection('System Info', [
                'Debug Mode: ${const bool.fromEnvironment('dart.vm.product') ? '❌' : '✅'}',
                'Platform: ${Theme.of(context).platform}',
              ]),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  static Widget _buildSection(String title, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        ...items.map((item) => Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 4),
          child: Text('• $item'),
        )),
      ],
    );
  }

  /// Create a floating action button for easy debug access
  static Widget createDebugFAB(BuildContext context) {
    return FloatingActionButton.small(
      onPressed: () => showDebugInfo(context),
      backgroundColor: Colors.orange,
      child: const Icon(Icons.bug_report, color: Colors.white),
    );
  }
}

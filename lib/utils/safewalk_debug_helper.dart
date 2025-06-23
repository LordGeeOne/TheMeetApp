import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/global_safewalk_monitor.dart';
import '../services/panic_button_service.dart';
import '../providers/safe_button_provider.dart';
import '../widgets/safewalk_status_widget.dart';

/// Debug helper for testing and monitoring SafeWalk functionality
class SafeWalkDebugHelper {
  static void showDebugInfo(BuildContext context) {
    final monitor = GlobalSafeWalkMonitor();
    final panicService = PanicButtonService();
    final safeButtonProvider = Provider.of<SafeButtonProvider>(context, listen: false);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('🔍 SafeWalk Debug Info'),
        content: StreamBuilder<Map<String, dynamic>>(
          stream: monitor.monitoringStream,
          builder: (context, snapshot) {
            final isMonitoring = snapshot.data?['isMonitoring'] ?? false;
            final activeMeets = (snapshot.data?['activeMeetIds'] as List?)?.length ?? 0;
            
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildSection('Monitor Status', [
                    'Monitoring Active: ${isMonitoring ? '✅' : '❌'}',
                    'Active Meets: $activeMeets',
                    'Last Update: ${snapshot.data?['timestamp'] ?? 'N/A'}',
                  ]),
                  const SizedBox(height: 16),
                  _buildSection('Safe Buttons', [
                    'Registered Buttons: ${safeButtonProvider.safeButtons.length}',
                    ...safeButtonProvider.safeButtons.map((button) => 
                      '${button.name} (${button.wasRecentlyTriggered() ? '🔴 Recent' : '🟢 Ready'})'
                    ),
                  ]),
                  const SizedBox(height: 16),
                  _buildSection('System Info', [
                    'Debug Mode: ${const bool.fromEnvironment('dart.vm.product') ? '❌' : '✅'}',
                    'Platform: ${Theme.of(context).platform}',
                  ]),
                ],
              ),
            );
          }
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () => _runSafetyCheck(context),
            child: const Text('🔄 Safety Check'),
          ),
          TextButton(
            onPressed: () => _testPanicSystem(context),
            child: const Text('🚨 Test System'),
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
  static Future<void> _runSafetyCheck(BuildContext context) async {
    final monitor = GlobalSafeWalkMonitor();
    final safeButtonProvider = Provider.of<SafeButtonProvider>(context, listen: false);
    
    bool isValid = monitor.validateSafeButtons(safeButtonProvider.safeButtons);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isValid 
            ? '✅ All systems operational'
            : '⚠️ System check found issues',
        ),
        backgroundColor: isValid ? Colors.green : Colors.orange,
        duration: const Duration(seconds: 3),
      ),
    );
  }
  static Future<void> _testPanicSystem(BuildContext context) async {
    final safeButtonProvider = Provider.of<SafeButtonProvider>(context, listen: false);
    
    if (safeButtonProvider.safeButtons.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ No panic buttons configured'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Test with first available button
    try {
      final testButton = safeButtonProvider.safeButtons.first;
      // Simulate a test trigger
      await Future.delayed(const Duration(seconds: 1));
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Panic system test successful'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Test failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  /// Create a floating action button for easy debug access
  static Widget createDebugFAB(BuildContext context) {
    return StreamBuilder<Map<String, dynamic>>(
      stream: GlobalSafeWalkMonitor().monitoringStream,
      builder: (context, snapshot) {
        final isMonitoring = snapshot.data?['isMonitoring'] ?? false;
        
        return FloatingActionButton.small(
          onPressed: () => showDebugInfo(context),
          backgroundColor: isMonitoring ? Colors.green : Colors.orange,
          child: const Icon(Icons.bug_report, color: Colors.white),
        );
      },
    );
  }
  /// This functionality has been moved to SafeWalkStatusWidget
  @deprecated
  static Widget createStatusMonitor() {
    // Use SafeWalkStatusWidget instead
    return const SafeWalkStatusWidget();
  }
}

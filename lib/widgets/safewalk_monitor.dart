import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/meet.dart';
import '../providers/safe_button_provider.dart';
import '../providers/safewalk_provider.dart';
import 'safewalk_status_widget.dart';

class SafeWalkMonitor extends StatefulWidget {
  final Meet meet;
  final Widget child;

  const SafeWalkMonitor({
    super.key,
    required this.meet,
    required this.child,
  });

  @override
  State<SafeWalkMonitor> createState() => _SafeWalkMonitorState();
}

class _SafeWalkMonitorState extends State<SafeWalkMonitor> {
  // Stub: GlobalSafeWalkMonitor is replaced with a placeholder
  // final _monitor = GlobalSafeWalkMonitor();
  bool _hasStartedMonitoring = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndStartMonitoring();
    });
  }

  @override
  void didUpdateWidget(SafeWalkMonitor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.meet.id != widget.meet.id) {
      _checkAndStartMonitoring();
    }
  }

  void _checkAndStartMonitoring() {
    if (_isSafeWalkMeet() && !_hasStartedMonitoring) {
      _startMonitoring();
    }
  }

  bool _isSafeWalkMeet() {
    return widget.meet.type.toLowerCase() == 'safewalk';
  }

  void _startMonitoring() {
    final safeButtonProvider = Provider.of<SafeButtonProvider>(context, listen: false);
    final safewalkProvider = Provider.of<SafewalkProvider>(context, listen: false);

    // Check if user has registered safe buttons
    if (safeButtonProvider.safeButtons.isEmpty) {
      _showNoButtonsWarning();
      return;
    }

    // Stub: Validate buttons
    // if (!_monitor.validateSafeButtons(safeButtonProvider.safeButtons)) {
    //   _showInvalidButtonsWarning();
    //   return;
    // }
    print('Button validation (stubbed)');

    // Stub: Start monitoring
    // _monitor.startMonitoring(widget.meet);
    print('Started monitoring for meet: ${widget.meet.title} (stubbed)');
    _hasStartedMonitoring = true;
    
    // Set safewalk as active
    safewalkProvider.setActive(true);
    
    debugPrint('SafeWalkMonitor: Started monitoring for meet: ${widget.meet.title}');
  }

  void _showNoButtonsWarning() {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'No panic buttons registered. Go to Settings > Safe Module to set up panic buttons.',
          ),
          backgroundColor: Colors.orange,
          action: SnackBarAction(
            label: 'Setup',
            textColor: Colors.white,
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  @override
  void dispose() {
    if (_hasStartedMonitoring) {
      // Stub: Stop monitoring
      // _monitor.stopMonitoring(widget.meet.id);
      print('Stopped monitoring for meet: ${widget.meet.id} (stubbed)');
      
      // Set safewalk as inactive
      final safewalkProvider = Provider.of<SafewalkProvider>(context, listen: false);
      safewalkProvider.setActive(false);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isSafeWalkMeet()) {
      return widget.child;
    }

    return Stack(
      children: [
        widget.child,
        const Positioned(
          top: 8,
          right: 8,
          child: SafeWalkStatusWidget(mini: true),
        ),
      ],
    );
  }
}

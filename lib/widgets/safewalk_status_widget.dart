import 'package:flutter/material.dart';
import 'dart:async';

class SafeWalkStatusWidget extends StatefulWidget {
  final bool mini;
  
  const SafeWalkStatusWidget({
    super.key,
    this.mini = false,
  });

  @override
  State<SafeWalkStatusWidget> createState() => _SafeWalkStatusWidgetState();
}

class _SafeWalkStatusWidgetState extends State<SafeWalkStatusWidget> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  Timer? _alertTimer;
  Timer? _timeRemainingTimer;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _animationController.repeat(reverse: true);
      // Update time remaining every minute
    _timeRemainingTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      setState(() {}); // Just trigger a rebuild to update time remaining
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _alertTimer?.cancel();
    _timeRemainingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Stub: StreamBuilder for SafeWalk monitoring
    // return StreamBuilder<Map<String, dynamic>>(
    //   stream: GlobalSafeWalkMonitor().monitoringStream,
    //   builder: (context, snapshot) {
        // Stub: Show minimal status widget
        return Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.grey.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'SafeWalk: Inactive (Stubbed)',
            style: TextStyle(fontSize: 12),
          ),
        );
    //   },
    // );
  }
}
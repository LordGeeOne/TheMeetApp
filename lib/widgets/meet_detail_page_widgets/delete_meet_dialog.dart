import 'package:flutter/material.dart';
import '../navigation/consistent_app_bar.dart';

class DeleteMeetDialog extends StatelessWidget {
  final String meetId;
  
  const DeleteMeetDialog({
    super.key,
    required this.meetId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const ConsistentAppBar(
        title: 'Delete Meet',
        actions: [],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              size: 64,
              color: Colors.red,
            ),
            const SizedBox(height: 16),
            const Text(
              'This will permanently delete this meet and remove it for all participants. '
              'This action cannot be undone.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const Spacer(),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete Meet'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}

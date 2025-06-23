import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/alert.dart';
import '../services/alert_service.dart';

/// A widget that displays alert history for a specific meet
class AlertHistoryWidget extends StatefulWidget {
  final String meetId;
  
  const AlertHistoryWidget({
    super.key,
    required this.meetId,
  });

  @override
  State<AlertHistoryWidget> createState() => _AlertHistoryWidgetState();
}

class _AlertHistoryWidgetState extends State<AlertHistoryWidget> {
  final AlertService _alertService = AlertService();
  bool _isLoading = true;
  List<Alert> _alerts = [];
  
  @override
  void initState() {
    super.initState();
    _loadAlerts();
  }
  
  Future<void> _loadAlerts() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final alerts = await _alertService.getAlertsForMeet(widget.meetId);
      setState(() {
        _alerts = alerts;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading alerts: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Alert History',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadAlerts,
                tooltip: 'Refresh alert history',
              ),
            ],
          ),
        ),
        
        if (_isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_alerts.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'No alerts have been triggered for this SafeWalk.',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
            ),
          )
        else
          Expanded(
            child: ListView.builder(
              itemCount: _alerts.length,
              itemBuilder: (context, index) {
                final alert = _alerts[index];
                return _buildAlertItem(alert);
              },
            ),
          ),
      ],
    );
  }
  
  Widget _buildAlertItem(Alert alert) {
    final formatter = DateFormat('MMM d, yyyy h:mm a');
    final formattedTime = formatter.format(alert.timestamp);
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: ListTile(
        leading: Icon(
          alert.resolved ? Icons.check_circle : Icons.warning,
          color: alert.resolved ? Colors.green : Colors.red,
          size: 32,
        ),
        title: Text(
          alert.buttonName,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Triggered at: $formattedTime'),
            if (alert.resolved && alert.resolvedAt != null)
              Text(
                'Resolved: ${DateFormat('MMM d, h:mm a').format(alert.resolvedAt!)}',
                style: const TextStyle(color: Colors.green),
              ),
          ],
        ),
        trailing: alert.resolved
          ? const Icon(Icons.done, color: Colors.green)
          : ElevatedButton(
              onPressed: () => _resolveAlert(alert),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[100],
                foregroundColor: Colors.red[900],
              ),
              child: const Text('Resolve'),
            ),
      ),
    );
  }
  
  Future<void> _resolveAlert(Alert alert) async {
    try {
      final success = await _alertService.resolveAlert(
        alert.id,
        'current_user_id', // In a real app, use the actual current user ID
      );
      
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Alert marked as resolved')),
        );
        _loadAlerts(); // Refresh the list
      }
    } catch (e) {
      debugPrint('Error resolving alert: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to resolve alert')),
        );
      }
    }
  }
}

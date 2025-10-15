import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:the_meet_app/providers/theme_provider.dart';
import 'package:the_meet_app/providers/patrol_officer_provider.dart';
import 'package:the_meet_app/models/meet.dart';

class IncidentReportsScreen extends StatefulWidget {
  const IncidentReportsScreen({super.key});

  @override
  State<IncidentReportsScreen> createState() => IncidentReportsScreenState();
}

class IncidentReportsScreenState extends State<IncidentReportsScreen>
    with SingleTickerProviderStateMixin {
  bool _searchVisible = false;
  final double _artCardCollapseValue = 0.0;
  late AnimationController _artCardCollapseController;

  // Expose these properties for the main navigation bar
  bool get searchVisible => _searchVisible;
  double get artCardCollapseValue => _artCardCollapseValue;
  AnimationController get artCardCollapseController =>
      _artCardCollapseController;

  @override
  void initState() {
    super.initState();
    _artCardCollapseController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _loadIncidentData();
  }

  Future<void> _loadIncidentData() async {
    final provider = Provider.of<PatrolOfficerProvider>(context, listen: false);
    await provider.loadIncidentReports();
  }

  @override
  void dispose() {
    _artCardCollapseController.dispose();
    super.dispose();
  }

  void toggleSearchVisibility() {
    setState(() {
      _searchVisible = !_searchVisible;
    });
  }

  void refreshMessages() {
    // TODO: Implement refresh logic for incident reports
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Refreshing incident reports...'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final customTheme = themeProvider.currentCustomTheme;

    return Scaffold(
      backgroundColor: customTheme?.colorCategories['Background Colors']
              ?['Scaffold Background'] ??
          const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Incident Reports'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: refreshMessages,
          ),
        ],
      ),
      body: Consumer<PatrolOfficerProvider>(
        builder: (context, patrolProvider, child) {
          if (patrolProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final incidents = patrolProvider.incidentReports;
          final emergencyAlerts = patrolProvider.emergencyAlerts;

          return RefreshIndicator(
            onRefresh: () async {
              await patrolProvider.loadIncidentReports();
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Header
                Row(
                  children: [
                    Icon(
                      Icons.report_problem,
                      size: 28,
                      color: Colors.red[700],
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Incident Reports',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: incidents.isEmpty ? Colors.green : Colors.red,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${incidents.length} Active',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Emergency Alerts Section
                if (emergencyAlerts.isNotEmpty) ...[
                  _buildSectionHeader('Emergency Alerts', Colors.red),
                  ...emergencyAlerts
                      .map((alert) => _buildEmergencyAlertCard(alert)),
                  const SizedBox(height: 24),
                ],

                // Incident Reports Section
                _buildSectionHeader('Emergency Meets', Colors.orange),
                if (incidents.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(32),
                    margin: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.green[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green[200]!),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 48,
                          color: Colors.green[600],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No Active Incidents',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.green[700],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'All systems normal. No emergency incidents reported.',
                          style: TextStyle(
                            color: Colors.green[600],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                else
                  ...incidents.map((incident) => _buildIncidentCard(incident)),

                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyAlertCard(Map<String, dynamic> alert) {
    final meetData = alert['meets'] as Map<String, dynamic>?;
    final userData = alert['user_details'] as Map<String, dynamic>?;
    final timestamp =
        DateTime.tryParse(alert['timestamp'] ?? '') ?? DateTime.now();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.red, width: 2),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.red[50]!,
              Colors.red[100]!,
            ],
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.emergency, color: Colors.red[700], size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    alert['alert_type']?.toString().toUpperCase() ??
                        'EMERGENCY',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.red[700],
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: alert['status'] == 'resolved'
                        ? Colors.green
                        : Colors.red,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    alert['status']?.toString().toUpperCase() ?? 'ACTIVE',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (meetData != null) ...[
              Text(
                'Meet: ${meetData['title'] ?? 'Unknown'}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                'Location: ${meetData['location'] ?? 'Unknown'}',
                style: TextStyle(color: Colors.grey[700]),
              ),
              const SizedBox(height: 8),
            ],
            if (userData != null) ...[
              Text(
                'Reporter: ${userData['display_name'] ?? 'Unknown'}',
                style: TextStyle(color: Colors.grey[700]),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              'Time: ${_formatDateTime(timestamp)}',
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
            if (alert['status'] != 'resolved') ...[
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => _resolveEmergencyAlert(alert['id']),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Mark Resolved'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildIncidentCard(Meet incident) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  incident.type == 'SafeWalk'
                      ? Icons.directions_walk
                      : Icons.group,
                  color: Colors.orange[700],
                  size: 24,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    incident.title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange[700],
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    incident.type,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (incident.description.isNotEmpty) ...[
              Text(
                incident.description,
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    incident.location,
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.people, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  '${incident.participantIds.length} participants',
                  style: TextStyle(color: Colors.grey[700]),
                ),
                const Spacer(),
                Text(
                  'Time: ${_formatDateTime(incident.time)}',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: () => _viewIncidentDetails(incident),
                  icon: const Icon(Icons.visibility),
                  label: const Text('View Details'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                if (incident.chatId.isNotEmpty)
                  ElevatedButton.icon(
                    onPressed: () => _viewChatMessages(incident.chatId),
                    icon: const Icon(Icons.chat),
                    label: const Text('View Chat'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _resolveEmergencyAlert(String alertId) async {
    try {
      final provider =
          Provider.of<PatrolOfficerProvider>(context, listen: false);
      final success =
          await provider.resolveEmergencyAlert(alertId, 'patrol_officer');

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Emergency alert resolved successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to resolve alert: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _viewIncidentDetails(Meet incident) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Incident Details: ${incident.title}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Type', incident.type),
              _buildDetailRow('Location', incident.location),
              _buildDetailRow('Time', _formatDateTime(incident.time)),
              _buildDetailRow(
                  'Participants', '${incident.participantIds.length}'),
              if (incident.description.isNotEmpty)
                _buildDetailRow('Description', incident.description),
              _buildDetailRow('Creator ID', incident.creatorId),
              _buildDetailRow('Meet ID', incident.id),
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

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  void _viewChatMessages(String chatId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Chat Messages'),
        content: const Text('Chat message viewer would be implemented here.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

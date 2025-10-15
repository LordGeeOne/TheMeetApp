class IncidentReport {
  final String id;
  final String incidentId; // e.g., 'INC-2024-001'
  final String title;
  final String description;
  final String location;
  final DateTime timestamp;
  final String priority; // 'critical', 'high', 'medium', 'low'
  final String status; // 'open', 'in_progress', 'closed'
  final String reportedBy;
  final String? assignedOfficerId;
  final DateTime createdAt;
  final Map<String, dynamic>? additionalData;

  IncidentReport({
    required this.id,
    required this.incidentId,
    required this.title,
    required this.description,
    required this.location,
    required this.timestamp,
    required this.priority,
    required this.status,
    required this.reportedBy,
    this.assignedOfficerId,
    required this.createdAt,
    this.additionalData,
  });

  factory IncidentReport.fromMap(Map<String, dynamic> data, String id) {
    return IncidentReport(
      id: id,
      incidentId: data['incident_id'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      location: data['location'] ?? '',
      timestamp: DateTime.tryParse(data['timestamp']?.toString() ?? '') ??
          DateTime.now(),
      priority: data['priority'] ?? 'medium',
      status: data['status'] ?? 'open',
      reportedBy: data['reported_by'] ?? '',
      assignedOfficerId: data['assigned_officer_id'],
      createdAt: DateTime.tryParse(data['created_at']?.toString() ?? '') ??
          DateTime.now(),
      additionalData: data['additional_data'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'incident_id': incidentId,
      'title': title,
      'description': description,
      'location': location,
      'timestamp': timestamp.toIso8601String(),
      'priority': priority,
      'status': status,
      'reported_by': reportedBy,
      'assigned_officer_id': assignedOfficerId,
      'created_at': createdAt.toIso8601String(),
      'additional_data': additionalData,
    };
  }

  // Helper method to get time ago string
  String getTimeAgo() {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} min ago';
    } else {
      return 'Just now';
    }
  }
}

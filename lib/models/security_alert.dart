class SecurityAlert {
  final String id;
  final String title;
  final String description;
  final String location;
  final DateTime timestamp;
  final String priority; // 'critical', 'high', 'medium', 'low'
  final String status; // 'active', 'acknowledged', 'resolved'
  final String type; // 'emergency', 'safewalk', 'incident', 'system'
  final String? assignedOfficerId;
  final Map<String, dynamic>? additionalData;

  SecurityAlert({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.timestamp,
    required this.priority,
    required this.status,
    required this.type,
    this.assignedOfficerId,
    this.additionalData,
  });

  factory SecurityAlert.fromMap(Map<String, dynamic> data, String id) {
    return SecurityAlert(
      id: id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      location: data['location'] ?? '',
      timestamp: DateTime.tryParse(data['timestamp']?.toString() ?? '') ??
          DateTime.now(),
      priority: data['priority'] ?? 'medium',
      status: data['status'] ?? 'active',
      type: data['type'] ?? 'incident',
      assignedOfficerId: data['assigned_officer_id'],
      additionalData: data['additional_data'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'location': location,
      'timestamp': timestamp.toIso8601String(),
      'priority': priority,
      'status': status,
      'type': type,
      'assigned_officer_id': assignedOfficerId,
      'additional_data': additionalData,
    };
  }
}

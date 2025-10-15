class Alert {
  final String id;
  final String meetId;
  final String buttonId;
  final String buttonName;
  final String buttonType;
  final String userId;
  final DateTime timestamp;
  final bool resolved;
  final String meetTitle;
  final String meetType;
  final Map<String, dynamic>? userLocation;
  final DateTime? resolvedAt;
  final String? resolvedBy;

  Alert({
    required this.id,
    required this.meetId,
    required this.buttonId,
    required this.buttonName,
    required this.buttonType,
    required this.userId,
    required this.timestamp,
    required this.resolved,
    required this.meetTitle,
    required this.meetType,
    this.userLocation,
    this.resolvedAt,
    this.resolvedBy,
  });

  factory Alert.fromMap(Map<String, dynamic> data) {
    return Alert(
      id: data['id']?.toString() ?? '',
      meetId: data['meet_id']?.toString() ?? '',
      buttonId: data['button_id']?.toString() ?? '',
      buttonName: data['button_name']?.toString() ?? '',
      buttonType: data['button_type']?.toString() ?? '',
      userId: data['user_id']?.toString() ?? '',
      timestamp: DateTime.tryParse(data['timestamp']?.toString() ?? '') ??
          DateTime.now(),
      resolved: data['resolved'] ?? false,
      meetTitle: data['meet_title']?.toString() ?? '',
      meetType: data['meet_type']?.toString() ?? '',
      userLocation: data['user_location'] as Map<String, dynamic>?,
      resolvedAt: data['resolved_at'] != null
          ? DateTime.tryParse(data['resolved_at'].toString())
          : null,
      resolvedBy: data['resolved_by']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'meet_id': meetId,
      'button_id': buttonId,
      'button_name': buttonName,
      'button_type': buttonType,
      'user_id': userId,
      'timestamp': timestamp.toIso8601String(),
      'resolved': resolved,
      'meet_title': meetTitle,
      'meet_type': meetType,
      'user_location': userLocation,
      'resolved_at': resolvedAt?.toIso8601String(),
      'resolved_by': resolvedBy,
    };
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

/// Alert model for SafeWalk panic button events
class Alert {
  final String id;
  final String meetId;
  final String buttonId;
  final String buttonName;
  final String buttonType;
  final String userId;
  final DateTime timestamp;
  final bool resolved;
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
    this.resolved = false,
    this.resolvedAt,
    this.resolvedBy,
  });

  /// Create an Alert from a Map/JSON data
  factory Alert.fromMap(Map<String, dynamic> data, {String? id}) {
    return Alert(
      id: id ?? data['id'] ?? '',
      meetId: data['meetId'] ?? '',
      buttonId: data['buttonId'] ?? '',
      buttonName: data['buttonName'] ?? '',
      buttonType: data['buttonType'] ?? '',
      userId: data['userId'] ?? '',
      timestamp: data['timestamp'] != null 
          ? (data['timestamp'] is Timestamp 
              ? (data['timestamp'] as Timestamp).toDate() 
              : DateTime.parse(data['timestamp'].toString()))
          : DateTime.now(),
      resolved: data['resolved'] ?? false,
      resolvedAt: data['resolvedAt'] != null 
          ? (data['resolvedAt'] is Timestamp 
              ? (data['resolvedAt'] as Timestamp).toDate() 
              : DateTime.parse(data['resolvedAt'].toString()))
          : null,
      resolvedBy: data['resolvedBy'],
    );
  }

  /// Create an Alert from a Firestore DocumentSnapshot
  factory Alert.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Alert.fromMap(data, id: doc.id);
  }

  /// Convert Alert to a Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'meetId': meetId,
      'buttonId': buttonId,
      'buttonName': buttonName,
      'buttonType': buttonType,
      'userId': userId,
      'timestamp': Timestamp.fromDate(timestamp),
      'resolved': resolved,
      'resolvedAt': resolvedAt != null ? Timestamp.fromDate(resolvedAt!) : null,
      'resolvedBy': resolvedBy,
    };
  }

  /// Create a copy of the Alert with updated fields
  Alert copyWith({
    String? id,
    String? meetId,
    String? buttonId,
    String? buttonName,
    String? buttonType,
    String? userId,
    DateTime? timestamp,
    bool? resolved,
    DateTime? resolvedAt,
    String? resolvedBy,
  }) {
    return Alert(
      id: id ?? this.id,
      meetId: meetId ?? this.meetId,
      buttonId: buttonId ?? this.buttonId,
      buttonName: buttonName ?? this.buttonName,
      buttonType: buttonType ?? this.buttonType,
      userId: userId ?? this.userId,
      timestamp: timestamp ?? this.timestamp,
      resolved: resolved ?? this.resolved,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      resolvedBy: resolvedBy ?? this.resolvedBy,
    );
  }

  /// Mark the alert as resolved
  Alert markAsResolved(String resolvedByUserId) {
    return copyWith(
      resolved: true,
      resolvedAt: DateTime.now(),
      resolvedBy: resolvedByUserId,
    );
  }
}

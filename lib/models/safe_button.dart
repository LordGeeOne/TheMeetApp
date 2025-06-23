class SafeButton {
  final String id;
  final String name;
  final String type;
  final String action;
  final DateTime createdAt;
  final DateTime? lastTriggered;
  final bool isActive;
  
  SafeButton({
    required this.id,
    required this.name,
    required this.type,
    required this.action,
    DateTime? createdAt,
    this.lastTriggered,
    this.isActive = true,
  }) : createdAt = createdAt ?? DateTime.now();
    factory SafeButton.fromMap(Map<String, dynamic> map) {
    DateTime? createdAt;
    DateTime? lastTriggered;
    
    try {
      if (map['createdAt'] != null) {
        createdAt = map['createdAt'] is DateTime 
            ? map['createdAt'] 
            : DateTime.parse(map['createdAt'].toString());
      }
      
      if (map['lastTriggered'] != null) {
        lastTriggered = map['lastTriggered'] is DateTime 
            ? map['lastTriggered'] 
            : DateTime.parse(map['lastTriggered'].toString());
      }
    } catch (e) {
      // Handle parsing errors gracefully
      createdAt = null;
      lastTriggered = null;
    }
    
    return SafeButton(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      type: map['type']?.toString() ?? '',
      action: map['action']?.toString() ?? '',
      createdAt: createdAt,
      lastTriggered: lastTriggered,
      isActive: map['isActive'] == true, // Ensure boolean conversion
    );
  }
  
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'action': action,
      'createdAt': createdAt.toIso8601String(),
      'lastTriggered': lastTriggered?.toIso8601String(),
      'isActive': isActive,
    };
  }
  
  SafeButton copyWith({
    String? id,
    String? name,
    String? type,
    String? action,
    DateTime? createdAt,
    DateTime? lastTriggered,
    bool? isActive,
  }) {
    return SafeButton(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      action: action ?? this.action,
      createdAt: createdAt ?? this.createdAt,
      lastTriggered: lastTriggered ?? this.lastTriggered,
      isActive: isActive ?? this.isActive,
    );
  }

  /// Create a triggered version of this button
  SafeButton triggered() {
    return copyWith(lastTriggered: DateTime.now());
  }

  /// Validates if the button configuration is valid
  bool isValid() {
    return id.isNotEmpty && 
           name.isNotEmpty && 
           type.isNotEmpty && 
           action.isNotEmpty;
  }
  /// Checks if the button was triggered recently (within last 5 minutes)
  bool wasRecentlyTriggered() {
    if (lastTriggered == null) return false;
    try {
      final now = DateTime.now();
      return now.difference(lastTriggered!) < const Duration(minutes: 5);
    } catch (e) {
      // Handle any potential errors in date calculation
      return false;
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SafeButton && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
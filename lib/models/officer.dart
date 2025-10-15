class Officer {
  final String id;
  final String badgeNumber;
  final String fullName;
  final String rank;
  final String department;
  final String email;
  final String phone;
  final String shift;
  final String sector;
  final int yearsOfService;
  final bool isActive;
  final DateTime lastActive;
  final Map<String, int> performanceStats;

  Officer({
    required this.id,
    required this.badgeNumber,
    required this.fullName,
    required this.rank,
    required this.department,
    required this.email,
    required this.phone,
    required this.shift,
    required this.sector,
    required this.yearsOfService,
    required this.isActive,
    required this.lastActive,
    required this.performanceStats,
  });

  factory Officer.fromMap(Map<String, dynamic> data, String id) {
    return Officer(
      id: id,
      badgeNumber: data['badge_number'] ?? '',
      fullName: data['full_name'] ?? '',
      rank: data['rank'] ?? '',
      department: data['department'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      shift: data['shift'] ?? '',
      sector: data['sector'] ?? '',
      yearsOfService: data['years_of_service'] ?? 0,
      isActive: data['is_active'] ?? false,
      lastActive: DateTime.tryParse(data['last_active']?.toString() ?? '') ??
          DateTime.now(),
      performanceStats: Map<String, int>.from(data['performance_stats'] ?? {}),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'badge_number': badgeNumber,
      'full_name': fullName,
      'rank': rank,
      'department': department,
      'email': email,
      'phone': phone,
      'shift': shift,
      'sector': sector,
      'years_of_service': yearsOfService,
      'is_active': isActive,
      'last_active': lastActive.toIso8601String(),
      'performance_stats': performanceStats,
    };
  }

  // Helper methods for performance stats
  int get incidentsHandled => performanceStats['incidents_handled'] ?? 0;
  int get safewalksCompleted => performanceStats['safewalks_completed'] ?? 0;
  double get responseTime =>
      (performanceStats['response_time_minutes'] ?? 0).toDouble();
  int get hoursThisMonth => performanceStats['hours_this_month'] ?? 0;
}

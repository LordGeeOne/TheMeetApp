class UserModel {
  final String uid;
  final String email;
  final String displayName;
  final String photoURL;
  final String bio;
  final List<String> interests;
  final String school;
  final String major;
  final String graduationYear;
  final DateTime joinDate;
  final int meetsCreated;
  final int meetsJoined;
  final String userType;
  final bool isVerified;
  final DateTime? lastLogin;

  UserModel({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoURL = '',
    this.bio = '',
    this.interests = const [],
    this.school = '',
    this.major = '',
    this.graduationYear = '',
    DateTime? joinDate,
    this.meetsCreated = 0,
    this.meetsJoined = 0,
    this.userType = 'other',
    this.isVerified = false,
    this.lastLogin,
  }) : joinDate = joinDate ?? DateTime.now();

  // Create UserModel from Map (Supabase user_details data)
  factory UserModel.fromMap(Map<String, dynamic> map, String uid) {
    final name = map['name'] ?? '';
    print('UserModel.fromMap() - Reading name: "${map['name']}" -> "$name"');
    
    return UserModel(
      uid: uid,
      email: map['email'] ?? '',
      displayName: name,
      photoURL: map['avatar_url'] ?? '',
      bio: map['bio'] ?? '',
      interests: List<String>.from(map['interests'] ?? []),
      school: map['school'] ?? '',
      major: map['major'] ?? '',
      graduationYear: map['graduation_year'] ?? '',
      joinDate: map['created_at'] != null 
          ? DateTime.parse(map['created_at'])
          : DateTime.now(),
      meetsCreated: map['meets_created'] ?? 0,
      meetsJoined: map['meets_joined'] ?? 0,
      userType: map['user_type'] ?? 'other',
      isVerified: map['is_verified'] ?? false,
      lastLogin: map['last_login'] != null 
          ? DateTime.parse(map['last_login'])
          : null,
    );
  }

  // Convert to Map for Supabase user_details
  Map<String, dynamic> toMap() {
    final map = {
      'user_id': uid,
      'email': email,
      'name': displayName,
      'avatar_url': photoURL,
      'bio': bio,
      'interests': interests,
      'school': school,
      'major': major,
      'graduation_year': graduationYear,
      'created_at': joinDate.toIso8601String(),
      'meets_created': meetsCreated,
      'meets_joined': meetsJoined,
      'user_type': userType,
      'is_verified': isVerified,
      'last_login': lastLogin?.toIso8601String(),
    };
    
    print('UserModel.toMap() - Name: "$displayName" -> "${map['name']}"');
    return map;
  }
  
  Map<String, dynamic> toJson() => {
    'uid': uid,
    'email': email,
    'display_name': displayName,
    'avatar_url': photoURL,
    'bio': bio,
    'interests': interests,
    'school': school,
    'major': major,
    'graduation_year': graduationYear,
    'join_date': joinDate.toIso8601String(),
    'meets_created': meetsCreated,
    'meets_joined': meetsJoined,
    'user_type': userType,
    'is_verified': isVerified,
    'last_login': lastLogin?.toIso8601String(),
  };

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      uid: json['uid'] as String,
      email: json['email'] as String,
      displayName: json['display_name'] as String,
      photoURL: json['avatar_url'] as String? ?? '',
      bio: json['bio'] as String? ?? '',
      interests: List<String>.from(json['interests'] as List? ?? []),
      school: json['school'] as String? ?? '',
      major: json['major'] as String? ?? '',
      graduationYear: json['graduation_year'] as String? ?? '',
      joinDate: DateTime.parse(json['join_date'] as String),
      meetsCreated: json['meets_created'] as int? ?? 0,
      meetsJoined: json['meets_joined'] as int? ?? 0,
      userType: json['user_type'] as String? ?? 'other',
      isVerified: json['is_verified'] as bool? ?? false,
      lastLogin: json['last_login'] != null 
        ? DateTime.parse(json['last_login'] as String)
        : null,
    );
  }

  UserModel copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? photoURL,
    String? bio,
    List<String>? interests,
    String? school,
    String? major,
    String? graduationYear,
    DateTime? joinDate,
    int? meetsCreated,
    int? meetsJoined,
    bool? isVerified,
    String? userType,
    DateTime? lastLogin,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoURL: photoURL ?? this.photoURL,
      bio: bio ?? this.bio,
      interests: interests ?? this.interests,
      school: school ?? this.school,
      major: major ?? this.major,
      graduationYear: graduationYear ?? this.graduationYear,
      joinDate: joinDate ?? this.joinDate,
      meetsCreated: meetsCreated ?? this.meetsCreated,
      meetsJoined: meetsJoined ?? this.meetsJoined,
      isVerified: isVerified ?? this.isVerified,
      userType: userType ?? this.userType,
      lastLogin: lastLogin ?? this.lastLogin,
    );
  }
}
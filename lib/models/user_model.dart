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
  }) : joinDate = joinDate ?? DateTime.now();

  // Create UserModel from Map (Supabase data)
  factory UserModel.fromMap(Map<String, dynamic> map, String uid) {
    final displayName = map['display_name'] ?? '';
    print('UserModel.fromMap() - Reading display_name: "${map['display_name']}" -> "$displayName"');
    
    return UserModel(
      uid: uid,
      email: map['email'] ?? '',
      displayName: displayName,
      photoURL: map['photo_url'] ?? '',
      bio: map['bio'] ?? '',
      interests: List<String>.from(map['interests'] ?? []),
      school: map['school'] ?? '',
      major: map['major'] ?? '',
      graduationYear: map['graduation_year'] ?? '',
      joinDate: map['join_date'] != null 
          ? DateTime.parse(map['join_date'])
          : DateTime.now(),
      meetsCreated: map['meets_created'] ?? 0,
      meetsJoined: map['meets_joined'] ?? 0,
      userType: map['user_type'] ?? 'other',
      isVerified: map['is_verified'] ?? false,
    );
  }

  // Convert to Map for Supabase
  Map<String, dynamic> toMap() {
    final map = {
      'id': uid,
      'email': email,
      'display_name': displayName,
      'photo_url': photoURL,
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
    };
    
    print('UserModel.toMap() - Display name: "$displayName" -> "${map['display_name']}"');
    return map;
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
    );
  }
}
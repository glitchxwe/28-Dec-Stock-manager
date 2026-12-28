enum UserRole { owner, staff }

class UserProfile {
  final String userId; // 16-digit deterministic numeric ID (Primary Key)
  final String email; // unique, lowercase
  final String displayName;
  final UserRole role;
  final String? ownerPinHash; // SHA-256 salted hash of optional 4-digit PIN
  final DateTime createdAt;

  const UserProfile({
    required this.userId,
    required this.email,
    required this.displayName,
    required this.role,
    this.ownerPinHash,
    required this.createdAt,
  });

  bool get isOwner => role == UserRole.owner;
  bool get hasPin => ownerPinHash != null && ownerPinHash!.isNotEmpty;

  UserProfile copyWith({
    String? displayName,
    UserRole? role,
    String? ownerPinHash,
    bool clearPin = false,
  }) {
    return UserProfile(
      userId: userId,
      email: email,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      ownerPinHash: clearPin ? null : (ownerPinHash ?? this.ownerPinHash),
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'email': email,
        'displayName': displayName,
        'role': role.name,
        'ownerPinHash': ownerPinHash,
        'createdAt': createdAt.toIso8601String(),
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      userId: json['userId'] as String,
      email: json['email'] as String,
      displayName: (json['displayName'] as String?) ?? '',
      role: (json['role'] as String?) == 'owner' ? UserRole.owner : UserRole.staff,
      ownerPinHash: json['ownerPinHash'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

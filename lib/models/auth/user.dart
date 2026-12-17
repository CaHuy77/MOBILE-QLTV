import '../../database/database_dates.dart';

class User {
  final int? id;
  final String username;
  final String fullName;
  final String? email;
  final String? phone;
  final String? avatarPath;

  final int roleId;
  final int? readerId;

  final bool isActive;
  final bool mustChangePassword;

  final DateTime? lastLoginAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const User({
    this.id,
    required this.username,
    required this.fullName,
    this.email,
    this.phone,
    this.avatarPath,
    required this.roleId,
    this.readerId,
    this.isActive = true,
    this.mustChangePassword = false,
    this.lastLoginAt,
    this.createdAt,
    this.updatedAt,
  });

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] as int?,
      username: map['username'] as String,
      fullName: map['full_name'] as String,
      email: map['email'] as String?,
      phone: map['phone'] as String?,
      avatarPath: map['avatar_path'] as String?,
      roleId: map['role_id'] as int,
      readerId: map['reader_id'] as int?,
      isActive: map['is_active'] == 1,
      mustChangePassword: map['must_change_password'] == 1,
      lastLoginAt: DatabaseDates.parse(map['last_login_at'] as String?),
      createdAt: DatabaseDates.parse(map['created_at'] as String?),
      updatedAt: DatabaseDates.parse(map['updated_at'] as String?),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'username': username,
      'full_name': fullName,
      'email': email,
      'phone': phone,
      'avatar_path': avatarPath,
      'role_id': roleId,
      'reader_id': readerId,
      'is_active': isActive ? 1 : 0,
      'must_change_password': mustChangePassword ? 1 : 0,
      'last_login_at': lastLoginAt?.toUtc().toIso8601String(),
      if (createdAt != null) 'created_at': createdAt!.toUtc().toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toUtc().toIso8601String(),
    };
  }

  bool get isDisabled => !isActive;

  bool get hasLinkedReader => readerId != null;
}

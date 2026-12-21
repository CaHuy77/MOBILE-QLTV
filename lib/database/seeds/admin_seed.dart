import 'package:sqflite/sqflite.dart';

import '../../backend/security/password_hasher.dart';

class AdminSeed {
  AdminSeed._();

  static bool hasSupportedHash(String value) =>
      PasswordHasher.hasSupportedFormat(value);

  static Future<int> seed(
    DatabaseExecutor db, {
    required String initialPassword,
    String username = 'admin',
  }) async {
    // Kiem tra tai khoan admin da ton tai chua
    final existingAdmin = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: [username],
      limit: 1,
    );

    if (existingAdmin.isNotEmpty) {
      throw StateError('Tên tài khoản quản trị đã tồn tại.');
    }

    // Kiem tra mat khau khoi tao
    if (initialPassword.trim().length < 12 || initialPassword.length > 256) {
      throw ArgumentError('Initial password must have 12–256 characters');
    }

    // Tim vai tro ADMIN
    final roles = await db.query(
      'roles',
      columns: ['id'],
      where: 'code = ?',
      whereArgs: ['ADMIN'],
      limit: 1,
    );

    if (roles.isEmpty) {
      throw StateError('ADMIN role not found');
    }

    final roleId = roles.first['id'] as int;

    final passwordHash = await PasswordHasher.hash(initialPassword);

    // Tao tai khoan quan tri
    return db.insert('users', {
      'username': username,
      'password_hash': passwordHash,
      'full_name': 'Quản trị viên',
      'role_id': roleId,
      'is_active': 1,
      'must_change_password': 1,
    });
  }
}

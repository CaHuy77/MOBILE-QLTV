import 'package:sqflite/sqflite.dart';

import '../../models/auth/user.dart';

class UserRepository {
  const UserRepository();

  static const columns = [
    'id',
    'username',
    'full_name',
    'email',
    'phone',
    'avatar_path',
    'role_id',
    'reader_id',
    'is_active',
    'must_change_password',
    'last_login_at',
    'created_at',
    'updated_at',
  ];

  Future<User?> find(DatabaseExecutor db, int id) async {
    final rows = await db.query(
      'users',
      columns: columns,
      where: 'id = ?',
      whereArgs: [id],
    );
    return rows.isEmpty ? null : User.fromMap(rows.single);
  }

  Future<List<User>> list(
    DatabaseExecutor db, {
    int? roleId,
    bool? isActive,
    String search = '',
  }) async {
    final where = [
      if (roleId != null) 'role_id = ?',
      if (isActive != null) 'is_active = ?',
    ];
    final rows = await db.query(
      'users',
      columns: columns,
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: [?roleId, if (isActive != null) isActive ? 1 : 0],
      orderBy: 'username COLLATE NOCASE',
    );
    final needle = search.trim().toLowerCase();
    return rows
        .map(User.fromMap)
        .where(
          (u) => [u.username, u.fullName, u.email, u.phone]
              .whereType<String>()
              .any((text) => text.toLowerCase().contains(needle)),
        )
        .toList();
  }

  Future<void> update(
    DatabaseExecutor db,
    int id,
    Map<String, Object?> updates,
  ) async {
    await db.update('users', updates, where: 'id = ?', whereArgs: [id]);
  }
}

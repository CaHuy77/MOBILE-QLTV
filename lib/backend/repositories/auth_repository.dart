import 'package:sqflite/sqflite.dart';

class AuthRepository {
  const AuthRepository();

  Future<Map<String, Object?>?> credential(
    DatabaseExecutor db, {
    String? username,
    int? id,
  }) async {
    final rows = await db.query(
      'users',
      columns: ['id', 'password_hash', 'is_active', 'session_epoch'],
      where: id == null ? 'username = ?' : 'id = ?',
      whereArgs: [id ?? username],
      limit: 1,
    );
    return rows.firstOrNull;
  }
}

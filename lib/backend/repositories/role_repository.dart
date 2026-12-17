import 'package:sqflite/sqflite.dart';

import '../../models/auth/role.dart';

class RoleRepository {
  const RoleRepository();

  Future<Role?> find(DatabaseExecutor db, int id) async {
    final rows = await db.query('roles', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Role.fromMap(rows.single);
  }

  Future<List<Role>> list(DatabaseExecutor db) async =>
      (await db.query('roles', orderBy: 'id')).map(Role.fromMap).toList();
}

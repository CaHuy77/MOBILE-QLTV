import 'package:sqflite/sqflite.dart';

import '../../models/auth/permission.dart';
import '../../models/auth/role_permission.dart';

class PermissionRepository {
  const PermissionRepository();

  Future<List<Permission>> catalog(DatabaseExecutor db) async =>
      (await db.query(
        'permissions',
        orderBy: 'id',
      )).map(Permission.fromMap).toList();

  Future<Set<String>> forRole(DatabaseExecutor db, int roleId) async {
    final rows = await db.rawQuery(
      '''
      SELECT p.code FROM permissions p JOIN role_permissions rp
        ON p.id = rp.permission_id WHERE rp.role_id = ?
    ''',
      [roleId],
    );
    return {for (final row in rows) row['code'] as String};
  }

  Future<void> replace(
    DatabaseExecutor db,
    int roleId,
    Iterable<Permission> permissions,
  ) async {
    await db.delete(
      'role_permissions',
      where: 'role_id = ?',
      whereArgs: [roleId],
    );
    for (final permission in permissions) {
      await db.insert(
        'role_permissions',
        RolePermission(roleId: roleId, permissionId: permission.id!).toMap(),
      );
    }
  }
}

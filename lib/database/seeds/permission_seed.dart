import 'package:sqflite/sqflite.dart';

class PermissionSeed {
  PermissionSeed._();

  static const permissions = <String, String>{
    'USER_MANAGE': 'Quản lý tài khoản',
    'ROLE_MANAGE': 'Quản lý phân quyền',
    'READER_VIEW': 'Xem danh sách độc giả',
    'READER_MANAGE': 'Quản lý độc giả',
    'BOOK_VIEW': 'Tra cứu sách',
    'BOOK_MANAGE': 'Quản lý sách',
    'BORROW_CREATE': 'Tạo phiếu mượn',
    'BORROW_RETURN': 'Trả sách',
    'BORROW_RENEW': 'Gia hạn sách',
    'HISTORY_VIEW_ALL': 'Xem toàn bộ lịch sử',
    'HISTORY_VIEW_OWN': 'Xem lịch sử cá nhân',
    'FINE_MANAGE': 'Quản lý tiền phạt',
    'STATISTICS_VIEW': 'Xem thống kê',
    'AUDIT_VIEW': 'Xem nhật ký hệ thống',
  };

  static Future<void> seed(DatabaseExecutor db) async {
    // Default grants belong to the initial catalog. A later call must not
    // restore a deliberately revoked grant.
    if ((await db.query('permissions', columns: ['id'], limit: 1)).isNotEmpty) {
      return;
    }

    // 1. Tao danh sach quyen
    for (final entry in permissions.entries) {
      await db.insert('permissions', {
        'code': entry.key,
        'name': entry.value,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }

    // 2. Phan quyen mac dinh
    final rolePermissions = <String, List<String>>{
      'ADMIN': permissions.keys.toList(),

      'LIBRARIAN': [
        'READER_VIEW',
        'READER_MANAGE',
        'BOOK_VIEW',
        'BOOK_MANAGE',
        'BORROW_CREATE',
        'BORROW_RETURN',
        'BORROW_RENEW',
        'HISTORY_VIEW_ALL',
        'HISTORY_VIEW_OWN',
        'FINE_MANAGE',
        'STATISTICS_VIEW',
      ],

      'READER': ['BOOK_VIEW', 'HISTORY_VIEW_OWN'],
    };

    // 3. Lien ket vai tro va quyen
    for (final entry in rolePermissions.entries) {
      final roles = await db.query(
        'roles',
        columns: ['id'],
        where: 'code = ?',
        whereArgs: [entry.key],
        limit: 1,
      );

      if (roles.isEmpty) {
        throw StateError('Role not found: ${entry.key}');
      }

      final roleId = roles.first['id'] as int;

      for (final permissionCode in entry.value) {
        final result = await db.query(
          'permissions',
          columns: ['id'],
          where: 'code = ?',
          whereArgs: [permissionCode],
          limit: 1,
        );

        if (result.isEmpty) {
          throw StateError('Permission not found: $permissionCode');
        }

        final permissionId = result.first['id'] as int;

        await db.insert('role_permissions', {
          'role_id': roleId,
          'permission_id': permissionId,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    }
  }
}

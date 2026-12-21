import 'package:sqflite/sqflite.dart';

class RoleSeed {
  RoleSeed._();

  static Future<void> seed(DatabaseExecutor db) async {
    final roles = [
      {
        'code': 'ADMIN',
        'name': 'Quản trị viên',
        'description': 'Quản lý toàn bộ hệ thống',
      },
      {
        'code': 'LIBRARIAN',
        'name': 'Thủ thư',
        'description': 'Quản lý nghiệp vụ thư viện',
      },
      {
        'code': 'READER',
        'name': 'Độc giả',
        'description': 'Tra cứu sách và lịch sử cá nhân',
      },
    ];

    for (final role in roles) {
      await db.insert(
        'roles',
        role,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }
}

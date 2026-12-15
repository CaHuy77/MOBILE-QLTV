import '../../database/database.dart';

class AuthService {
  Future<bool> login(String username, String password) async {
    final db = await AppDatabase.instance;
    final rows = await db.query('users',
        where: 'username = ? AND password = ?',
        whereArgs: [username.trim(), hashPassword(password)]);
    return rows.isNotEmpty;
  }
}

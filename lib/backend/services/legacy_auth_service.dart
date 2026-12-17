import '../../database/database.dart';
import '../security/password_hasher.dart';
import 'member_validation.dart';

class LegacyAuthService {
  Future<bool> needsSetup() async => (await (await AppDatabase.instance).query(
    'users',
    columns: ['id'],
    limit: 1,
  )).isEmpty;

  Future<void> setup(String username, String password) async {
    final login = MemberValidation.username(username);
    MemberValidation.password(password);
    final db = await AppDatabase.instance;
    await db.transaction((txn) async {
      if ((await txn.query('users', columns: ['id'], limit: 1)).isNotEmpty) {
        throw const MemberException('Kho V1 đã có tài khoản.');
      }
      await txn.insert('users', {
        'username': login,
        'password': await PasswordHasher.hash(password),
      });
    });
  }

  Future<bool> login(String username, String password) async {
    final db = await AppDatabase.instance;
    final rows = await db.query(
      'users',
      columns: ['password'],
      where: 'username = ?',
      whereArgs: [username.trim()],
      limit: 1,
    );
    if (rows.isEmpty) return false;
    final hash = rows.single['password'] as String?;
    return hash != null && await PasswordHasher.verify(password, hash);
  }
}

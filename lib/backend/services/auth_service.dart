import 'package:sqflite/sqflite.dart';

import '../../database/database_dates.dart';
import '../../database/database_v2.dart';
import '../../models/auth/role.dart';
import '../../models/auth/user.dart';
import '../repositories/audit_repository.dart';
import '../repositories/auth_repository.dart';
import '../repositories/role_repository.dart';
import '../repositories/user_repository.dart';
import '../security/password_hasher.dart';
import 'member_validation.dart';

class AuthService {
  final Future<Database> Function() _open;
  final _credentials = const AuthRepository();
  final _users = const UserRepository();
  final _roles = const RoleRepository();
  final _audit = const AuditRepository();
  ({int id, String hash, int epoch})? _session;
  int _sessionVersion = 0;

  AuthService({Future<Database> Function()? openDatabase})
    : _open = openDatabase ?? (() => AppDatabaseV2.instance);

  Future<Database> get database => _open();

  Future<bool> needsSetup() async =>
      AppDatabaseV2.needsAdminSetup(database: await database);

  Future<void> setup(String password, {String username = 'admin'}) async {
    MemberValidation.password(password);
    await AppDatabaseV2.setupAdmin(
      password,
      username: MemberValidation.username(username),
      database: await database,
    );
  }

  Future<User> login(String username, String password) async {
    logout();
    final version = _sessionVersion;
    if (username.trim().isEmpty || password.isEmpty) {
      throw const MemberException('Vui lòng nhập tài khoản và mật khẩu.');
    }
    final db = await database;
    final result = await db.transaction((txn) async {
      final record = await _credentials.credential(
        txn,
        username: username.trim(),
      );
      final stored = record?['password_hash'] as String?;
      if (stored == null || !await PasswordHasher.verify(password, stored)) {
        throw const MemberException('Sai tên đăng nhập hoặc mật khẩu.');
      }
      if (record!['is_active'] != 1) {
        throw const MemberException('Tài khoản đang bị khóa.');
      }
      final id = record['id'] as int;
      final changed = PasswordHasher.needsRehash(stored);
      final hash = changed ? await PasswordHasher.hash(password) : stored;
      final now = DatabaseDates.nowUtc();
      await _users.update(txn, id, {
        'last_login_at': now,
        if (changed) 'password_hash': hash,
        if (changed) 'updated_at': now,
      });
      return (
        user: (await _users.find(txn, id))!,
        hash: hash,
        epoch: record['session_epoch'] as int,
      );
    });
    if (version != _sessionVersion) {
      throw const MemberException('Phiên đăng nhập đã kết thúc.');
    }
    _session = (id: result.user.id!, hash: result.hash, epoch: result.epoch);
    return result.user;
  }

  void logout() {
    _sessionVersion++;
    _session = null;
  }

  Future<({User user, Role role})> current(DatabaseExecutor db) async {
    final session = _session;
    final version = _sessionVersion;
    if (session == null) throw const MemberException('Vui lòng đăng nhập.');
    final record = await _credentials.credential(db, id: session.id);
    if (record == null ||
        record['is_active'] != 1 ||
        record['password_hash'] != session.hash ||
        record['session_epoch'] != session.epoch) {
      if (version == _sessionVersion) logout();
      throw const MemberException(
        'Phiên đăng nhập đã hết hiệu lực. Vui lòng đăng nhập lại.',
      );
    }
    final user = (await _users.find(db, session.id))!;
    final role = (await _roles.find(db, user.roleId))!;
    if (version != _sessionVersion) {
      throw const MemberException('Phiên đăng nhập đã kết thúc.');
    }
    return (user: user, role: role);
  }

  Future<void> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    MemberValidation.password(newPassword);
    final db = await database;
    final version = _sessionVersion;
    final session = _session;
    final result = await db.transaction((txn) async {
      final account = await current(txn);
      final id = account.user.id!;
      if (session == null || version != _sessionVersion) {
        throw const MemberException('Phiên đăng nhập đã kết thúc.');
      }
      if (!await PasswordHasher.verify(currentPassword, session.hash)) {
        throw const MemberException('Mật khẩu hiện tại không đúng.');
      }
      if (currentPassword == newPassword) {
        throw const MemberException(
          'Mật khẩu mới phải khác mật khẩu hiện tại.',
        );
      }
      final hash = await PasswordHasher.hash(newPassword);
      await _users.update(txn, id, {
        'password_hash': hash,
        'must_change_password': 0,
        'updated_at': DatabaseDates.nowUtc(),
      });
      await _audit.record(
        txn,
        actorId: id,
        action: 'PASSWORD_CHANGE',
        entity: 'USER',
        entityId: id,
      );
      return (id: id, hash: hash, epoch: session.epoch);
    });
    if (version == _sessionVersion) _session = result;
  }
}

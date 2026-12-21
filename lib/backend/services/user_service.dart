import 'package:sqflite/sqflite.dart';

import '../../database/database_dates.dart';
import '../../models/auth/user.dart';
import '../repositories/audit_repository.dart';
import '../repositories/role_repository.dart';
import '../repositories/user_repository.dart';
import '../security/password_hasher.dart';
import 'member_validation.dart';
import 'permission_service.dart';

class UserService {
  static const _manage = {'USER_MANAGE'};
  final PermissionService permissions;
  final _users = const UserRepository();
  final _roles = const RoleRepository();
  final _audit = const AuditRepository();

  const UserService(this.permissions);

  Future<List<User>> list({String search = '', int? roleId, bool? active}) =>
      permissions.run(
        (txn, _) =>
            _users.list(txn, search: search, roleId: roleId, isActive: active),
        anyOf: _manage,
      );

  Future<User> detail(int id) =>
      permissions.run((txn, _) => _find(txn, id), anyOf: _manage);

  Future<User> profile() => permissions.run((_, actor) async => actor.user);

  Future<int> create(User user, String temporaryPassword) =>
      permissions.run((txn, actor) async {
        MemberValidation.password(temporaryPassword);
        final username = MemberValidation.username(user.username);
        final fields = await _accountFields(txn, user, username: username);
        final id = await txn.insert('users', {
          ...fields,
          'password_hash': await PasswordHasher.hash(temporaryPassword),
          'must_change_password': 1,
          'is_active': 1,
        });
        await _audit.record(
          txn,
          actorId: actor.user.id!,
          action: 'USER_CREATE',
          entity: 'USER',
          entityId: id,
        );
        return id;
      }, anyOf: _manage);

  Future<void> update(int id, User changes) => permissions.run((
    txn,
    actor,
  ) async {
    final old = await _find(txn, id);
    final roleChanged = old.roleId != changes.roleId;
    if (id == actor.user.id && roleChanged) {
      throw const MemberException('Bạn không thể đổi vai trò của chính mình.');
    }
    if (roleChanged && old.isActive) await _protectLastAdmin(txn, old);
    final username = changes.username == old.username
        ? old.username
        : MemberValidation.username(changes.username);
    final fields = await _accountFields(
      txn,
      changes,
      username: username,
      id: id,
    );
    await _users.update(txn, id, {
      ...fields,
      'updated_at': DatabaseDates.nowUtc(),
    });
    await _audit.record(
      txn,
      actorId: actor.user.id!,
      action: 'USER_UPDATE',
      entity: 'USER',
      entityId: id,
    );
    if (roleChanged) {
      final prior = await _roles.find(txn, old.roleId);
      final next = await _roles.find(txn, changes.roleId);
      await _audit.record(
        txn,
        actorId: actor.user.id!,
        action: 'USER_ROLE_CHANGE',
        entity: 'USER',
        entityId: id,
        description: '${prior!.code} → ${next!.code}',
      );
    }
    if (old.readerId != changes.readerId) {
      await _logReaderLink(txn, actor.user.id!, id, changes.readerId);
    }
  }, anyOf: _manage);

  Future<void> setActive(int id, bool active) => permissions.run((
    txn,
    actor,
  ) async {
    final old = await _find(txn, id);
    if (old.isActive == active) return;
    if (!active) {
      if (id == actor.user.id) {
        throw const MemberException(
          'Bạn không thể khóa tài khoản của chính mình.',
        );
      }
      await _protectLastAdmin(txn, old);
    }
    if (active) {
      final row = (await txn.query(
        'users',
        columns: ['password_hash'],
        where: 'id = ?',
        whereArgs: [id],
      )).single;
      if (!PasswordHasher.hasSupportedFormat(row['password_hash'] as String)) {
        throw const MemberException(
          'Cần đặt lại mật khẩu trước khi mở khóa tài khoản.',
        );
      }
    }
    await txn.rawUpdate(
      '''
      UPDATE users SET is_active = ?, updated_at = ?, session_epoch = session_epoch + 1 WHERE id = ?
    ''',
      [active ? 1 : 0, DatabaseDates.nowUtc(), id],
    );
    await _audit.record(
      txn,
      actorId: actor.user.id!,
      action: active ? 'USER_UNLOCK' : 'USER_LOCK',
      entity: 'USER',
      entityId: id,
    );
  }, anyOf: _manage);

  Future<void> resetPassword(int id, String password) => permissions.run((
    txn,
    actor,
  ) async {
    if (id == actor.user.id) {
      throw const MemberException('Hãy dùng chức năng đổi mật khẩu cá nhân.');
    }
    await _find(txn, id);
    MemberValidation.password(password);
    await _users.update(txn, id, {
      'password_hash': await PasswordHasher.hash(password),
      'must_change_password': 1,
      'updated_at': DatabaseDates.nowUtc(),
    });
    await _audit.record(
      txn,
      actorId: actor.user.id!,
      action: 'PASSWORD_RESET',
      entity: 'USER',
      entityId: id,
    );
  }, anyOf: _manage);

  Future<void> updateProfile({
    required String fullName,
    String? email,
    String? phone,
  }) => permissions.run((txn, actor) async {
    final id = actor.user.id!;
    final fields = await _profileFields(txn, fullName, email, phone, id: id);
    await _users.update(txn, id, {
      ...fields,
      'updated_at': DatabaseDates.nowUtc(),
    });
    await _audit.record(
      txn,
      actorId: id,
      action: 'PROFILE_UPDATE',
      entity: 'USER',
      entityId: id,
    );
  });

  Future<void> linkReader(int userId, int? readerId) =>
      permissions.run((txn, actor) async {
        final target = await _find(txn, userId);
        await _validateLink(txn, target.roleId, readerId, id: userId);
        await _users.update(txn, userId, {
          'reader_id': readerId,
          'updated_at': DatabaseDates.nowUtc(),
        });
        await _logReaderLink(txn, actor.user.id!, userId, readerId);
      }, anyOf: _manage);

  Future<void> _logReaderLink(
    DatabaseExecutor db,
    int actorId,
    int userId,
    int? readerId,
  ) => _audit.record(
    db,
    actorId: actorId,
    action: 'USER_READER_LINK',
    entity: 'USER',
    entityId: userId,
    description: readerId == null
        ? 'Gỡ liên kết độc giả.'
        : 'Liên kết với độc giả #$readerId.',
  );

  Future<User> _find(DatabaseExecutor db, int id) async =>
      await _users.find(db, id) ??
      (throw const MemberException('Không tìm thấy tài khoản.'));

  Future<void> _protectLastAdmin(DatabaseExecutor db, User user) async {
    if (!(await _roles.find(db, user.roleId))!.isAdmin) return;
    final alternatives = await db.query(
      'users',
      columns: ['password_hash'],
      where: 'role_id = ? AND is_active = 1 AND id != ?',
      whereArgs: [user.roleId, user.id],
    );
    if (!alternatives.any(
      (row) =>
          PasswordHasher.hasSupportedFormat(row['password_hash'] as String),
    )) {
      throw const MemberException(
        'Phải giữ ít nhất một quản trị viên hoạt động.',
      );
    }
  }

  Future<Map<String, Object?>> _profileFields(
    DatabaseExecutor db,
    String fullName,
    String? email,
    String? phone, {
    int? id,
  }) async {
    final address = MemberValidation.email(email);
    if (address != null) {
      await _checkUnique(db, 'email', address, id, 'Email đã được sử dụng.');
    }
    return {
      'full_name': MemberValidation.requiredText(fullName, 'họ tên'),
      'email': address,
      'phone': MemberValidation.phone(phone),
    };
  }

  Future<Map<String, Object?>> _accountFields(
    DatabaseExecutor db,
    User user, {
    required String username,
    int? id,
  }) async {
    await _checkUnique(
      db,
      'username',
      username,
      id,
      'Tên đăng nhập đã được sử dụng.',
    );
    await _validateLink(db, user.roleId, user.readerId, id: id);
    return {
      ...await _profileFields(
        db,
        user.fullName,
        user.email,
        user.phone,
        id: id,
      ),
      'username': username,
      'role_id': user.roleId,
      'reader_id': user.readerId,
    };
  }

  Future<void> _checkUnique(
    DatabaseExecutor db,
    String column,
    Object value,
    int? id,
    String message,
  ) async {
    final rows = await db.query(
      'users',
      columns: ['id'],
      where: '$column = ?${id == null ? '' : ' AND id != ?'}',
      whereArgs: [value, ?id],
      limit: 1,
    );
    if (rows.isNotEmpty) throw MemberException(message);
  }

  Future<void> _validateLink(
    DatabaseExecutor db,
    int roleId,
    int? readerId, {
    int? id,
  }) async {
    final role = await _roles.find(db, roleId);
    if (role == null) throw const MemberException('Vai trò không tồn tại.');
    if (readerId == null) return;
    if (!role.isReader) {
      throw const MemberException(
        'Chỉ tài khoản vai trò Độc giả được liên kết thẻ.',
      );
    }
    final readers = await db.query(
      'readers',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [readerId],
    );
    if (readers.isEmpty) throw const MemberException('Không tìm thấy độc giả.');
    await _checkUnique(
      db,
      'reader_id',
      readerId,
      id,
      'Độc giả đã liên kết với tài khoản khác.',
    );
  }
}

import 'package:sqflite/sqflite.dart';

import '../../models/auth/role.dart';
import '../../models/auth/user.dart';
import '../repositories/permission_repository.dart';
import 'auth_service.dart';
import 'member_validation.dart';

class AccountAccess {
  final User user;
  final Role role;
  final Set<String> permissions;

  AccountAccess(this.user, this.role, Set<String> permissions)
    : permissions = Set.unmodifiable(permissions);

  bool allows(String code) => permissions.contains(code);
}

class PermissionService {
  static const adminPermissions = {'USER_MANAGE', 'ROLE_MANAGE'};
  static const readerPermissions = {'BOOK_VIEW', 'HISTORY_VIEW_OWN'};

  final AuthService auth;
  final _repository = const PermissionRepository();
  const PermissionService(this.auth);

  static bool canGrant(Role role, String code) => role.isReader
      ? readerPermissions.contains(code)
      : role.isAdmin || !adminPermissions.contains(code);

  Future<AccountAccess> access() async {
    final db = await auth.database;
    return db.transaction((txn) => _load(txn));
  }

  Future<AccountAccess> _load(DatabaseExecutor db) async {
    final account = await auth.current(db);
    final permissions = account.user.mustChangePassword
        ? <String>{}
        : (await _repository.forRole(
            db,
            account.user.roleId,
          )).where((code) => canGrant(account.role, code)).toSet();
    return AccountAccess(account.user, account.role, permissions);
  }

  Future<AccountAccess> require(
    DatabaseExecutor db, {
    Set<String> anyOf = const {},
  }) async {
    final access = await _load(db);
    if (access.user.mustChangePassword) {
      throw const MemberException('Bạn cần đổi mật khẩu trước khi tiếp tục.');
    }
    if (anyOf.isNotEmpty && !anyOf.any(access.allows)) {
      throw const MemberException(
        'Bạn không có quyền thực hiện chức năng này.',
      );
    }
    return access;
  }

  Future<AccountAccess> requireReaderScope(
    DatabaseExecutor db,
    int readerId, {
    required Set<String> staffPermissions,
    String? ownPermission,
  }) async {
    final access = await require(db);
    if (!access.role.isReader && staffPermissions.any(access.allows)) {
      return access;
    }
    if (access.user.readerId == readerId &&
        (ownPermission == null || access.allows(ownPermission))) {
      return access;
    }
    throw const MemberException(
      'Bạn chỉ được truy cập dữ liệu cá nhân được cấp quyền.',
    );
  }

  Future<T> run<T>(
    Future<T> Function(Transaction txn, AccountAccess access) operation, {
    Set<String> anyOf = const {},
  }) async {
    final db = await auth.database;
    return db.transaction(
      (txn) async => operation(txn, await require(txn, anyOf: anyOf)),
    );
  }
}

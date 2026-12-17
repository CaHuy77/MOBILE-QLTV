import '../../models/auth/permission.dart';
import '../../models/auth/role.dart';
import '../repositories/audit_repository.dart';
import '../repositories/permission_repository.dart';
import '../repositories/role_repository.dart';
import 'member_validation.dart';
import 'permission_service.dart';

class RoleService {
  final PermissionService permissions;
  final _roles = const RoleRepository();
  final _permissions = const PermissionRepository();
  final _audit = const AuditRepository();
  const RoleService(this.permissions);

  Future<List<Role>> list() => permissions.run(
    (txn, _) => _roles.list(txn),
    anyOf: {'USER_MANAGE', 'ROLE_MANAGE'},
  );

  Future<({List<Permission> catalog, Set<String> granted})> detail(int id) =>
      permissions.run(
        (txn, _) async => (
          catalog: await _permissions.catalog(txn),
          granted: await _permissions.forRole(txn, id),
        ),
        anyOf: {'ROLE_MANAGE'},
      );

  Future<void> update(int id, Set<String> codes) => permissions.run((
    txn,
    actor,
  ) async {
    final role = await _roles.find(txn, id);
    if (role == null) throw const MemberException('Không tìm thấy vai trò.');
    final catalog = await _permissions.catalog(txn);
    if (!catalog.map((item) => item.code).toSet().containsAll(codes) ||
        codes.any((code) => !PermissionService.canGrant(role, code))) {
      throw const MemberException('Có quyền không hợp lệ cho vai trò này.');
    }
    if (role.isAdmin &&
        !codes.containsAll(PermissionService.adminPermissions)) {
      throw const MemberException(
        'Không thể thu hồi quyền quản trị tài khoản hoặc phân quyền của ADMIN.',
      );
    }
    final before = await _permissions.forRole(txn, id);
    final added = codes.difference(before).toList()..sort();
    final removed = before.difference(codes).toList()..sort();
    if (added.isEmpty && removed.isEmpty) return;
    await _permissions.replace(
      txn,
      id,
      catalog.where((item) => codes.contains(item.code)),
    );
    await _audit.record(
      txn,
      actorId: actor.user.id!,
      action: 'ROLE_PERMISSIONS_UPDATE',
      entity: 'ROLE',
      entityId: id,
      description: 'Thêm ${added.join(', ')}. Thu hồi ${removed.join(', ')}.',
    );
  }, anyOf: {'ROLE_MANAGE'});
}

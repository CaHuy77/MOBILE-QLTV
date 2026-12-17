import 'package:flutter_test/flutter_test.dart';
import 'package:library_management/models/auth/permission.dart';
import 'package:library_management/models/auth/role.dart';
import 'package:library_management/models/auth/role_permission.dart';
import 'package:library_management/models/auth/user.dart';

void main() {
  test(
    'MD01 - User đọc UTC, trạng thái và liên kết nhưng không chuyên chở hash',
    () {
      final user = User.fromMap({
        'id': 1,
        'username': 'name',
        'full_name': 'Name',
        'role_id': 3,
        'reader_id': 4,
        'is_active': 0,
        'must_change_password': 1,
        'created_at': '2026-01-01 18:00:00',
        'last_login_at': '2026-02-01T01:00:00+07:00',
        'password_hash': 'secret-fixture',
      });
      expect(user.createdAt, DateTime.utc(2026, 1, 1, 18));
      expect(user.lastLoginAt, DateTime.utc(2026, 1, 31, 18));
      expect(user.hasLinkedReader, isTrue);
      expect(user.isDisabled, isTrue);
      expect(user.mustChangePassword, isTrue);
      expect(user.toMap(), isNot(contains('password_hash')));
    },
  );

  test('MD02 - Role, Permission và RolePermission giữ khóa và mã quyền', () {
    final role = Role.fromMap({
      'id': 1,
      'code': 'ADMIN',
      'name': 'Quản trị viên',
    });
    final permission = Permission.fromMap({
      'id': 2,
      'code': 'ROLE_MANAGE',
      'name': 'Quản lý phân quyền',
    });
    final link = RolePermission.fromMap({
      'role_id': role.id,
      'permission_id': permission.id,
    });
    expect(role.isAdmin, isTrue);
    expect(role.toMap()['code'], 'ADMIN');
    expect(permission.toMap()['code'], 'ROLE_MANAGE');
    expect(link.toMap(), {'role_id': 1, 'permission_id': 2});
  });
}

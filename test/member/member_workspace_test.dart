import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_management/backend/services/auth_service.dart';
import 'package:library_management/backend/services/permission_service.dart';
import 'package:library_management/frontend/screens/member/member_services.dart';
import 'package:library_management/frontend/screens/member/member_workspace.dart';
import 'package:library_management/models/auth/role.dart';
import 'package:library_management/models/auth/user.dart';

void main() {
  testWidgets(
    'UI01 - Đổi mật khẩu bắt buộc mở menu quyền và cho phép đăng xuất',
    (tester) async {
      final auth = _PreviewAuth();
      await tester.pumpWidget(
        MaterialApp(home: MemberWorkspace(services: _PreviewServices(auth))),
      );
      await tester.pumpAndSettle();

      final inputs = find.byType(TextFormField);
      await tester.enterText(inputs.at(0), 'admin');
      await tester.enterText(inputs.at(1), 'Initial test password');
      await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
      await tester.pumpAndSettle();

      expect(
        find.text('Bạn cần đổi mật khẩu trước khi tiếp tục.'),
        findsOneWidget,
      );
      expect(find.text('Quản lý tài khoản'), findsNothing);
      await tester.enterText(inputs.at(0), 'Initial test password');
      await tester.enterText(inputs.at(1), 'Changed test password');
      await tester.enterText(inputs.at(2), 'Changed test password');
      await tester.tap(find.widgetWithText(FilledButton, 'Lưu mật khẩu'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Quản trị thư viện V2'), findsOneWidget);
      expect(find.text('Quản lý tài khoản'), findsOneWidget);
      await tester.tap(find.byTooltip('Đăng xuất'));
      await tester.pumpAndSettle();
      expect(find.text('Đăng nhập V2'), findsOneWidget);
    },
  );
}

class _PreviewAuth extends AuthService {
  bool mustChange = true;

  User get user => User(
    id: 1,
    username: 'admin',
    fullName: 'Quản trị viên',
    roleId: 1,
    mustChangePassword: mustChange,
  );

  @override
  Future<bool> needsSetup() async => false;

  @override
  Future<User> login(String username, String password) async => user;

  @override
  Future<void> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    mustChange = false;
  }
}

class _PreviewPermissions extends PermissionService {
  final _PreviewAuth previewAuth;
  _PreviewPermissions(this.previewAuth) : super(previewAuth);

  @override
  Future<AccountAccess> access() async => AccountAccess(
    previewAuth.user,
    const Role(id: 1, code: 'ADMIN', name: 'Quản trị viên'),
    previewAuth.mustChange ? {} : {'USER_MANAGE'},
  );
}

class _PreviewServices extends MemberServices {
  final PermissionService _permissions;
  _PreviewServices(_PreviewAuth auth)
    : _permissions = _PreviewPermissions(auth),
      super(auth: auth);

  @override
  PermissionService get permissions => _permissions;
}

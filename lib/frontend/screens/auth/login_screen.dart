import 'package:flutter/material.dart';

import '../../../backend/services/legacy_auth_service.dart';
import '../../../backend/services/member_validation.dart';
import '../dashboard/dashboard_screen.dart';
import '../member/member_widgets.dart';
import '../member/member_workspace.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _legacy = LegacyAuthService();
  late Future<bool> _setup = _legacy.needsSetup();

  void _reload() => setState(() {
    _setup = _legacy.needsSetup();
  });

  @override
  Widget build(BuildContext context) => MemberLoad<bool>(
    future: _setup,
    retry: _reload,
    content: (needsSetup) => MemberForm(
      key: ValueKey(needsSetup),
      title: needsSetup ? 'Tạo tài khoản V1' : 'Đăng nhập',
      submitLabel: needsSetup ? 'Tạo tài khoản' : 'Đăng nhập',
      success: needsSetup ? 'Đã tạo tài khoản V1.' : null,
      fields: (f) => [
        f.field('user', 'Tài khoản', required: true),
        f.field('password', 'Mật khẩu', required: true, secret: true),
        if (needsSetup)
          f.field('confirm', 'Nhập lại mật khẩu', required: true, secret: true),
        TextButton.icon(
          onPressed: () =>
              openMemberPage<void>(context, const MemberWorkspace()),
          icon: const Icon(Icons.manage_accounts_outlined),
          label: const Text('Mở quản trị V2 (bản thử nghiệm)'),
        ),
      ],
      onSave: (f) async {
        if (needsSetup) {
          if (f['password'] != f['confirm']) {
            throw const MemberException('Mật khẩu nhập lại không khớp.');
          }
          await _legacy.setup(f['user'], f['password']);
        } else if (!await _legacy.login(f['user'], f['password'])) {
          throw const MemberException('Sai tên đăng nhập hoặc mật khẩu.');
        }
      },
      onDone: () {
        if (needsSetup) {
          _reload();
        } else {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const DashboardScreen()),
          );
        }
      },
    ),
  );
}

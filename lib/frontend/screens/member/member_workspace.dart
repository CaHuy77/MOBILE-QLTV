import 'package:flutter/material.dart';

import '../../../backend/services/member_validation.dart';
import '../../../backend/services/permission_service.dart';
import '../../../models/auth/user.dart';
import 'member_accounts.dart';
import 'member_readers.dart';
import 'member_roles.dart';
import 'member_services.dart';
import 'member_widgets.dart';

class MemberWorkspace extends StatefulWidget {
  final MemberServices? services;
  const MemberWorkspace({super.key, this.services});

  @override
  State<MemberWorkspace> createState() => _MemberWorkspaceState();
}

class _MemberWorkspaceState extends State<MemberWorkspace> {
  late final _services = widget.services ?? MemberServices();
  late Future<bool> _setup = _services.auth.needsSetup();
  Future<AccountAccess>? _access;
  var _signedIn = false;

  void _refresh() => setState(() {
    _access = _services.permissions.access();
  });

  void _signOut() {
    _services.auth.logout();
    setState(() {
      _signedIn = false;
      _access = null;
    });
  }

  @override
  void dispose() {
    _services.auth.logout();
    super.dispose();
  }

  Future<void> _open(Widget page) async {
    await openMemberPage<void>(context, page);
    if (mounted) _refresh();
  }

  Widget _signIn(bool needsSetup) => MemberForm(
    key: ValueKey(needsSetup),
    title: needsSetup ? 'Khởi tạo quản trị viên V2' : 'Đăng nhập V2',
    submitLabel: needsSetup ? 'Tạo quản trị viên' : 'Đăng nhập',
    success: needsSetup
        ? 'Đã tạo tài khoản admin. Hãy đăng nhập để đổi mật khẩu.'
        : null,
    fields: (f) => [
      if (needsSetup)
        const Text(
          'Tài khoản admin dùng mật khẩu khởi tạo bạn đặt tại đây. Hệ thống yêu cầu đổi mật khẩu sau khi đăng nhập.',
        )
      else
        f.field('username', 'Tên đăng nhập', required: true),
      f.field(
        'password',
        needsSetup ? 'Mật khẩu khởi tạo' : 'Mật khẩu',
        required: true,
        secret: true,
      ),
      if (needsSetup)
        f.field('confirm', 'Nhập lại mật khẩu', required: true, secret: true),
    ],
    onSave: (f) async {
      if (needsSetup) {
        _match(f['password'], f['confirm']);
        await _services.auth.setup(f['password']);
      } else {
        await _services.auth.login(f['username'], f['password']);
      }
    },
    onDone: () => setState(() {
      if (needsSetup) {
        _setup = _services.auth.needsSetup();
      } else {
        _signedIn = true;
        _access = _services.permissions.access();
      }
    }),
  );

  Widget _password({bool mandatory = false}) => MemberForm(
    title: 'Đổi mật khẩu',
    submitLabel: 'Lưu mật khẩu',
    success: 'Đã đổi mật khẩu.',
    actions: mandatory ? [_logoutButton()] : const [],
    fields: (f) => [
      if (mandatory) const Text('Bạn cần đổi mật khẩu trước khi tiếp tục.'),
      f.field('current', 'Mật khẩu hiện tại', required: true, secret: true),
      f.field('new', 'Mật khẩu mới', required: true, secret: true),
      f.field('confirm', 'Nhập lại mật khẩu mới', required: true, secret: true),
    ],
    onSave: (f) async {
      _match(f['new'], f['confirm']);
      await _services.auth.changePassword(f['current'], f['new']);
    },
    onDone: mandatory ? _refresh : null,
  );

  Widget _profile(User user) => MemberForm(
    title: 'Thông tin cá nhân',
    submitLabel: 'Lưu hồ sơ',
    success: 'Đã cập nhật hồ sơ.',
    initial: {
      'name': user.fullName,
      'email': user.email ?? '',
      'phone': user.phone ?? '',
    },
    fields: (f) => [
      Text('Tài khoản ${user.username}'),
      f.field('name', 'Họ tên', required: true),
      f.field('email', 'Email', keyboard: TextInputType.emailAddress),
      f.field('phone', 'Số điện thoại', keyboard: TextInputType.phone),
    ],
    onSave: (f) => _services.users.updateProfile(
      fullName: f['name'],
      email: f['email'],
      phone: f['phone'],
    ),
  );

  static void _match(String password, String confirmation) {
    if (password != confirmation) {
      throw const MemberException('Mật khẩu nhập lại không khớp.');
    }
  }

  Widget _logoutButton() => IconButton(
    onPressed: _signOut,
    icon: const Icon(Icons.logout),
    tooltip: 'Đăng xuất',
  );

  Widget _menu(AccountAccess access) {
    final user = access.user;
    Widget item(IconData icon, String name, Widget page) => Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(name),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _open(page),
      ),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(title: Text(user.fullName), subtitle: Text(access.role.name)),
        item(Icons.person_outline, 'Thông tin cá nhân', _profile(user)),
        item(Icons.password, 'Đổi mật khẩu', _password()),
        if (access.allows('USER_MANAGE'))
          item(
            Icons.manage_accounts_outlined,
            'Quản lý tài khoản',
            MemberAccounts(services: _services),
          ),
        if (access.allows('ROLE_MANAGE'))
          item(
            Icons.admin_panel_settings_outlined,
            'Vai trò và quyền hạn',
            MemberRoles(services: _services),
          ),
        if (access.allows('READER_VIEW') || access.allows('READER_MANAGE'))
          item(
            Icons.people_outline,
            'Quản lý độc giả',
            MemberReaders(services: _services),
          ),
        if (user.readerId case final id?)
          item(
            Icons.badge_outlined,
            'Hồ sơ độc giả của tôi',
            MemberReaderDetail(services: _services, id: id),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_signedIn) {
      return MemberLoad<bool>(
        future: _setup,
        retry: () => setState(() {
          _setup = _services.auth.needsSetup();
        }),
        content: _signIn,
      );
    }
    return MemberLoad<AccountAccess>(
      future: _access,
      retry: _signOut,
      content: (access) => access.user.mustChangePassword
          ? _password(mandatory: true)
          : Scaffold(
              appBar: AppBar(
                title: const Text('Quản trị thư viện V2'),
                centerTitle: true,
                actions: [_logoutButton()],
              ),
              body: _menu(access),
            ),
    );
  }
}

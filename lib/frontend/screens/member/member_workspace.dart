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
    title: needsSetup ? 'Khởi tạo quản trị viên' : 'Đăng nhập',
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

  Widget _menuItem({
    required IconData icon,
    required String title,
    required Widget page,
  }) => Card(
    clipBehavior: Clip.antiAlias,
    margin: const EdgeInsets.only(bottom: 10),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      leading: Icon(icon),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _open(page),
    ),
  );

  Widget _menu(AccountAccess access) {
    final user = access.user;
    final items = <Widget>[
      _menuItem(
        icon: Icons.person_outline,
        title: 'Thông tin cá nhân',
        page: _profile(user),
      ),
      _menuItem(icon: Icons.password, title: 'Đổi mật khẩu', page: _password()),
      if (access.allows('USER_MANAGE'))
        _menuItem(
          icon: Icons.manage_accounts_outlined,
          title: 'Quản lý tài khoản',
          page: MemberAccounts(services: _services),
        ),
      if (access.allows('ROLE_MANAGE'))
        _menuItem(
          icon: Icons.admin_panel_settings_outlined,
          title: 'Vai trò và quyền hạn',
          page: MemberRoles(services: _services),
        ),
      if (access.allows('READER_VIEW') || access.allows('READER_MANAGE'))
        _menuItem(
          icon: Icons.people_outline,
          title: 'Quản lý độc giả',
          page: MemberReaders(services: _services),
        ),
    ];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Card(
              margin: const EdgeInsets.only(bottom: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                title: Text(
                  user.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  access.role.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'Chức năng',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            ...items,
          ],
        ),
      ),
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
                title: const Text(
                  'Quản trị thư viện',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                centerTitle: false,
                actions: [_logoutButton()],
              ),
              body: _menu(access),
            ),
    );
  }
}

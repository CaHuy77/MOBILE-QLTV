import 'package:flutter/material.dart';

import '../../../backend/services/member_validation.dart';
import '../../../models/auth/role.dart';
import '../../../models/auth/user.dart';
import '../../../models/reader/reader.dart';
import '../../core/helpers.dart';
import '../../widgets/headbar.dart';
import 'member_services.dart';
import 'member_widgets.dart';

class MemberAccounts extends StatefulWidget {
  final MemberServices services;
  const MemberAccounts({super.key, required this.services});

  @override
  State<MemberAccounts> createState() => _MemberAccountsState();
}

class _MemberAccountsState extends State<MemberAccounts> {
  final _search = TextEditingController();
  int _role = 0;
  int _status = -1;
  late Future<({List<Role> roles, List<User> users})> _data = _load();

  Future<({List<Role> roles, List<User> users})> _load() async => (
    roles: await widget.services.roles.list(),
    users: await widget.services.users.list(
      search: _search.text,
      roleId: _role == 0 ? null : _role,
      active: _status == -1 ? null : _status == 1,
    ),
  );

  void _refresh() => setState(() {
    _data = _load();
  });

  Future<void> _open(Widget page) async {
    await openMemberPage<void>(context, page);
    if (mounted) _refresh();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MemberListPage(
    title: 'Quản lý tài khoản',
    add: () => _open(_AccountEditor(services: widget.services)),
    children: [
      MemberSearch(
        controller: _search,
        label: 'Tên đăng nhập, họ tên, email hoặc điện thoại',
        search: _refresh,
      ),
      MemberLoad(
        future: _data,
        retry: _refresh,
        content: (data) => Column(
          children: [
            DropdownButton<int>(
              isExpanded: true,
              value: _role,
              onChanged: (value) {
                _role = value!;
                _refresh();
              },
              items: [
                const DropdownMenuItem(value: 0, child: Text('Tất cả vai trò')),
                for (final role in data.roles)
                  DropdownMenuItem(value: role.id!, child: Text(role.name)),
              ],
            ),
            DropdownButton<int>(
              isExpanded: true,
              value: _status,
              onChanged: (value) {
                _status = value!;
                _refresh();
              },
              items: const [
                DropdownMenuItem(value: -1, child: Text('Tất cả trạng thái')),
                DropdownMenuItem(value: 1, child: Text('Hoạt động')),
                DropdownMenuItem(value: 0, child: Text('Đã khóa')),
              ],
            ),
            if (data.users.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Không tìm thấy tài khoản.'),
              ),
            for (final user in data.users)
              Card(
                child: ListTile(
                  title: Text(user.fullName),
                  subtitle: Text(
                    '${user.username} · ${data.roles.firstWhere((role) => role.id == user.roleId).name} · ${user.isActive ? 'Hoạt động' : 'Đã khóa'}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(
                    _AccountDetail(services: widget.services, id: user.id!),
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

class _AccountDetail extends StatefulWidget {
  final MemberServices services;
  final int id;
  const _AccountDetail({required this.services, required this.id});

  @override
  State<_AccountDetail> createState() => _AccountDetailState();
}

class _AccountDetailState extends State<_AccountDetail> {
  late Future<({User user, Role role, bool own})> _data = _load();
  bool _busy = false;

  Future<({User user, Role role, bool own})> _load() async {
    final user = await widget.services.users.detail(widget.id);
    final roles = await widget.services.roles.list();
    final actor = await widget.services.users.profile();
    return (
      user: user,
      role: roles.firstWhere((role) => role.id == user.roleId),
      own: actor.id == user.id,
    );
  }

  void _refresh() => setState(() {
    _data = _load();
  });

  Future<void> _open(Widget page) async {
    if (await openMemberPage<bool>(context, page) == true && mounted) {
      _refresh();
    }
  }

  Future<void> _switchAccess(User user) async {
    final locked = user.isActive;
    setState(() => _busy = true);
    try {
      await widget.services.users.setActive(widget.id, !locked);
      if (mounted) {
        showMessage(
          context,
          locked ? 'Đã khóa tài khoản.' : 'Đã mở khóa tài khoản.',
        );
        _refresh();
      }
    } catch (error) {
      if (mounted) showMessage(context, memberError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _reset() => MemberForm(
    title: 'Đặt lại mật khẩu',
    submitLabel: 'Đặt lại mật khẩu',
    success:
        'Đã cấp mật khẩu tạm thời. Tài khoản phải đổi mật khẩu khi đăng nhập.',
    fields: (f) => [
      f.field('password', 'Mật khẩu tạm thời', required: true, secret: true),
      f.field('confirm', 'Nhập lại mật khẩu', required: true, secret: true),
    ],
    onSave: (f) async {
      if (f['password'] != f['confirm']) {
        throw const MemberException('Mật khẩu nhập lại không khớp.');
      }
      await widget.services.users.resetPassword(widget.id, f['password']);
    },
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const HeadBar('Chi tiết tài khoản'),
    body: MemberLoad(
      future: _data,
      retry: _refresh,
      content: (data) {
        final user = data.user;
        final lastLogin = user.lastLoginAt
            ?.toLocal()
            .toString()
            .split('.')
            .first;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(
              title: Text(user.fullName),
              subtitle: Text('@${user.username}'),
            ),
            ListTile(
              title: const Text('Vai trò'),
              subtitle: Text(data.role.name),
            ),
            ListTile(
              title: const Text('Trạng thái'),
              subtitle: Text(user.isActive ? 'Hoạt động' : 'Đã khóa'),
            ),
            ListTile(
              title: const Text('Email'),
              subtitle: Text(user.email ?? 'Chưa cập nhật'),
            ),
            ListTile(
              title: const Text('Số điện thoại'),
              subtitle: Text(user.phone ?? 'Chưa cập nhật'),
            ),
            ListTile(
              title: const Text('Đăng nhập gần nhất'),
              subtitle: Text(lastLogin ?? 'Chưa ghi nhận'),
            ),
            if (data.role.isReader)
              ListTile(
                title: const Text('Hồ sơ độc giả'),
                subtitle: Text(
                  user.readerId == null ? 'Chưa liên kết' : '#${user.readerId}',
                ),
              ),
            if (user.mustChangePassword)
              const ListTile(title: Text('Yêu cầu đổi mật khẩu khi đăng nhập')),
            FilledButton(
              onPressed: () => _open(
                _AccountEditor(
                  services: widget.services,
                  user: user,
                  own: data.own,
                ),
              ),
              child: const Text('Chỉnh sửa'),
            ),
            if (!data.own) ...[
              OutlinedButton(
                onPressed: _busy ? null : () => _switchAccess(user),
                child: Text(
                  user.isActive ? 'Khóa tài khoản' : 'Mở khóa tài khoản',
                ),
              ),
              TextButton(
                onPressed: () => _open(_reset()),
                child: const Text('Đặt lại mật khẩu'),
              ),
            ],
            if (_busy) const LinearProgressIndicator(),
          ],
        );
      },
    ),
  );
}

class _AccountEditor extends StatefulWidget {
  final MemberServices services;
  final User? user;
  final bool own;
  const _AccountEditor({required this.services, this.user, this.own = false});

  @override
  State<_AccountEditor> createState() => _AccountEditorState();
}

class _AccountEditorState extends State<_AccountEditor> {
  late Future<({List<Role> roles, List<Reader>? readers})> _choices = _load();
  late int? _role = widget.user?.roleId;
  late int _reader = widget.user?.readerId ?? 0;

  Future<({List<Role> roles, List<Reader>? readers})> _load() async {
    final access = await widget.services.permissions.access();
    return (
      roles: await widget.services.roles.list(),
      readers: access.allows('READER_VIEW') || access.allows('READER_MANAGE')
          ? await widget.services.readers.list()
          : null,
    );
  }

  @override
  Widget build(BuildContext context) => MemberLoad(
    future: _choices,
    retry: () => setState(() {
      _choices = _load();
    }),
    content: (choices) {
      final user = widget.user;
      final chosen = choices.roles.firstWhere(
        (r) => r.id == (_role ?? choices.roles.last.id),
      );
      final readers = choices.readers;
      return MemberForm(
        title: user == null ? 'Thêm tài khoản' : 'Chỉnh sửa tài khoản',
        submitLabel: 'Lưu tài khoản',
        success: 'Đã lưu tài khoản.',
        initial: {
          'username': user?.username ?? '',
          'name': user?.fullName ?? '',
          'email': user?.email ?? '',
          'phone': user?.phone ?? '',
        },
        fields: (f) => [
          f.field('username', 'Tên đăng nhập', required: true),
          f.field('name', 'Họ tên', required: true),
          f.field('email', 'Email', keyboard: TextInputType.emailAddress),
          f.field('phone', 'Số điện thoại', keyboard: TextInputType.phone),
          InputDecorator(
            decoration: const InputDecoration(labelText: 'Vai trò'),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                isExpanded: true,
                value: chosen.id,
                onChanged: widget.own
                    ? null
                    : (value) => setState(() => _role = value),
                items: [
                  for (final role in choices.roles)
                    DropdownMenuItem(value: role.id!, child: Text(role.name)),
                ],
              ),
            ),
          ),
          if (chosen.isReader && readers != null)
            InputDecorator(
              decoration: const InputDecoration(labelText: 'Liên kết độc giả'),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  isExpanded: true,
                  value: _reader,
                  onChanged: (value) => setState(() => _reader = value!),
                  items: [
                    const DropdownMenuItem(
                      value: 0,
                      child: Text('Chưa liên kết'),
                    ),
                    for (final reader in readers)
                      DropdownMenuItem(
                        value: reader.id!,
                        child: Text(
                          '${reader.readerCode} · ${reader.name}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (user == null)
            f.field(
              'password',
              'Mật khẩu tạm thời',
              required: true,
              secret: true,
            ),
        ],
        onSave: (f) async {
          final draft = User(
            username: f['username'],
            fullName: f['name'],
            email: f['email'],
            phone: f['phone'],
            roleId: chosen.id!,
            readerId: chosen.isReader && _reader != 0 ? _reader : null,
          );
          if (user == null) {
            await widget.services.users.create(draft, f['password']);
          } else {
            await widget.services.users.update(user.id!, draft);
          }
        },
      );
    },
  );
}

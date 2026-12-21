import 'package:flutter/material.dart';

import '../../../backend/services/member_validation.dart';
import '../../../backend/services/permission_service.dart';
import '../../../database/database_dates.dart';
import '../../../models/auth/user.dart';
import '../../../models/reader/reader.dart';
import '../../core/helpers.dart';
import '../../widgets/headbar.dart';
import 'member_services.dart';
import 'member_widgets.dart';

String _day(DateTime? date) => date == null ? '' : DatabaseDates.day(date);

class MemberReaders extends StatefulWidget {
  final MemberServices services;
  const MemberReaders({super.key, required this.services});

  @override
  State<MemberReaders> createState() => _MemberReadersState();
}

class _MemberReadersState extends State<MemberReaders> {
  final _search = TextEditingController();
  int _status = -1;
  late Future<({List<Reader> readers, bool canEdit})> _data = _load();

  Future<({List<Reader> readers, bool canEdit})> _load() async => (
    readers: await widget.services.readers.list(
      search: _search.text,
      status: _status == -1 ? null : ReaderStatus.values[_status],
    ),
    canEdit: (await widget.services.permissions.access()).allows(
      'READER_MANAGE',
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
  Widget build(BuildContext context) => Scaffold(
    appBar: const HeadBar('Quản lý độc giả'),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            children: [
              MemberSearch(
                controller: _search,
                label: 'Mã, họ tên, điện thoại hoặc email',
                search: _refresh,
              ),
              DropdownButton<int>(
                isExpanded: true,
                value: _status,
                onChanged: (value) {
                  _status = value!;
                  _refresh();
                },
                items: [
                  const DropdownMenuItem(
                    value: -1,
                    child: Text('Tất cả trạng thái'),
                  ),
                  for (final status in ReaderStatus.values)
                    DropdownMenuItem(
                      value: status.index,
                      child: Text(readerStatus(status)),
                    ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: MemberLoad(
            future: _data,
            retry: _refresh,
            content: (data) => ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (data.canEdit)
                  FilledButton.icon(
                    onPressed: () =>
                        _open(_ReaderEditor(services: widget.services)),
                    icon: const Icon(Icons.person_add_alt_1),
                    label: const Text('Thêm độc giả'),
                  ),
                if (data.readers.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text('Không tìm thấy độc giả.')),
                  ),
                for (final reader in data.readers)
                  Card(
                    child: ListTile(
                      title: Text(reader.name),
                      subtitle: Text(
                        '${reader.readerCode} · ${readerStatus(reader.status)}${reader.isExpired ? ' · Hết hạn thẻ' : ''}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _open(
                        MemberReaderDetail(
                          services: widget.services,
                          id: reader.id!,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class MemberReaderDetail extends StatefulWidget {
  final MemberServices services;
  final int id;
  const MemberReaderDetail({
    super.key,
    required this.services,
    required this.id,
  });

  @override
  State<MemberReaderDetail> createState() => _MemberReaderDetailState();
}

class _MemberReaderDetailState extends State<MemberReaderDetail> {
  late Future<({Reader reader, AccountAccess access, List<User> accounts})>
  _data = _load();
  bool _busy = false;

  Future<({Reader reader, AccountAccess access, List<User> accounts})>
  _load() async {
    final reader = await widget.services.readers.detail(widget.id);
    final access = await widget.services.permissions.access();
    if (!access.allows('USER_MANAGE')) {
      return (reader: reader, access: access, accounts: <User>[]);
    }
    final roles = await widget.services.roles.list();
    final role = roles.firstWhere((role) => role.isReader);
    final accounts = await widget.services.users.list(roleId: role.id);
    return (
      reader: reader,
      access: access,
      accounts: accounts
          .where((u) => u.readerId == null || u.readerId == reader.id)
          .toList(),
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

  Future<void> _changeStatus(ReaderStatus status) async {
    setState(() => _busy = true);
    try {
      await widget.services.readers.setStatus(widget.id, status);
      if (mounted) {
        showMessage(context, 'Đã cập nhật trạng thái độc giả.');
        _refresh();
      }
    } catch (error) {
      if (mounted) showMessage(context, memberError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _renew() => MemberForm(
    title: 'Gia hạn thẻ độc giả',
    submitLabel: 'Gia hạn',
    success: 'Đã gia hạn thẻ.',
    fields: (f) => [
      f.field('expiry', 'Hạn thẻ mới', required: true, hint: 'YYYY-MM-DD'),
    ],
    onSave: (f) => widget.services.readers.renewCard(
      widget.id,
      MemberValidation.date(f['expiry'], 'Hạn thẻ mới')!,
    ),
  );

  Widget _link(List<User> candidates, User? current) => _ReaderLink(
    services: widget.services,
    readerId: widget.id,
    candidates: candidates,
    current: current,
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const HeadBar('Chi tiết độc giả'),
    body: MemberLoad(
      future: _data,
      retry: _refresh,
      content: (data) {
        final reader = data.reader;
        final current = data.accounts
            .where((account) => account.readerId == reader.id)
            .firstOrNull;
        Widget row(String title, String? value) => ListTile(
          title: Text(title),
          subtitle: Text(
            value == null || value.isEmpty ? 'Chưa cập nhật' : value,
          ),
        );
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(
              title: Text(reader.name),
              subtitle: Text(reader.readerCode),
            ),
            row('Trạng thái', readerStatus(reader.status)),
            row('Số điện thoại', reader.phone),
            row('Email', reader.email),
            row('Địa chỉ', reader.address),
            row('Ngày sinh', _day(reader.dateOfBirth)),
            row('Ngày đăng ký', _day(reader.registeredAt)),
            row('Ngày hết hạn', _day(reader.expiredAt)),
            row(
              'Điều kiện thẻ',
              reader.canBorrow
                  ? 'Đủ điều kiện cơ bản để mượn'
                  : reader.isExpired
                  ? 'Đã hết hạn'
                  : 'Chưa đủ điều kiện mượn',
            ),
            if (data.access.allows('READER_MANAGE')) ...[
              FilledButton(
                onPressed: () => _open(
                  _ReaderEditor(services: widget.services, reader: reader),
                ),
                child: const Text('Chỉnh sửa'),
              ),
              OutlinedButton(
                onPressed: () => _open(_renew()),
                child: const Text('Gia hạn thẻ'),
              ),
              PopupMenuButton<ReaderStatus>(
                enabled: !_busy,
                onSelected: _changeStatus,
                itemBuilder: (_) => [
                  for (final status in ReaderStatus.values.where(
                    (status) => status != reader.status,
                  ))
                    PopupMenuItem(
                      value: status,
                      child: Text(readerStatus(status)),
                    ),
                ],
                child: const Center(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Đổi trạng thái'),
                  ),
                ),
              ),
            ],
            if (data.access.allows('USER_MANAGE')) ...[
              row('Tài khoản liên kết', current?.username),
              OutlinedButton(
                onPressed: () => _open(_link(data.accounts, current)),
                child: const Text('Liên kết tài khoản'),
              ),
            ],
            if (_busy) const LinearProgressIndicator(),
          ],
        );
      },
    ),
  );
}

class _ReaderEditor extends StatelessWidget {
  final MemberServices services;
  final Reader? reader;
  const _ReaderEditor({required this.services, this.reader});

  @override
  Widget build(BuildContext context) => MemberForm(
    title: reader == null ? 'Thêm độc giả' : 'Chỉnh sửa độc giả',
    submitLabel: 'Lưu độc giả',
    success: 'Đã lưu hồ sơ độc giả.',
    initial: {
      'code': reader?.readerCode ?? '',
      'name': reader?.name ?? '',
      'phone': reader?.phone ?? '',
      'email': reader?.email ?? '',
      'address': reader?.address ?? '',
      'birth': _day(reader?.dateOfBirth),
      'registered': _day(
        reader == null ? DateTime.now() : reader!.registeredAt,
      ),
      'expiry': _day(reader?.expiredAt),
    },
    fields: (f) => [
      f.field(
        'code',
        'Mã độc giả',
        hint: 'Để trống để cấp mã tự động khi thêm',
      ),
      f.field('name', 'Họ tên', required: true),
      f.field(
        'phone',
        'Số điện thoại',
        required: true,
        keyboard: TextInputType.phone,
      ),
      f.field('email', 'Email', keyboard: TextInputType.emailAddress),
      f.field('address', 'Địa chỉ'),
      f.field('birth', 'Ngày sinh', hint: 'YYYY-MM-DD'),
      f.field('registered', 'Ngày đăng ký', hint: 'YYYY-MM-DD'),
      f.field(
        'expiry',
        'Ngày hết hạn',
        required: reader == null,
        hint: 'YYYY-MM-DD',
      ),
    ],
    onSave: (f) async {
      final draft = Reader(
        readerCode: f['code'],
        name: f['name'],
        phone: f['phone'],
        email: f['email'],
        address: f['address'],
        dateOfBirth: MemberValidation.date(f['birth'], 'Ngày sinh'),
        registeredAt: MemberValidation.date(f['registered'], 'Ngày đăng ký'),
        expiredAt: MemberValidation.date(f['expiry'], 'Ngày hết hạn'),
      );
      final editing = reader;
      if (editing == null) {
        await services.readers.create(draft);
      } else {
        await services.readers.update(editing.id!, draft);
      }
    },
  );
}

class _ReaderLink extends StatefulWidget {
  final MemberServices services;
  final int readerId;
  final List<User> candidates;
  final User? current;
  const _ReaderLink({
    required this.services,
    required this.readerId,
    required this.candidates,
    this.current,
  });

  @override
  State<_ReaderLink> createState() => _ReaderLinkState();
}

class _ReaderLinkState extends State<_ReaderLink> {
  late int _selection = widget.current?.id ?? 0;

  @override
  Widget build(BuildContext context) => MemberForm(
    title: 'Liên kết tài khoản',
    submitLabel: 'Lưu liên kết',
    success: 'Đã cập nhật liên kết.',
    fields: (_) => [
      if (widget.candidates.isEmpty)
        const Text('Chưa có tài khoản Độc giả để liên kết.'),
      if (widget.current != null)
        const Text('Bạn có thể gỡ liên kết hiện tại rồi chọn tài khoản khác.'),
      DropdownButton<int>(
        isExpanded: true,
        value: _selection,
        onChanged: (value) => setState(() => _selection = value!),
        items: [
          const DropdownMenuItem(value: 0, child: Text('Chưa liên kết')),
          for (final user in widget.candidates.where(
            (user) => widget.current == null || user.id == widget.current!.id,
          ))
            DropdownMenuItem(value: user.id!, child: Text(user.username)),
        ],
      ),
    ],
    onSave: (_) async {
      final current = widget.current;
      if (_selection == 0 && current != null) {
        await widget.services.users.linkReader(current.id!, null);
      } else if (_selection != 0) {
        await widget.services.users.linkReader(_selection, widget.readerId);
      }
    },
  );
}

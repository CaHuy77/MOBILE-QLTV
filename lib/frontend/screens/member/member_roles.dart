import 'package:flutter/material.dart';

import '../../../backend/services/permission_service.dart';
import '../../../models/auth/permission.dart';
import '../../../models/auth/role.dart';
import '../../widgets/headbar.dart';
import 'member_services.dart';
import 'member_widgets.dart';

class MemberRoles extends StatefulWidget {
  final MemberServices services;
  const MemberRoles({super.key, required this.services});

  @override
  State<MemberRoles> createState() => _MemberRolesState();
}

class _MemberRolesState extends State<MemberRoles> {
  late Future<List<Role>> _roles = widget.services.roles.list();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const HeadBar('Vai trò và quyền hạn'),
    body: MemberLoad(
      future: _roles,
      retry: () => setState(() {
        _roles = widget.services.roles.list();
      }),
      content: (roles) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (roles.isEmpty) const Center(child: Text('Chưa có vai trò.')),
          for (final role in roles)
            Card(
              child: ListTile(
                title: Text(role.name),
                subtitle: Text(role.description ?? role.code),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openMemberPage<void>(
                  context,
                  _RoleEditor(services: widget.services, role: role),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _RoleEditor extends StatefulWidget {
  final MemberServices services;
  final Role role;
  const _RoleEditor({required this.services, required this.role});

  @override
  State<_RoleEditor> createState() => _RoleEditorState();
}

class _RoleEditorState extends State<_RoleEditor> {
  late Future<({List<Permission> catalog, Set<String> granted})> _data =
      _load();
  final _granted = <String>{};

  Future<({List<Permission> catalog, Set<String> granted})> _load() async {
    final result = await widget.services.roles.detail(widget.role.id!);
    _granted
      ..clear()
      ..addAll(result.granted);
    return result;
  }

  @override
  Widget build(BuildContext context) => MemberLoad(
    future: _data,
    retry: () => setState(() {
      _data = _load();
    }),
    content: (data) => MemberForm(
      title: widget.role.name,
      submitLabel: 'Lưu quyền hạn',
      success: 'Đã lưu quyền hạn.',
      fields: (_) => [
        for (final permission in data.catalog)
          CheckboxListTile(
            title: Text(permission.name),
            subtitle: Text(permission.code),
            value: _granted.contains(permission.code),
            onChanged:
                !PermissionService.canGrant(widget.role, permission.code) ||
                    (widget.role.isAdmin &&
                        PermissionService.adminPermissions.contains(
                          permission.code,
                        ))
                ? null
                : (checked) {
                    setState(() {
                      if (checked == true) {
                        _granted.add(permission.code);
                      } else {
                        _granted.remove(permission.code);
                      }
                    });
                  },
          ),
      ],
      onSave: (_) =>
          widget.services.roles.update(widget.role.id!, {..._granted}),
    ),
  );
}

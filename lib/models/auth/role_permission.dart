class RolePermission {
  final int roleId;
  final int permissionId;

  const RolePermission({required this.roleId, required this.permissionId});

  factory RolePermission.fromMap(Map<String, dynamic> map) {
    return RolePermission(
      roleId: map['role_id'] as int,
      permissionId: map['permission_id'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {'role_id': roleId, 'permission_id': permissionId};
  }
}

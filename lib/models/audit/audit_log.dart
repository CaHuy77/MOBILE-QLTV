class AuditLog {
  final int? id;

  final int? userId;

  final String action;
  final String entityType;
  final int? entityId;

  final String? description;
  final DateTime? createdAt;

  const AuditLog({
    this.id,
    this.userId,
    required this.action,
    required this.entityType,
    this.entityId,
    this.description,
    this.createdAt,
  });

  factory AuditLog.fromMap(Map<String, dynamic> map) {
    return AuditLog(
      id: map['id'] as int?,
      userId: map['user_id'] as int?,
      action: map['action'] as String,
      entityType: map['entity_type'] as String,
      entityId: map['entity_id'] as int?,
      description: map['description'] as String?,
      createdAt: _parseDate(map['created_at']),
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;

    final text = value as String;

    final sqliteFormat = RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$');

    return DateTime.parse(sqliteFormat.hasMatch(text) ? '${text}Z' : text);
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'action': action,
      'entity_type': entityType,
      'entity_id': entityId,
      'description': description,
      if (createdAt != null) 'created_at': createdAt!.toUtc().toIso8601String(),
    };
  }

  bool get isSystemAction => userId == null;
}

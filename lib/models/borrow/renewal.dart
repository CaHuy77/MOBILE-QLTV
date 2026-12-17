class Renewal {
  final int? id;

  final int borrowDetailId;

  final DateTime oldDueDate;
  final DateTime newDueDate;

  final int renewedBy;
  final DateTime? renewedAt;

  final String? reason;

  const Renewal({
    this.id,
    required this.borrowDetailId,
    required this.oldDueDate,
    required this.newDueDate,
    required this.renewedBy,
    this.renewedAt,
    this.reason,
  });

  factory Renewal.fromMap(Map<String, dynamic> map) {
    return Renewal(
      id: map['id'] as int?,
      borrowDetailId: map['borrow_detail_id'] as int,
      oldDueDate: DateTime.parse(map['old_due_date'] as String),
      newDueDate: DateTime.parse(map['new_due_date'] as String),
      renewedBy: map['renewed_by'] as int,
      renewedAt: _parseDate(map['renewed_at']),
      reason: map['reason'] as String?,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;

    final text = value as String;

    final sqliteFormat = RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$');

    return DateTime.parse(sqliteFormat.hasMatch(text) ? '${text}Z' : text);
  }

  static String _dateOnly(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'borrow_detail_id': borrowDetailId,
      'old_due_date': _dateOnly(oldDueDate),
      'new_due_date': _dateOnly(newDueDate),
      'renewed_by': renewedBy,
      if (renewedAt != null) 'renewed_at': renewedAt!.toUtc().toIso8601String(),
      'reason': reason,
    };
  }

  int get extendedDays {
    final oldDay = DateTime.utc(
      oldDueDate.year,
      oldDueDate.month,
      oldDueDate.day,
    );

    final newDay = DateTime.utc(
      newDueDate.year,
      newDueDate.month,
      newDueDate.day,
    );

    return newDay.difference(oldDay).inDays;
  }

  bool get isValid => extendedDays > 0;
}

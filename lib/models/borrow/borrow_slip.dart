class BorrowSlip {
  final int? id;
  final String slipCode;

  final int readerId;
  final int? createdBy;

  final DateTime? borrowedAt;
  final String? notes;

  const BorrowSlip({
    this.id,
    required this.slipCode,
    required this.readerId,
    this.createdBy,
    this.borrowedAt,
    this.notes,
  });

  factory BorrowSlip.fromMap(Map<String, dynamic> map) {
    return BorrowSlip(
      id: map['id'] as int?,
      slipCode: map['slip_code'] as String,
      readerId: map['reader_id'] as int,
      createdBy: map['created_by'] as int?,
      borrowedAt: _parseDate(map['borrowed_at']),
      notes: map['notes'] as String?,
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
      'slip_code': slipCode,
      'reader_id': readerId,
      'created_by': createdBy,
      'borrowed_at': borrowedAt?.toUtc().toIso8601String(),
      'notes': notes,
    };
  }
}

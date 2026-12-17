enum FineType {
  overdue,
  damaged,
  lost;

  String get databaseValue => name.toUpperCase();

  static FineType fromValue(String value) {
    return FineType.values.firstWhere((type) => type.databaseValue == value);
  }
}

class Fine {
  final int? id;

  final int borrowDetailId;
  final FineType fineType;

  final int amount;
  final String? reason;

  final int? createdBy;
  final DateTime? createdAt;

  const Fine({
    this.id,
    required this.borrowDetailId,
    required this.fineType,
    required this.amount,
    this.reason,
    this.createdBy,
    this.createdAt,
  });

  factory Fine.fromMap(Map<String, dynamic> map) {
    return Fine(
      id: map['id'] as int?,
      borrowDetailId: map['borrow_detail_id'] as int,
      fineType: FineType.fromValue(map['fine_type'] as String),
      amount: map['amount'] as int,
      reason: map['reason'] as String?,
      createdBy: map['created_by'] as int?,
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
      'borrow_detail_id': borrowDetailId,
      'fine_type': fineType.databaseValue,
      'amount': amount,
      'reason': reason,
      'created_by': createdBy,
      if (createdAt != null) 'created_at': createdAt!.toUtc().toIso8601String(),
    };
  }

  bool get isOverdueFine => fineType == FineType.overdue;

  bool get isDamagedFine => fineType == FineType.damaged;

  bool get isLostFine => fineType == FineType.lost;

  bool get isValid => amount > 0;
}

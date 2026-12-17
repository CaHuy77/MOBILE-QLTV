import '../book/book_copy.dart';

enum BorrowStatus {
  borrowing,
  returned,
  lost;

  String get databaseValue => name.toUpperCase();

  static BorrowStatus fromValue(String value) {
    return BorrowStatus.values.firstWhere(
      (status) => status.databaseValue == value,
    );
  }
}

class BorrowDetail {
  final int? id;

  final int slipId;
  final int copyId;

  final DateTime dueDate;
  final DateTime? returnDate;

  final int? returnedBy;

  final BorrowStatus status;
  final BookCondition? conditionOnReturn;

  const BorrowDetail({
    this.id,
    required this.slipId,
    required this.copyId,
    required this.dueDate,
    this.returnDate,
    this.returnedBy,
    this.status = BorrowStatus.borrowing,
    this.conditionOnReturn,
  });

  factory BorrowDetail.fromMap(Map<String, dynamic> map) {
    return BorrowDetail(
      id: map['id'] as int?,
      slipId: map['slip_id'] as int,
      copyId: map['copy_id'] as int,
      dueDate: DateTime.parse(map['due_date'] as String),
      returnDate: _parseDate(map['return_date']),
      returnedBy: map['returned_by'] as int?,
      status: BorrowStatus.fromValue(map['status'] as String),
      conditionOnReturn: map['condition_on_return'] == null
          ? null
          : BookCondition.fromValue(map['condition_on_return'] as String),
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
      'slip_id': slipId,
      'copy_id': copyId,
      'due_date': _dateOnly(dueDate),
      'return_date': returnDate?.toUtc().toIso8601String(),
      'returned_by': returnedBy,
      'status': status.databaseValue,
      'condition_on_return': conditionOnReturn?.databaseValue,
    };
  }

  bool get isBorrowing => status == BorrowStatus.borrowing;

  bool get isReturned => status == BorrowStatus.returned;

  bool get isLost => status == BorrowStatus.lost;

  int get overdueDays {
    if (!isBorrowing && !isReturned) return 0;

    final reference = isReturned ? returnDate?.toLocal() : DateTime.now();

    if (reference == null) return 0;

    final referenceDay = DateTime.utc(
      reference.year,
      reference.month,
      reference.day,
    );

    final dueDay = DateTime.utc(dueDate.year, dueDate.month, dueDate.day);

    final days = referenceDay.difference(dueDay).inDays;

    return days > 0 ? days : 0;
  }

  bool get isOverdue => isBorrowing && overdueDays > 0;
}

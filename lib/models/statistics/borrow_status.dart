import '../borrow/borrow_detail.dart' as detail;

enum BorrowDisplayStatus {
  borrowing,
  returned,
  lost,
  overdue;

  String get databaseValue => name.toUpperCase();

  static BorrowDisplayStatus fromValue(String value) {
    return BorrowDisplayStatus.values.firstWhere(
      (status) => status.databaseValue == value,
    );
  }
}

class BorrowStatus {
  final int borrowDetailId;
  final int slipId;
  final String slipCode;

  final int readerId;
  final String readerName;

  final int bookId;
  final String bookTitle;
  final String copyCode;

  final DateTime? borrowedAt;
  final DateTime dueDate;
  final DateTime? returnDate;

  final detail.BorrowStatus status;
  final BorrowDisplayStatus displayStatus;

  const BorrowStatus({
    required this.borrowDetailId,
    required this.slipId,
    required this.slipCode,
    required this.readerId,
    required this.readerName,
    required this.bookId,
    required this.bookTitle,
    required this.copyCode,
    this.borrowedAt,
    required this.dueDate,
    this.returnDate,
    required this.status,
    required this.displayStatus,
  });

  factory BorrowStatus.fromMap(Map<String, dynamic> map) {
    return BorrowStatus(
      borrowDetailId: map['borrow_detail_id'] as int,
      slipId: map['slip_id'] as int,
      slipCode: map['slip_code'] as String,
      readerId: map['reader_id'] as int,
      readerName: map['reader_name'] as String,
      bookId: map['book_id'] as int,
      bookTitle: map['book_title'] as String,
      copyCode: map['copy_code'] as String,
      borrowedAt: _parseDate(map['borrowed_at']),
      dueDate: DateTime.parse(map['due_date'] as String),
      returnDate: _parseDate(map['return_date']),
      status: detail.BorrowStatus.fromValue(map['status'] as String),
      displayStatus: BorrowDisplayStatus.fromValue(
        map['display_status'] as String,
      ),
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;

    final text = value as String;

    final sqliteFormat = RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$');

    return DateTime.parse(sqliteFormat.hasMatch(text) ? '${text}Z' : text);
  }

  bool get isOverdue => displayStatus == BorrowDisplayStatus.overdue;

  bool get isBorrowing => status == detail.BorrowStatus.borrowing;

  bool get isReturned => status == detail.BorrowStatus.returned;

  bool get isLost => status == detail.BorrowStatus.lost;
}

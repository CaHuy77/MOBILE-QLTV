import 'borrow_status.dart';

class ReaderHistory {
  final BorrowStatus borrow;

  final int totalFine;
  final int renewalCount;

  const ReaderHistory({
    required this.borrow,
    required this.totalFine,
    required this.renewalCount,
  });

  factory ReaderHistory.fromMap(Map<String, dynamic> map) {
    return ReaderHistory(
      borrow: BorrowStatus.fromMap(map),
      totalFine: map['total_fine'] as int,
      renewalCount: map['renewal_count'] as int,
    );
  }

  int get readerId => borrow.readerId;

  String get readerName => borrow.readerName;

  String get bookTitle => borrow.bookTitle;

  DateTime? get borrowedAt => borrow.borrowedAt;

  DateTime get dueDate => borrow.dueDate;

  DateTime? get returnDate => borrow.returnDate;

  bool get hasFine => totalFine > 0;

  bool get hasRenewal => renewalCount > 0;

  bool get isReturned => borrow.isReturned;

  bool get isOverdue => borrow.isOverdue;
}

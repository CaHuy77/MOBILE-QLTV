import 'borrow_status.dart';
import '../../database/database_config.dart';

class OverdueBook {
  final BorrowStatus borrow;
  final int overdueDays;

  const OverdueBook({required this.borrow, required this.overdueDays});

  factory OverdueBook.fromMap(Map<String, dynamic> map) {
    return OverdueBook(
      borrow: BorrowStatus.fromMap(map),
      overdueDays: map['overdue_days'] as int,
    );
  }

  int get borrowDetailId => borrow.borrowDetailId;

  int get readerId => borrow.readerId;

  String get readerName => borrow.readerName;

  String get bookTitle => borrow.bookTitle;

  String get copyCode => borrow.copyCode;

  DateTime get dueDate => borrow.dueDate;

  int get estimatedFine => overdueDays * DatabaseConfig.overdueFinePerDay;
}

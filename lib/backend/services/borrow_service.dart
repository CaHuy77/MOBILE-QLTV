import '../../models/borrow_slip.dart';
import '../repositories/borrow_repository.dart';

class BorrowService {
  static const finePerDay = 5000;
  final _repo = BorrowRepository();

  Future<List<BorrowSlip>> getAll() => _repo.getAll();

  int calculateFine(DateTime due) {
    final now = DateTime.now();
    final days = DateTime.utc(now.year, now.month, now.day)
        .difference(DateTime.utc(due.year, due.month, due.day))
        .inDays;
    return days > 0 ? days * finePerDay : 0;
  }

  Future<void> borrow(int readerId, int bookId, int days) =>
      _repo.borrow(readerId, bookId, DateTime.now().add(Duration(days: days)));

  Future<void> giveBack(BorrowSlip slip) =>
      _repo.giveBack(slip, calculateFine(slip.dueDate));
}

import '../../database/database.dart';
import '../../models/borrow_slip.dart';

class BorrowRepository {
  Future<List<BorrowSlip>> getAll() async {
    final db = await AppDatabase.instance;
    final rows = await db.rawQuery('''
      SELECT s.*, r.name, b.title FROM borrow_slips s
      JOIN readers r ON r.id = s.reader_id
      JOIN books b ON b.id = s.book_id
      ORDER BY s.return_date IS NOT NULL, s.due_date''');
    return rows.map(BorrowSlip.fromMap).toList();
  }

  Future<void> borrow(int readerId, int bookId, DateTime due) async {
    final db = await AppDatabase.instance;
    await db.transaction((txn) async {
      final changed = await txn.rawUpdate(
          'UPDATE books SET available = available - 1 WHERE id = ? AND available > 0',
          [bookId]);
      if (changed == 0) throw Exception('Sách đã hết');
      await txn.insert('borrow_slips', {
        'reader_id': readerId,
        'book_id': bookId,
        'due_date': due.toIso8601String(),
      });
    });
  }

  Future<void> giveBack(BorrowSlip slip, int fine) async {
    final db = await AppDatabase.instance;
    await db.transaction((txn) async {
      final changed = await txn.update(
          'borrow_slips',
          {'return_date': DateTime.now().toIso8601String(), 'fine': fine},
          where: 'id = ? AND return_date IS NULL',
          whereArgs: [slip.id]);
      if (changed == 0) return;
      await txn.rawUpdate(
          'UPDATE books SET available = available + 1 WHERE id = ?', [slip.bookId]);
    });
  }
}

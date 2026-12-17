import '../../database/database.dart';
import '../../models/book.dart';

class BookRepository {
  Future<List<Book>> getAll([String keyword = '']) async {
    final db = await AppDatabase.instance;
    final rows = await db.query('books',
        where: 'title LIKE ? OR author LIKE ?',
        whereArgs: ['%$keyword%', '%$keyword%'],
        orderBy: 'title');
    return rows.map(Book.fromMap).toList();
  }

  Future<void> save(Book book) async {
    final db = await AppDatabase.instance;
    if (book.id == null) {
      await db.insert('books', book.toMap());
    } else {
      await db.update('books', book.toMap(), where: 'id = ?', whereArgs: [book.id]);
    }
  }

  Future<void> delete(int id) async {
    final db = await AppDatabase.instance;
    await db.delete('books', where: 'id = ?', whereArgs: [id]);
  }
}

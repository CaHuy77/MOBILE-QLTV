import '../../database/database.dart';
import '../../models/reader.dart';

class ReaderRepository {
  Future<List<Reader>> getAll() async {
    final db = await AppDatabase.instance;
    final rows = await db.query('readers', orderBy: 'name');
    return rows.map(Reader.fromMap).toList();
  }

  Future<void> save(Reader reader) async {
    final db = await AppDatabase.instance;
    if (reader.id == null) {
      await db.insert('readers', reader.toMap());
    } else {
      await db.update('readers', reader.toMap(), where: 'id = ?', whereArgs: [reader.id]);
    }
  }

  Future<void> delete(int id) async {
    final db = await AppDatabase.instance;
    await db.delete('readers', where: 'id = ?', whereArgs: [id]);
  }
}

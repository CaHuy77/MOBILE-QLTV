import '../../database/database.dart';
import '../../database/database_dates.dart';
import '../../models/reader.dart';
import 'reader_v2_repository.dart';

class ReaderRepository {
  final _readerCodes = const ReaderV2Repository();

  Future<List<Reader>> getAll() async {
    final db = await AppDatabase.instance;
    final rows = await db.query('readers', orderBy: 'name');
    return rows.map(Reader.fromMap).toList();
  }

  Future<void> save(Reader reader) async {
    final db = await AppDatabase.instance;
    await db.transaction((txn) async {
      if (reader.id == null) {
        await txn.insert('readers', {
          'reader_code': await _readerCodes.nextCode(txn),
          'name': reader.name,
          'phone': reader.phone,
          'registered_at': DatabaseDates.day(DateTime.now()),
        });
      } else {
        await txn.update(
          'readers',
          {
            'name': reader.name,
            'phone': reader.phone,
            'updated_at': DatabaseDates.nowUtc(),
          },
          where: 'id = ?',
          whereArgs: [reader.id],
        );
      }
    });
  }

  Future<void> delete(int id) async {
    final db = await AppDatabase.instance;
    await db.delete('readers', where: 'id = ?', whereArgs: [id]);
  }
}

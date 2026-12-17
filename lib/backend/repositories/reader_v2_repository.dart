import 'package:sqflite/sqflite.dart';

import '../../models/reader/reader.dart';

class ReaderV2Repository {
  const ReaderV2Repository();

  Future<Reader?> find(DatabaseExecutor db, int id) async {
    final rows = await db.query('readers', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Reader.fromMap(rows.single);
  }

  Future<List<Reader>> list(
    DatabaseExecutor db, {
    String search = '',
    ReaderStatus? status,
  }) async {
    final rows = await db.query(
      'readers',
      where: status == null ? null : 'status = ?',
      whereArgs: status == null ? null : [status.databaseValue],
      orderBy: 'name COLLATE NOCASE, id',
    );
    final needle = search.trim().toLowerCase();
    return rows
        .map(Reader.fromMap)
        .where(
          (r) => [r.readerCode, r.name, r.phone, r.email]
              .whereType<String>()
              .any((text) => text.toLowerCase().contains(needle)),
        )
        .toList();
  }

  Future<bool> hasCode(DatabaseExecutor db, String code, {int? except}) async {
    final rows = await db.query(
      'readers',
      columns: ['id'],
      where:
          'reader_code = ? COLLATE NOCASE${except == null ? '' : ' AND id != ?'}',
      whereArgs: [code, ?except],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<String> nextCode(DatabaseExecutor db) async {
    final rows = await db.rawQuery(
      'SELECT seq FROM sqlite_sequence WHERE name = ?',
      ['readers'],
    );
    var number = (Sqflite.firstIntValue(rows) ?? 0) + 1;
    var code = 'DG${number.toString().padLeft(6, '0')}';
    while (await hasCode(db, code)) {
      number++;
      code = 'DG${number.toString().padLeft(6, '0')}';
    }
    return code;
  }
}

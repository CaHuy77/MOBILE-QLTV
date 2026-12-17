import 'package:sqflite/sqflite.dart';

class ReaderSchema {
  ReaderSchema._();

  static Future<void> create(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE readers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        reader_code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        phone TEXT NOT NULL,
        email TEXT,
        address TEXT,
        date_of_birth TEXT,
        registered_at TEXT DEFAULT (DATE('now', 'localtime')),
        expired_at TEXT,
        status TEXT NOT NULL DEFAULT 'ACTIVE'
          CHECK(status IN ('ACTIVE', 'SUSPENDED', 'INACTIVE')),
        created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
      )
    ''');
  }
}

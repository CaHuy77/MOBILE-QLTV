import 'package:sqflite/sqflite.dart';

class AuditSchema {
  AuditSchema._();

  static Future<void> create(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE audit_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,

        user_id INTEGER,

        action TEXT NOT NULL,
        entity_type TEXT NOT NULL,
        entity_id INTEGER,

        description TEXT,

        created_at TEXT NOT NULL
          DEFAULT CURRENT_TIMESTAMP,

        FOREIGN KEY (user_id)
          REFERENCES users(id)
          ON DELETE RESTRICT
      )
    ''');
  }
}

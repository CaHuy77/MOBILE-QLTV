import 'package:sqflite/sqflite.dart';

class FineSchema {
  FineSchema._();

  static Future<void> create(DatabaseExecutor db) async {
    await _createFines(db);
    await _createFinePayments(db);
  }

  // 1. Quan ly tien phat
  static Future<void> _createFines(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE fines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,

        borrow_detail_id INTEGER NOT NULL,

        fine_type TEXT NOT NULL
          CHECK(fine_type IN (
            'OVERDUE',
            'DAMAGED',
            'LOST'
          )),

        amount INTEGER NOT NULL
          CHECK(typeof(amount) = 'integer' AND amount > 0),

        reason TEXT,

        created_by INTEGER,

        created_at TEXT NOT NULL
          DEFAULT CURRENT_TIMESTAMP,

        UNIQUE (borrow_detail_id, fine_type),

        FOREIGN KEY (borrow_detail_id)
          REFERENCES borrow_details(id)
          ON DELETE RESTRICT,

        FOREIGN KEY (created_by)
          REFERENCES users(id)
          ON DELETE RESTRICT
      )
    ''');
  }

  // 2. Quan ly thanh toan tien phat
  static Future<void> _createFinePayments(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE fine_payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,

        fine_id INTEGER NOT NULL,

        amount INTEGER NOT NULL
          CHECK(typeof(amount) = 'integer' AND amount > 0),

        payment_method TEXT NOT NULL DEFAULT 'CASH'
          CHECK(payment_method IN (
            'CASH',
            'BANK_TRANSFER',
            'OTHER'
          )),

        paid_at TEXT NOT NULL
          DEFAULT CURRENT_TIMESTAMP,

        received_by INTEGER NOT NULL,

        notes TEXT,

        FOREIGN KEY (fine_id)
          REFERENCES fines(id)
          ON DELETE RESTRICT,

        FOREIGN KEY (received_by)
          REFERENCES users(id)
          ON DELETE RESTRICT
      )
    ''');
  }
}

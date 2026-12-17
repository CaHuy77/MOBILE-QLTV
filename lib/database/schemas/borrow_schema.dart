import 'package:sqflite/sqflite.dart';

class BorrowSchema {
  BorrowSchema._();

  static Future<void> create(DatabaseExecutor db) async {
    await _createBorrowSlips(db);
    await _createBorrowDetails(db);
    await _createRenewals(db);
  }

  // 1. Quan ly phieu muon
  static Future<void> _createBorrowSlips(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE borrow_slips (
        id INTEGER PRIMARY KEY AUTOINCREMENT,

        slip_code TEXT NOT NULL UNIQUE,

        reader_id INTEGER NOT NULL,
        created_by INTEGER,

        borrowed_at TEXT DEFAULT CURRENT_TIMESTAMP,

        notes TEXT,

        FOREIGN KEY (reader_id)
          REFERENCES readers(id)
          ON DELETE RESTRICT,

        FOREIGN KEY (created_by)
          REFERENCES users(id)
          ON DELETE RESTRICT
      )
    ''');
  }

  // 2. Quan ly chi tiet phieu muon
  static Future<void> _createBorrowDetails(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE borrow_details (
        id INTEGER PRIMARY KEY AUTOINCREMENT,

        slip_id INTEGER NOT NULL,
        copy_id INTEGER NOT NULL,

        due_date TEXT NOT NULL,
        return_date TEXT,

        returned_by INTEGER,

        status TEXT NOT NULL DEFAULT 'BORROWING'
          CHECK(status IN (
            'BORROWING',
            'RETURNED',
            'LOST'
          )),

        condition_on_return TEXT
          CHECK(condition_on_return IN (
            'GOOD',
            'DAMAGED'
          )),

        UNIQUE (slip_id, copy_id),

        CHECK (
          (status = 'BORROWING' AND return_date IS NULL)
          OR
          (status = 'RETURNED' AND return_date IS NOT NULL)
          OR
          (status = 'LOST' AND return_date IS NULL)
        ),

        FOREIGN KEY (slip_id)
          REFERENCES borrow_slips(id)
          ON DELETE RESTRICT,

        FOREIGN KEY (copy_id)
          REFERENCES book_copies(id)
          ON DELETE RESTRICT,

        FOREIGN KEY (returned_by)
          REFERENCES users(id)
          ON DELETE RESTRICT
      )
    ''');
  }

  // 3. Quan ly lich su gia han
  static Future<void> _createRenewals(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE renewals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,

        borrow_detail_id INTEGER NOT NULL,

        old_due_date TEXT NOT NULL,
        new_due_date TEXT NOT NULL,

        renewed_by INTEGER NOT NULL,

        renewed_at TEXT NOT NULL
          DEFAULT CURRENT_TIMESTAMP,

        reason TEXT,

        CHECK(new_due_date > old_due_date),

        FOREIGN KEY (borrow_detail_id)
          REFERENCES borrow_details(id)
          ON DELETE RESTRICT,

        FOREIGN KEY (renewed_by)
          REFERENCES users(id)
          ON DELETE RESTRICT
      )
    ''');
  }
}

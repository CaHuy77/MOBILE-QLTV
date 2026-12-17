import 'package:sqflite/sqflite.dart';

import '../schemas/reader_schema.dart';
import '../schemas/auth_schema.dart';
import '../schemas/book_schema.dart';
import '../schemas/borrow_schema.dart';
import '../schemas/fine_schema.dart';
import '../schemas/audit_schema.dart';
import '../schemas/integrity_triggers.dart';

import '../seeds/role_seed.dart';
import '../seeds/permission_seed.dart';

import '../indexes/database_indexes.dart';
import '../views/statistics_views.dart';

class MigrationV1ToV2 {
  MigrationV1ToV2._();

  static Future<void> migrate(Database db) async {
    // 1. Kiem tra du lieu cu
    await _validateLegacyData(db);

    // 2. Doi ten cac bang cu
    await db.execute('ALTER TABLE users RENAME TO legacy_users');

    await db.execute('ALTER TABLE readers RENAME TO legacy_readers');

    await db.execute('ALTER TABLE books RENAME TO legacy_books');

    await db.execute('ALTER TABLE borrow_slips RENAME TO legacy_borrow_slips');

    // 3. Tao schema V2
    await ReaderSchema.create(db);
    await AuthSchema.create(db);
    await BookSchema.create(db);
    await BorrowSchema.create(db);
    await FineSchema.create(db);
    await AuditSchema.create(db);

    // 4. Khoi tao vai tro va quyen
    await RoleSeed.seed(db);
    await PermissionSeed.seed(db);

    // 5. Chuyen du lieu
    await _migrateReaders(db);
    await _migrateUsers(db);
    await _migrateBooks(db);
    await _migrateBorrowSlips(db);

    // 6. Tao index va view
    await DatabaseIndexes.create(db);
    await StatisticsViews.create(db);
    await IntegrityTriggers.create(db);

    // 7. Kiem tra du lieu sau migration
    await _validateMigratedData(db);

    // 8. Xoa bang cu theo thu tu khoa ngoai
    await db.execute('DROP TABLE legacy_borrow_slips');
    await db.execute('DROP TABLE legacy_books');
    await db.execute('DROP TABLE legacy_readers');
    await db.execute('DROP TABLE legacy_users');

    // 9. Kiem tra khoa ngoai lan cuoi
    final violations = await db.rawQuery('PRAGMA foreign_key_check');

    if (violations.isNotEmpty) {
      throw StateError('Foreign key violations: $violations');
    }
  }

  // Kiem tra du lieu V1
  static Future<void> _validateLegacyData(DatabaseExecutor db) async {
    final invalidBooks = await db.rawQuery('''
      SELECT id
      FROM books
      WHERE total IS NULL
        OR available IS NULL
        OR total < 0
        OR available < 0
        OR available > total
    ''');

    if (invalidBooks.isNotEmpty) {
      throw StateError('Invalid legacy inventory: $invalidBooks');
    }

    final invalidInventory = await db.rawQuery('''
      SELECT
        b.id,
        b.total,
        b.available,
        COUNT(s.id) AS active_borrows
      FROM books b
      LEFT JOIN borrow_slips s
        ON s.book_id = b.id
        AND s.return_date IS NULL
      GROUP BY b.id
      HAVING b.total - b.available != COUNT(s.id)
    ''');

    if (invalidInventory.isNotEmpty) {
      throw StateError('Inventory mismatch: $invalidInventory');
    }

    final invalidUsers = await db.rawQuery('''
      SELECT id
      FROM users
      WHERE username IS NULL
        OR TRIM(username) = ''
        OR password IS NULL
        OR TRIM(password) = ''
    ''');

    if (invalidUsers.isNotEmpty) {
      throw StateError('Invalid legacy users: $invalidUsers');
    }

    final invalidSlips = await db.rawQuery('''
      SELECT id
      FROM borrow_slips
      WHERE fine < 0
        OR DATE(due_date) IS NULL
        OR (
          return_date IS NOT NULL
          AND DATE(return_date) IS NULL
        )
    ''');

    if (invalidSlips.isNotEmpty) {
      throw StateError('Invalid legacy borrow slips: $invalidSlips');
    }

    final violations = await db.rawQuery('PRAGMA foreign_key_check');

    if (violations.isNotEmpty) {
      throw StateError('Invalid legacy foreign keys: $violations');
    }
  }

  // Chuyen doc gia
  static Future<void> _migrateReaders(DatabaseExecutor db) async {
    final readers = await db.query('legacy_readers');

    for (final reader in readers) {
      final id = reader['id'] as int;

      await db.insert('readers', {
        'id': id,
        'reader_code': 'DG${id.toString().padLeft(6, '0')}',
        'name': reader['name'],
        'phone': reader['phone'],
        'registered_at': null,
        'status': 'ACTIVE',
      });
    }
  }

  // Chuyen tai khoan
  static Future<void> _migrateUsers(DatabaseExecutor db) async {
    final users = await db.query('legacy_users');

    final roles = await db.query('roles');

    final roleIds = <String, int>{
      for (final role in roles) role['code'] as String: role['id'] as int,
    };

    for (final user in users) {
      final username = user['username'] as String;

      final isAdmin = username.toLowerCase() == 'admin';

      await db.insert('users', {
        'id': user['id'],
        'username': username,
        'password_hash': user['password'],
        'full_name': isAdmin ? 'Quản trị viên' : username,
        'role_id': roleIds[isAdmin ? 'ADMIN' : 'LIBRARIAN'],
        'is_active': isAdmin ? 1 : 0,
        'must_change_password': 1,
      });
    }
  }

  // Chuyen dau sach va tao ban sao vat ly
  static Future<void> _migrateBooks(DatabaseExecutor db) async {
    final books = await db.query('legacy_books');

    for (final book in books) {
      final bookId = book['id'] as int;
      final total = book['total'] as int;
      final authorName = book['author'] as String;

      await db.insert('books', {
        'id': bookId,
        'title': book['title'],
        'is_active': 1,
      });

      final authorId = await db.insert('authors', {'name': authorName});

      await db.insert('book_authors', {
        'book_id': bookId,
        'author_id': authorId,
      });

      for (var i = 1; i <= total; i++) {
        await db.insert('book_copies', {
          'book_id': bookId,
          'copy_code':
              'B${bookId.toString().padLeft(6, '0')}-${i.toString().padLeft(4, '0')}',
          'condition': 'GOOD',
          'status': 'AVAILABLE',
          'price': 0,
        });
      }
    }
  }

  // Chuyen phieu muon va tien phat
  static Future<void> _migrateBorrowSlips(DatabaseExecutor db) async {
    final slips = await db.query(
      'legacy_borrow_slips',
      orderBy: 'return_date IS NULL ASC, id ASC',
    );

    for (final slip in slips) {
      final slipId = slip['id'] as int;
      final bookId = slip['book_id'] as int;
      final returned = slip['return_date'] != null;
      final fine = slip['fine'] as int;

      var copies = await db.query(
        'book_copies',
        where: 'book_id = ? AND status = ?',
        whereArgs: [bookId, 'AVAILABLE'],
        orderBy: 'id ASC',
        limit: 1,
      );

      // Sach cu da tra nhung khong con ban sao
      // trong kho hien tai.
      if (copies.isEmpty && returned) {
        final historicalCopyId = await db.insert('book_copies', {
          'book_id': bookId,
          'copy_code': 'LEGACY-$bookId-$slipId',
          'status': 'RETIRED',
          'condition': 'GOOD',
          'price': 0,
        });

        copies = [
          {'id': historicalCopyId},
        ];
      }

      if (copies.isEmpty) {
        throw StateError('No available copy for legacy slip $slipId');
      }

      final copyId = copies.first['id'] as int;

      await db.insert('borrow_slips', {
        'id': slipId,
        'slip_code': 'PM${slipId.toString().padLeft(6, '0')}',
        'reader_id': slip['reader_id'],
        'created_by': null,
        'borrowed_at': null,
        'notes':
            'Migrated from V1. Original borrow date '
            'and physical copy identity are unknown.',
      });

      final detailId = await db.insert('borrow_details', {
        'id': slipId,
        'slip_id': slipId,
        'copy_id': copyId,
        'due_date': slip['due_date'],
        'return_date': slip['return_date'],
        'status': returned ? 'RETURNED' : 'BORROWING',
      });

      if (!returned) {
        final changed = await db.update(
          'book_copies',
          {'status': 'BORROWED'},
          where: 'id = ? AND status = ?',
          whereArgs: [copyId, 'AVAILABLE'],
        );

        if (changed != 1) {
          throw StateError('Cannot allocate copy for slip $slipId');
        }
      }

      if (fine > 0) {
        await db.insert('fines', {
          'borrow_detail_id': detailId,
          'fine_type': 'OVERDUE',
          'amount': fine,
          'reason': 'Tiền phạt chuyển từ Database V1',
        });
      }
    }
  }

  // Kiem tra du lieu sau khi chuyen doi
  static Future<void> _validateMigratedData(DatabaseExecutor db) async {
    const mappings = <String, String>{
      'legacy_users': 'users',
      'legacy_readers': 'readers',
      'legacy_books': 'books',
      'legacy_borrow_slips': 'borrow_slips',
      'legacy_borrow_slips_details': 'borrow_details',
    };

    for (final entry in mappings.entries) {
      final oldTable = entry.key == 'legacy_borrow_slips_details'
          ? 'legacy_borrow_slips'
          : entry.key;

      final oldCount = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM $oldTable'),
      );

      final newCount = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM ${entry.value}'),
      );

      if (oldCount != newCount) {
        throw StateError(
          'Migration count mismatch: '
          '$oldTable -> ${entry.value}',
        );
      }
    }

    // Kiem tra so luong sach trong kho
    final inventoryErrors = await db.rawQuery('''
      SELECT
        b.id,
        b.total,
        b.available
      FROM legacy_books b
      WHERE b.total != (
        SELECT COUNT(*)
        FROM book_copies bc
        WHERE bc.book_id = b.id
          AND bc.status != 'RETIRED'
      )
      OR b.available != (
        SELECT COUNT(*)
        FROM book_copies bc
        WHERE bc.book_id = b.id
          AND bc.status = 'AVAILABLE'
      )
    ''');

    if (inventoryErrors.isNotEmpty) {
      throw StateError('Migrated inventory mismatch: $inventoryErrors');
    }

    // Kiem tra tong tien phat
    final oldFine = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COALESCE(SUM(fine), 0) '
        'FROM legacy_borrow_slips',
      ),
    );

    final newFine = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COALESCE(SUM(amount), 0) FROM fines'),
    );

    if (oldFine != newFine) {
      throw StateError('Fine amount mismatch');
    }

    // Kiem tra trang thai muon cua tung cuon sach
    final invalidCopies = await db.rawQuery('''
      SELECT bc.id
      FROM book_copies bc
      WHERE
        (bc.status = 'BORROWED' AND NOT EXISTS (
          SELECT 1
          FROM borrow_details bd
          WHERE bd.copy_id = bc.id
            AND bd.status = 'BORROWING'
        ))
        OR
        (bc.status != 'BORROWED' AND EXISTS (
          SELECT 1
          FROM borrow_details bd
          WHERE bd.copy_id = bc.id
            AND bd.status = 'BORROWING'
        ))
    ''');

    if (invalidCopies.isNotEmpty) {
      throw StateError('Invalid copy status: $invalidCopies');
    }

    final violations = await db.rawQuery('PRAGMA foreign_key_check');

    if (violations.isNotEmpty) {
      throw StateError('Foreign key violations: $violations');
    }
  }
}

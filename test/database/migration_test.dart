import 'package:flutter/foundation.dart';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:library_management/database/migrations/migration_v1_to_v2.dart';

void main() {
  late Directory tempDir;
  late String dbPath;
  late Database db;

  const backupPath = r'D:\library_database_backup\library_v1.db';

  final factory = databaseFactoryFfi;

  Future<int> scalar(Database db, String sql) async {
    final rows = await db.rawQuery(sql);
    return rows.first.values.first as int;
  }

  setUpAll(() {
    sqfliteFfiInit();

    expect(
      File(backupPath).existsSync(),
      isTrue,
      reason: 'Khong tim thay ban sao Database V1',
    );
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('library_migration_test_');

    dbPath = '${tempDir.path}/library_test.db';

    await File(backupPath).copy(dbPath);

    db = await factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
      ),
    );
  });

  tearDown(() async {
    if (db.isOpen) {
      await db.close();
    }

    await tempDir.delete(recursive: true);
  });

  Future<void> migrate() async {
    await db.close();

    db = await factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 2,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion == 1 && newVersion == 2) {
            await MigrationV1ToV2.migrate(db);
          }
        },
      ),
    );
  }

  group('Database Migration V1 to V2', () {
    test('TC01 - Database V1 hop le', () async {
      expect(await db.getVersion(), 1);

      final result = await db.rawQuery('PRAGMA integrity_check');

      expect(result.first.values.first, 'ok');

      final users = await scalar(db, 'SELECT COUNT(*) FROM users');

      final readers = await scalar(db, 'SELECT COUNT(*) FROM readers');

      final books = await scalar(db, 'SELECT COUNT(*) FROM books');

      final slips = await scalar(db, 'SELECT COUNT(*) FROM borrow_slips');

      final activeBorrows = await scalar(
        db,
        'SELECT COUNT(*) FROM borrow_slips WHERE return_date IS NULL',
      );

      final returned = await scalar(
        db,
        'SELECT COUNT(*) FROM borrow_slips WHERE return_date IS NOT NULL',
      );

      final fines = await scalar(
        db,
        'SELECT COALESCE(SUM(fine), 0) FROM borrow_slips',
      );

      debugPrint('===== DATABASE V1 =====');
      debugPrint('Users: $users');
      debugPrint('Readers: $readers');
      debugPrint('Books: $books');
      debugPrint('Borrow slips: $slips');
      debugPrint('Active borrows: $activeBorrows');
      debugPrint('Returned: $returned');
      debugPrint('Total fines: $fines');
    });

    test('TC02 - Migration thanh cong', () async {
      await migrate();

      expect(await db.getVersion(), 2);
    });

    test('TC03 - Day du 17 bang', () async {
      await migrate();

      final rows = await db.rawQuery('''
        SELECT name FROM sqlite_master
        WHERE type = 'table'
          AND name NOT LIKE 'sqlite_%'
          AND name != 'android_metadata'
      ''');

      final names = rows.map((r) => r['name']).toSet();

      expect(names, {
        'roles',
        'permissions',
        'role_permissions',
        'users',
        'readers',
        'categories',
        'authors',
        'publishers',
        'books',
        'book_authors',
        'book_copies',
        'borrow_slips',
        'borrow_details',
        'renewals',
        'fines',
        'fine_payments',
        'audit_logs',
      });
    });

    test('TC04 - Day du 29 index', () async {
      await migrate();

      final count = await scalar(db, '''
        SELECT COUNT(*) FROM sqlite_master
        WHERE type = 'index'
          AND sql IS NOT NULL
      ''');

      expect(count, 29);
    });

    test('TC05 - Day du 8 view', () async {
      await migrate();

      final count = await scalar(db, '''
        SELECT COUNT(*) FROM sqlite_master
        WHERE type = 'view'
      ''');

      expect(count, 8);
    });

    test('TC06 - Bao toan tai khoan', () async {
      final oldUsers = await db.query('users', orderBy: 'id');

      await migrate();

      final newUsers = await db.query('users', orderBy: 'id');

      expect(newUsers.length, oldUsers.length);

      for (var i = 0; i < oldUsers.length; i++) {
        expect(newUsers[i]['id'], oldUsers[i]['id']);

        expect(newUsers[i]['username'], oldUsers[i]['username']);

        expect(newUsers[i]['password_hash'], oldUsers[i]['password']);
      }
    });

    test('TC07 - Bao toan doc gia', () async {
      final oldReaders = await db.query('readers', orderBy: 'id');

      await migrate();

      final newReaders = await db.query('readers', orderBy: 'id');

      expect(newReaders.length, oldReaders.length);

      for (var i = 0; i < oldReaders.length; i++) {
        for (final field in ['id', 'name', 'phone']) {
          expect(newReaders[i][field], oldReaders[i][field]);
        }
      }
    });

    test('TC08 - Bao toan dau sach', () async {
      final oldBooks = await db.query('books', orderBy: 'id');

      await migrate();

      final newBooks = await db.query('books', orderBy: 'id');

      expect(newBooks.length, oldBooks.length);

      for (var i = 0; i < oldBooks.length; i++) {
        expect(newBooks[i]['id'], oldBooks[i]['id']);
        expect(newBooks[i]['title'], oldBooks[i]['title']);
      }
    });

    test('TC09 - Bao toan so luong sach', () async {
      final oldBooks = await db.query('books');

      await migrate();

      for (final book in oldBooks) {
        final copies = await db.query(
          'book_copies',
          where: 'book_id = ?',
          whereArgs: [book['id']],
        );

        final total = copies.where((c) => c['status'] != 'RETIRED').length;

        final available = copies
            .where((c) => c['status'] == 'AVAILABLE')
            .length;

        expect(total, book['total']);
        expect(available, book['available']);
      }
    });

    test('TC10 - Bao toan lich su muon tra', () async {
      final oldSlips = await db.query('borrow_slips');

      await migrate();

      expect(
        await scalar(db, 'SELECT COUNT(*) FROM borrow_slips'),
        oldSlips.length,
      );

      expect(
        await scalar(db, 'SELECT COUNT(*) FROM borrow_details'),
        oldSlips.length,
      );

      for (final slip in oldSlips) {
        final rows = await db.rawQuery(
          '''
          SELECT bd.*, bs.reader_id, bc.book_id
          FROM borrow_details bd
          JOIN borrow_slips bs ON bs.id = bd.slip_id
          JOIN book_copies bc ON bc.id = bd.copy_id
          WHERE bd.id = ?
        ''',
          [slip['id']],
        );

        final detail = rows.single;

        for (final field in [
          'reader_id',
          'book_id',
          'due_date',
          'return_date',
        ]) {
          expect(detail[field], slip[field]);
        }

        expect(
          detail['status'],
          slip['return_date'] == null ? 'BORROWING' : 'RETURNED',
        );
      }
    });

    test('TC11 - Bao toan tien phat', () async {
      final oldFine = await scalar(db, '''
        SELECT COALESCE(SUM(fine), 0)
        FROM borrow_slips
      ''');

      await migrate();

      final newFine = await scalar(db, '''
        SELECT COALESCE(SUM(amount), 0)
        FROM fines
      ''');

      expect(newFine, oldFine);
    });

    test('TC12 - Day du 3 vai tro', () async {
      await migrate();

      final roles = await db.query('roles');

      expect(roles.map((r) => r['code']).toSet(), {
        'ADMIN',
        'LIBRARIAN',
        'READER',
      });
    });

    test('TC13 - Day du 14 quyen han', () async {
      await migrate();

      expect(await scalar(db, 'SELECT COUNT(*) FROM permissions'), 14);
    });

    test('TC14 - Phan quyen RBAC', () async {
      await migrate();

      expect(await scalar(db, 'SELECT COUNT(*) FROM role_permissions'), 27);

      final rows = await db.rawQuery('''
        SELECT r.code, COUNT(rp.permission_id) AS total
        FROM roles r
        LEFT JOIN role_permissions rp
          ON rp.role_id = r.id
        GROUP BY r.code
      ''');

      final counts = {for (final row in rows) row['code']: row['total']};

      expect(counts['ADMIN'], 14);
      expect(counts['LIBRARIAN'], 11);
      expect(counts['READER'], 2);
    });

    test('TC15 - Toan ven co so du lieu', () async {
      await migrate();

      final violations = await db.rawQuery('PRAGMA foreign_key_check');

      expect(violations, isEmpty);

      final integrity = await db.rawQuery('PRAGMA integrity_check');

      expect(integrity.first.values.first, 'ok');
    });

    test('TC16 - Ngan muon trung cuon sach', () async {
      await migrate();

      final readerId = await db.insert('readers', {
        'reader_code': 'TEST-READER',
        'name': 'Test Reader',
        'phone': '0999999999',
      });

      final bookId = await db.insert('books', {'title': 'Test Book'});

      final copyId = await db.insert('book_copies', {
        'book_id': bookId,
        'copy_code': 'TEST-COPY',
        'status': 'BORROWED',
      });

      final slip1 = await db.insert('borrow_slips', {
        'slip_code': 'TEST-SLIP-1',
        'reader_id': readerId,
      });

      final slip2 = await db.insert('borrow_slips', {
        'slip_code': 'TEST-SLIP-2',
        'reader_id': readerId,
      });

      await db.insert('borrow_details', {
        'slip_id': slip1,
        'copy_id': copyId,
        'due_date': '2099-12-31',
        'status': 'BORROWING',
      });

      await expectLater(
        db.insert('borrow_details', {
          'slip_id': slip2,
          'copy_id': copyId,
          'due_date': '2099-12-31',
          'status': 'BORROWING',
        }),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('TC17 - Kiem tra Dashboard va Views', () async {
      await migrate();

      const views = [
        'v_book_inventory',
        'v_borrow_status',
        'v_overdue_books',
        'v_reader_history',
        'v_popular_books',
        'v_monthly_borrows',
        'v_fine_summary',
        'v_dashboard_summary',
      ];

      for (final view in views) {
        await db.query(view);
      }

      final dashboard = await db.query('v_dashboard_summary');

      expect(dashboard.length, 1);
    });

    test('TC18 - Rollback khi migration that bai', () async {
      final oldBookCount = await scalar(db, 'SELECT COUNT(*) FROM books');

      await db.close();

      await expectLater(
        factory.openDatabase(
          dbPath,
          options: OpenDatabaseOptions(
            version: 2,
            onConfigure: (db) async {
              await db.execute('PRAGMA foreign_keys = ON');
            },
            onUpgrade: (db, oldVersion, newVersion) async {
              await MigrationV1ToV2.migrate(db);

              throw StateError('Simulated migration failure');
            },
          ),
        ),
        throwsA(anything),
      );

      db = await factory.openDatabase(dbPath);

      expect(await db.getVersion(), 1);

      expect(await scalar(db, 'SELECT COUNT(*) FROM books'), oldBookCount);

      final columns = await db.rawQuery('PRAGMA table_info(books)');

      expect(
        columns.map((c) => c['name']),
        containsAll(['id', 'title', 'author', 'total', 'available']),
      );

      expect(
        await scalar(db, '''
          SELECT COUNT(*) FROM sqlite_master
          WHERE type = 'table' AND name = 'book_copies'
        '''),
        0,
      );
    });
    test('TC19 - Migration sach dang muon', () async {
      final readerId = await db.insert('readers', {
        'name': 'Reader TC19',
        'phone': '0900000019',
      });

      final bookId = await db.insert('books', {
        'title': 'Book TC19',
        'author': 'Author TC19',
        'total': 3,
        'available': 2,
      });

      final slipId = await db.insert('borrow_slips', {
        'reader_id': readerId,
        'book_id': bookId,
        'due_date': '2099-12-31',
      });

      await migrate();

      final rows = await db.rawQuery(
        '''
        SELECT bd.*, bc.status AS copy_status
        FROM borrow_details bd
        JOIN book_copies bc ON bc.id = bd.copy_id
        WHERE bd.id = ?
      ''',
        [slipId],
      );

      expect(rows.single['status'], 'BORROWING');
      expect(rows.single['copy_status'], 'BORROWED');
      expect(rows.single['return_date'], isNull);

      final copies = await db.query(
        'book_copies',
        where: 'book_id = ?',
        whereArgs: [bookId],
      );

      expect(copies.length, 3);
      expect(copies.where((c) => c['status'] == 'AVAILABLE').length, 2);
    });

    test('TC20 - Migration sach da tra', () async {
      final readerId = await db.insert('readers', {
        'name': 'Reader TC20',
        'phone': '0900000020',
      });

      final bookId = await db.insert('books', {
        'title': 'Book TC20',
        'author': 'Author TC20',
        'total': 2,
        'available': 2,
      });

      final slipId = await db.insert('borrow_slips', {
        'reader_id': readerId,
        'book_id': bookId,
        'due_date': '2026-12-10',
        'return_date': '2026-12-09',
      });

      await migrate();

      final rows = await db.query(
        'borrow_details',
        where: 'id = ?',
        whereArgs: [slipId],
      );

      expect(rows.single['status'], 'RETURNED');
      expect(rows.single['return_date'], '2026-12-09');

      final copies = await db.query(
        'book_copies',
        where: 'book_id = ? AND status = ?',
        whereArgs: [bookId, 'AVAILABLE'],
      );

      expect(copies.length, 2);
    });

    test('TC21 - Migration tien phat qua han', () async {
      final readerId = await db.insert('readers', {
        'name': 'Reader TC21',
        'phone': '0900000021',
      });

      final bookId = await db.insert('books', {
        'title': 'Book TC21',
        'author': 'Author TC21',
        'total': 1,
        'available': 1,
      });

      final slipId = await db.insert('borrow_slips', {
        'reader_id': readerId,
        'book_id': bookId,
        'due_date': '2026-12-01',
        'return_date': '2026-12-06',
        'fine': 25000,
      });

      await migrate();

      final fines = await db.query(
        'fines',
        where: 'borrow_detail_id = ?',
        whereArgs: [slipId],
      );

      expect(fines.length, 1);
      expect(fines.single['amount'], 25000);
      expect(fines.single['fine_type'], 'OVERDUE');

      final payments = await db.query(
        'fine_payments',
        where: 'fine_id = ?',
        whereArgs: [fines.single['id']],
      );

      expect(payments, isEmpty);
    });

    test('TC22 - Migration nhieu luot muon cung dau sach', () async {
      final readerId = await db.insert('readers', {
        'name': 'Reader TC22',
        'phone': '0900000022',
      });

      final bookId = await db.insert('books', {
        'title': 'Book TC22',
        'author': 'Author TC22',
        'total': 3,
        'available': 1,
      });

      for (var i = 0; i < 2; i++) {
        await db.insert('borrow_slips', {
          'reader_id': readerId,
          'book_id': bookId,
          'due_date': '2099-12-31',
        });
      }

      await db.insert('borrow_slips', {
        'reader_id': readerId,
        'book_id': bookId,
        'due_date': '2026-12-10',
        'return_date': '2026-12-09',
      });

      await migrate();

      final active = await db.rawQuery(
        '''
        SELECT bd.copy_id
        FROM borrow_details bd
        JOIN book_copies bc ON bc.id = bd.copy_id
        WHERE bc.book_id = ?
          AND bd.status = 'BORROWING'
      ''',
        [bookId],
      );

      expect(active.length, 2);
      expect(active.map((r) => r['copy_id']).toSet().length, 2);

      final available = await db.query(
        'book_copies',
        where: 'book_id = ? AND status = ?',
        whereArgs: [bookId, 'AVAILABLE'],
      );

      expect(available.length, 1);

      final history = await db.rawQuery(
        '''
        SELECT bd.id
        FROM borrow_details bd
        JOIN book_copies bc ON bc.id = bd.copy_id
        WHERE bc.book_id = ?
          AND bd.status = 'RETURNED'
      ''',
        [bookId],
      );

      expect(history.length, 1);
    });

    test('TC23 - Migration sach khong con trong kho', () async {
      final readerId = await db.insert('readers', {
        'name': 'Reader TC23',
        'phone': '0900000023',
      });

      final bookId = await db.insert('books', {
        'title': 'Book TC23',
        'author': 'Author TC23',
        'total': 0,
        'available': 0,
      });

      final slipId = await db.insert('borrow_slips', {
        'reader_id': readerId,
        'book_id': bookId,
        'due_date': '2026-12-10',
        'return_date': '2026-12-09',
      });

      await migrate();

      final copies = await db.query(
        'book_copies',
        where: 'book_id = ?',
        whereArgs: [bookId],
      );

      expect(copies.length, 1);
      expect(copies.single['status'], 'RETIRED');

      final details = await db.query(
        'borrow_details',
        where: 'id = ?',
        whereArgs: [slipId],
      );

      expect(details.single['status'], 'RETURNED');
      expect(details.single['copy_id'], copies.single['id']);
    });

    test('TC24 - Tu choi ton kho khong hop le', () async {
      final bookId = await db.insert('books', {
        'title': 'Invalid Book',
        'author': 'Test Author',
        'total': 2,
        'available': 5,
      });

      await expectLater(migrate(), throwsA(anything));

      db = await factory.openDatabase(dbPath);

      expect(await db.getVersion(), 1);

      final books = await db.query(
        'books',
        where: 'id = ?',
        whereArgs: [bookId],
      );

      expect(books.single['total'], 2);
      expect(books.single['available'], 5);

      final tables = await db.rawQuery('''
        SELECT name FROM sqlite_master
        WHERE type = 'table'
          AND name = 'book_copies'
      ''');

      expect(tables, isEmpty);
    });
  });
}

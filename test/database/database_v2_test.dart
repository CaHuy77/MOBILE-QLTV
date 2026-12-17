import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:library_management/database/database_v2.dart';
import 'package:library_management/backend/security/password_hasher.dart';

void main() {
  late Directory tempDir;
  late String dbPath;
  late Database db;

  final factory = databaseFactoryFfi;

  const testPassword = 'TestAdmin@123456';

  Future<int> scalar(Database database, String sql) async {
    final rows = await database.rawQuery(sql);
    return rows.first.values.first as int;
  }

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('library_v2_test_');

    dbPath = '${tempDir.path}/library_test.db';

    db = await AppDatabaseV2.openAt(path: dbPath, factory: factory);
  });

  tearDown(() async {
    if (db.isOpen) {
      await db.close();
    }

    await tempDir.delete(recursive: true);
  });

  group('AppDatabase V2 Tests', () {
    test('DB01 - Khoi tao Database V2 moi', () async {
      expect(db.isOpen, isTrue);
      expect(await File(dbPath).exists(), isTrue);

      expect(await scalar(db, 'SELECT COUNT(*) FROM users'), 0);

      expect(await AppDatabaseV2.needsAdminSetup(database: db), isTrue);
    });

    test('DB02 - Kiem tra phien ban Database', () async {
      expect(await db.getVersion(), 2);
    });

    test('DB03 - Day du 17 bang', () async {
      final rows = await db.rawQuery('''
        SELECT name FROM sqlite_master
        WHERE type = 'table'
          AND name NOT LIKE 'sqlite_%'
          AND name != 'android_metadata'
      ''');

      final tables = rows.map((r) => r['name']).toSet();

      expect(
        tables,
        equals({
          'users',
          'roles',
          'permissions',
          'role_permissions',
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
        }),
      );
    });

    test('DB04 - Day du 29 index', () async {
      final count = await scalar(db, '''
        SELECT COUNT(*) FROM sqlite_master
        WHERE type = 'index'
          AND name NOT LIKE 'sqlite_%'
      ''');

      expect(count, 29);
    });

    test('DB05 - Day du 8 view', () async {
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

      expect(
        await scalar(db, '''
          SELECT COUNT(*) FROM sqlite_master
          WHERE type = 'view'
        '''),
        8,
      );

      for (final view in views) {
        await db.query(view);
      }
    });

    test('DB06 - Kiem tra Role Seed', () async {
      final roles = await db.query('roles');

      expect(roles.length, 3);

      expect(roles.map((r) => r['code']).toSet(), {
        'ADMIN',
        'LIBRARIAN',
        'READER',
      });
    });

    test('DB07 - Kiem tra Permission Seed', () async {
      expect(await scalar(db, 'SELECT COUNT(*) FROM permissions'), 14);

      expect(await scalar(db, 'SELECT COUNT(*) FROM role_permissions'), 27);

      final rows = await db.rawQuery('''
        SELECT r.code, COUNT(rp.permission_id) AS total
        FROM roles r
        LEFT JOIN role_permissions rp ON rp.role_id = r.id
        GROUP BY r.id, r.code
      ''');

      final counts = {for (final row in rows) row['code']: row['total']};

      expect(counts['ADMIN'], 14);
      expect(counts['LIBRARIAN'], 11);
      expect(counts['READER'], 2);
    });

    test('DB08 - Khoi tao tai khoan Admin', () async {
      await AppDatabaseV2.setupAdmin(testPassword, database: db);

      final rows = await db.rawQuery('''
        SELECT u.*, r.code AS role_code
        FROM users u
        JOIN roles r ON r.id = u.role_id
        WHERE u.username = 'admin'
      ''');

      expect(rows.length, 1);
      expect(rows.single['role_code'], 'ADMIN');
      expect(rows.single['is_active'], 1);
      expect(rows.single['must_change_password'], 1);

      expect(await AppDatabaseV2.needsAdminSetup(database: db), isFalse);
    });

    test('DB09 - Tu choi mat khau Admin ngan', () async {
      await expectLater(
        AppDatabaseV2.setupAdmin('123456', database: db),
        throwsA(isA<ArgumentError>()),
      );

      expect(await scalar(db, 'SELECT COUNT(*) FROM users'), 0);
    });

    test('DB10 - Ngan khoi tao Admin lan hai', () async {
      await AppDatabaseV2.setupAdmin(testPassword, database: db);

      await expectLater(
        AppDatabaseV2.setupAdmin('AnotherAdmin@123456', database: db),
        throwsA(isA<StateError>()),
      );

      expect(await scalar(db, 'SELECT COUNT(*) FROM users'), 1);

      final users = await db.query('users');
      final hash = users.single['password_hash'] as String;

      expect(await PasswordHasher.verify(testPassword, hash), isTrue);
    });

    test('DB11 - Kiem tra bao mat mat khau', () async {
      await AppDatabaseV2.setupAdmin(testPassword, database: db);

      final users = await db.query('users');

      final hash = users.single['password_hash'] as String;

      expect(hash, isNot(testPassword));
      expect(hash.startsWith('pbkdf2_sha256'), isTrue);

      expect(await PasswordHasher.verify(testPassword, hash), isTrue);

      expect(await PasswordHasher.verify('wrong-password', hash), isFalse);
    });

    test('DB12 - Kiem tra tinh toan ven', () async {
      final result = await db.rawQuery('PRAGMA integrity_check');

      expect(result.length, 1);
      expect(result.first.values.first, 'ok');
    });

    test('DB13 - Kiem tra khoa ngoai', () async {
      final enabled = await db.rawQuery('PRAGMA foreign_keys');

      expect(enabled.first.values.first, 1);

      final violations = await db.rawQuery('PRAGMA foreign_key_check');

      expect(violations, isEmpty);

      await expectLater(
        db.insert('role_permissions', {
          'role_id': 999999,
          'permission_id': 999999,
        }),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('DB14 - Tich hop Migration V1 sang V2', () async {
      const backupPath = r'D:\library_database_backup\library_v1.db';

      expect(File(backupPath).existsSync(), isTrue);

      await db.close();
      await factory.deleteDatabase(dbPath);

      await File(backupPath).copy(dbPath);

      db = await factory.openDatabase(dbPath);

      expect(await db.getVersion(), 1);

      final oldUsers = await scalar(db, 'SELECT COUNT(*) FROM users');

      final oldReaders = await scalar(db, 'SELECT COUNT(*) FROM readers');

      final oldBooks = await scalar(db, 'SELECT COUNT(*) FROM books');

      await db.close();

      db = await AppDatabaseV2.openAt(path: dbPath, factory: factory);

      expect(await db.getVersion(), 2);

      expect(await scalar(db, 'SELECT COUNT(*) FROM users'), oldUsers);

      expect(await scalar(db, 'SELECT COUNT(*) FROM readers'), oldReaders);

      expect(await scalar(db, 'SELECT COUNT(*) FROM books'), oldBooks);

      expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    });

    test('DB15 - Ngan ha phien ban Database', () async {
      await db.close();

      // Tao phien ban cao hon de kiem tra onDowngrade.
      db = await factory.openDatabase(dbPath);
      await db.execute('PRAGMA user_version = 3');
      await db.close();

      await expectLater(
        AppDatabaseV2.openAt(path: dbPath, factory: factory),
        throwsA(isA<UnsupportedError>()),
      );

      db = await factory.openDatabase(dbPath);

      expect(await db.getVersion(), 3);

      expect(await scalar(db, 'SELECT COUNT(*) FROM roles'), 3);
    });
  });
}

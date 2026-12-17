import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:library_management/backend/security/password_hasher.dart';
import 'package:library_management/database/database_v2.dart';
import 'package:library_management/database/seeds/permission_seed.dart';
import 'package:library_management/models/statistics/book_inventory.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  const initial = 'Recovery password 2026';
  final rejected = throwsA(isA<DatabaseException>());
  setUpAll(sqfliteFfiInit);

  Future<Database> open([String path = inMemoryDatabasePath]) =>
      AppDatabaseV2.openAt(path: path, factory: databaseFactoryFfi);

  test(
    'DB16 - View tách RETIRED, sách hỏng, đầu sách ngừng và bản sao đang mượn',
    () async {
      final db = await open();
      addTearDown(db.close);
      final book = await db.insert('books', {'title': 'Đang hoạt động'});
      final inactive = await db.insert('books', {
        'title': 'Đã ngừng',
        'is_active': 0,
      });
      Future<int> copy(
        int id,
        String code, {
        String condition = 'GOOD',
        String status = 'AVAILABLE',
      }) => db.insert('book_copies', {
        'book_id': id,
        'copy_code': code,
        'condition': condition,
        'status': status,
      });
      await copy(book, 'A');
      await copy(book, 'B', condition: 'DAMAGED');
      await copy(book, 'C', status: 'RETIRED');
      await copy(inactive, 'D');
      final out = await copy(book, 'E');
      final reader = await db.insert('readers', {
        'reader_code': 'R',
        'name': 'Reader',
        'phone': '0912345678',
      });
      final slip = await db.insert('borrow_slips', {
        'reader_id': reader,
        'slip_code': 'S',
      });
      await db.insert('borrow_details', {
        'slip_id': slip,
        'copy_id': out,
        'due_date': '2099-01-01',
      });
      final stock = (await db.query(
        'v_book_inventory',
        orderBy: 'book_id',
      )).map(BookInventory.fromMap).toList();
      expect(stock.first.currentTotal, 3);
      expect(stock.first.retired, 1);
      expect(stock.first.available, 1);
      expect(stock.last.available, 0);
      final dashboard = (await db.query('v_dashboard_summary')).single;
      expect(dashboard['total_copies'], 4);
      expect(dashboard['available_copies'], 1);
    },
  );

  test(
    'DB17 - Chặn trả quá tiền phạt khi thêm, sửa, chuyển và hạ số tiền phạt',
    () async {
      final db = await open();
      addTearDown(db.close);
      final role = (await db.query('roles')).first['id'];
      final user = await db.insert('users', {
        'role_id': role,
        'full_name': 'Người nhận',
        'username': 'collector',
        'password_hash': 'fixture',
      });
      final reader = await db.insert('readers', {
        'reader_code': 'R',
        'name': 'Reader',
        'phone': '0912345678',
      });
      final book = await db.insert('books', {'title': 'Book'});
      final copy = await db.insert('book_copies', {
        'book_id': book,
        'copy_code': 'C',
      });
      final slip = await db.insert('borrow_slips', {
        'reader_id': reader,
        'slip_code': 'S',
      });
      final detail = await db.insert('borrow_details', {
        'slip_id': slip,
        'copy_id': copy,
        'due_date': '2099-01-01',
      });
      final fine = await db.insert('fines', {
        'borrow_detail_id': detail,
        'fine_type': 'OVERDUE',
        'amount': 5000,
      });
      final other = await db.insert('fines', {
        'borrow_detail_id': detail,
        'fine_type': 'DAMAGED',
        'amount': 1000,
      });
      Future<int> pay(DatabaseExecutor executor, int amount) => executor.insert(
        'fine_payments',
        {'fine_id': fine, 'received_by': user, 'amount': amount},
      );
      final payment = await pay(db, 3000);
      await expectLater(
        db.transaction((txn) async {
          await pay(txn, 1000);
          await pay(txn, 1001);
        }),
        rejected,
      );
      expect(await db.query('fine_payments'), hasLength(1));
      await expectLater(
        db.update(
          'fine_payments',
          {'amount': 5001},
          where: 'id = ?',
          whereArgs: [payment],
        ),
        rejected,
      );
      await expectLater(
        db.update(
          'fine_payments',
          {'fine_id': other},
          where: 'id = ?',
          whereArgs: [payment],
        ),
        rejected,
      );
      await expectLater(
        db.update(
          'fines',
          {'amount': 2999},
          where: 'id = ?',
          whereArgs: [fine],
        ),
        rejected,
      );
      await pay(db, 2000);
      final summary = (await db.query(
        'v_fine_summary',
        where: 'fine_id = ?',
        whereArgs: [fine],
      )).single;
      expect(summary['payment_status'], 'PAID');
      expect(summary['remaining_amount'], 0);
    },
  );

  test(
    'DB18 - Mở preview cũ bổ sung ràng buộc và giữ quyền đã thu hồi',
    () async {
      final folder = await Directory.systemTemp.createTemp('member1_preview_');
      addTearDown(() => folder.delete(recursive: true));
      final path = p.join(folder.path, 'preview.db');
      final old = await open(path);
      for (final name in [
        'trg_fine_payment_insert_limit',
        'trg_fine_payment_update_limit',
        'trg_fine_amount_update_limit',
        'trg_fine_amount_insert_integer',
      ]) {
        await old.execute('DROP TRIGGER $name');
      }
      await old.execute('ALTER TABLE users DROP COLUMN session_epoch');
      await old.execute('DROP VIEW v_dashboard_summary');
      await old.execute(
        'CREATE VIEW v_dashboard_summary AS SELECT 123 AS available_copies',
      );
      await old.execute('''
      DELETE FROM role_permissions WHERE role_id = (SELECT id FROM roles WHERE code = 'READER')
      AND permission_id = (SELECT id FROM permissions WHERE code = 'BOOK_VIEW')
    ''');
      await old.close();
      final upgraded = await open(path);
      expect(await upgraded.getVersion(), 2);
      expect(
        (await upgraded.query(
          'v_dashboard_summary',
        )).single['available_copies'],
        0,
      );
      expect(
        (await upgraded.rawQuery(
          'PRAGMA table_info(users)',
        )).map((e) => e['name']),
        contains('session_epoch'),
      );
      expect(
        await upgraded.query('sqlite_master', where: "type = 'trigger'"),
        hasLength(4),
      );
      await upgraded.transaction(PermissionSeed.seed);
      expect(await upgraded.query('role_permissions'), hasLength(26));
      await upgraded.close();
      final reopened = await open(path);
      addTearDown(reopened.close);
      expect(await reopened.query('role_permissions'), hasLength(26));
    },
  );

  test(
    'DB19 - Migration không có ADMIN: giữ lịch sử và khôi phục ngoại tuyến',
    () async {
      final folder = await Directory.systemTemp.createTemp(
        'member1_migration_',
      );
      addTearDown(() => folder.delete(recursive: true));
      final path = p.join(folder.path, 'copy.db');
      final old = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            await db.execute(
              'CREATE TABLE users(id INTEGER PRIMARY KEY, username TEXT, password TEXT)',
            );
            await db.execute(
              'CREATE TABLE readers(id INTEGER PRIMARY KEY, name TEXT, phone TEXT)',
            );
            await db.execute(
              'CREATE TABLE books(id INTEGER PRIMARY KEY, title TEXT, author TEXT, total INTEGER, available INTEGER)',
            );
            await db.execute(
              'CREATE TABLE borrow_slips(id INTEGER PRIMARY KEY, reader_id INTEGER REFERENCES readers(id), book_id INTEGER REFERENCES books(id), due_date TEXT, return_date TEXT, fine INTEGER)',
            );
            await db.insert('users', {
              'id': 9,
              'username': 'legacy',
              'password': 'unusable-format',
            });
            await db.insert('readers', {
              'id': 5,
              'name': 'Reader',
              'phone': '0912345678',
            });
          },
        ),
      );
      await old.close();
      final db = await open(path);
      addTearDown(db.close);
      expect((await db.query('readers')).single['registered_at'], isNull);
      expect((await db.query('users')).single['is_active'], 0);
      expect(await AppDatabaseV2.needsAdminSetup(database: db), isFalse);
      await AppDatabaseV2.recoverAdmin(
        database: db,
        username: 'operator',
        initialPassword: initial,
      );
      final account = (await db.query(
        'users',
        where: 'username = ?',
        whereArgs: ['operator'],
      )).single;
      expect(account['must_change_password'], 1);
      expect(
        await PasswordHasher.verify(
          initial,
          account['password_hash'] as String,
        ),
        isTrue,
      );
      expect((await db.query('audit_logs')).single['action'], 'ADMIN_RECOVERY');
      expect(await db.query('users'), hasLength(2));
      await expectLater(
        AppDatabaseV2.recoverAdmin(
          database: db,
          username: 'other',
          initialPassword: initial,
        ),
        throwsStateError,
      );
    },
  );
}

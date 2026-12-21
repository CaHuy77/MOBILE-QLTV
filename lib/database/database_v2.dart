import 'dart:io';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'database_config.dart';

import 'schemas/reader_schema.dart';
import 'schemas/auth_schema.dart';
import 'schemas/book_schema.dart';
import 'schemas/borrow_schema.dart';
import 'schemas/fine_schema.dart';
import 'schemas/audit_schema.dart';
import 'schemas/integrity_triggers.dart';

import 'indexes/database_indexes.dart';
import 'views/statistics_views.dart';

import 'seeds/role_seed.dart';
import 'seeds/permission_seed.dart';
import 'seeds/admin_seed.dart';

import 'migrations/migration_v1_to_v2.dart';

class AppDatabaseV2 {
  AppDatabaseV2._();

  static Future<Database>? _database;

  // Lay ket noi Database duy nhat
  static Future<Database> get instance => _database ??= _openDatabase();

  // Mo Database
  static Future<Database> _openDatabase() async {
    try {
      final databasePath = await getDatabasesPath();

      final path = join(databasePath, DatabaseConfig.databaseName);
      final previewPath = join(databasePath, 'library_v2_preview.db');
      if (!await File(path).exists() && await File(previewPath).exists()) {
        await File(previewPath).copy(path);
      }

      return await openAt(path: path, factory: databaseFactory);
    } catch (_) {
      _database = null;
      rethrow;
    }
  }

  // Ho tro mo Database rieng cho kiem thu
  static Future<Database> openAt({
    required String path,
    required DatabaseFactory factory,
  }) async {
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: DatabaseConfig.databaseVersion,
        onConfigure: _onConfigure,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
        onDowngrade: _onDowngrade,
        onOpen: _onOpen,
      ),
    );
  }

  // Cau hinh SQLite
  static Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  // Khoi tao Database moi
  static Future<void> _onCreate(Database db, int version) async {
    await ReaderSchema.create(db);
    await AuthSchema.create(db);
    await BookSchema.create(db);
    await BorrowSchema.create(db);
    await FineSchema.create(db);
    await AuditSchema.create(db);

    await DatabaseIndexes.create(db);
    await StatisticsViews.create(db);
    await IntegrityTriggers.create(db);

    await RoleSeed.seed(db);
    await PermissionSeed.seed(db);
  }

  // Apply additive fixes to preview files already marked as V2.
  static Future<void> _onOpen(Database db) async {
    final triggers = await db.query(
      'sqlite_master',
      columns: ['name'],
      where: "type = 'trigger' AND name IN (?, ?, ?, ?)",
      whereArgs: [
        IntegrityTriggers.paymentInsert,
        'trg_fine_payment_update_limit',
        'trg_fine_amount_update_limit',
        'trg_fine_amount_insert_integer',
      ],
    );
    final fields = await db.rawQuery('PRAGMA table_info(users)');
    final addSessionEpoch = !fields.any(
      (field) => field['name'] == 'session_epoch',
    );
    if (triggers.length == 4 && !addSessionEpoch) return;
    await db.transaction((txn) async {
      if (addSessionEpoch) {
        await txn.execute(
          'ALTER TABLE users ADD COLUMN session_epoch INTEGER NOT NULL DEFAULT 0 CHECK(session_epoch >= 0)',
        );
      }
      if (triggers.length != 4) {
        await StatisticsViews.refreshStockViews(txn);
      }
      await IntegrityTriggers.create(txn);
    });
  }

  // Nang cap Database
  static Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion == 1 && newVersion == 2) {
      await MigrationV1ToV2.migrate(db);
      return;
    }

    throw UnsupportedError('Unsupported migration: $oldVersion -> $newVersion');
  }

  // Ngan ha phien ban Database
  static Future<void> _onDowngrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    throw UnsupportedError(
      'Database downgrade is not supported: '
      '$oldVersion -> $newVersion',
    );
  }

  // Kiem tra he thong can khoi tao Admin hay khong
  static Future<bool> needsAdminSetup({Database? database}) async {
    final db = database ?? await instance;

    final users = await db.query('users', columns: ['id'], limit: 1);

    return users.isEmpty;
  }

  static Future<void> setupAdmin(
    String initialPassword, {
    String username = 'admin',
    Database? database,
  }) async {
    final db = database ?? await instance;

    await db.transaction((txn) async {
      final users = await txn.query('users', columns: ['id'], limit: 1);

      if (users.isNotEmpty) {
        throw StateError('Initial account setup is already completed');
      }

      final id = await AdminSeed.seed(
        txn,
        initialPassword: initialPassword,
        username: username,
      );
      await txn.insert('audit_logs', {
        'action': 'ADMIN_SETUP',
        'entity_type': 'USER',
        'entity_id': id,
      });
    });
  }

  /// Offline maintenance on an operator-controlled database copy.
  static Future<void> recoverAdmin({
    required Database database,
    required String username,
    required String initialPassword,
  }) async {
    final login = username.trim();
    if (!RegExp(r'^[a-zA-Z0-9_.-]{3,40}$').hasMatch(login)) {
      throw ArgumentError('Tên quản trị phải có 3–40 ký tự hợp lệ.');
    }
    await database.transaction((txn) async {
      final admins = await txn.rawQuery('''
        SELECT u.password_hash FROM users u JOIN roles r ON r.id = u.role_id
        WHERE r.code = 'ADMIN' AND u.is_active = 1
      ''');
      if (admins.any(
        (row) => AdminSeed.hasSupportedHash(row['password_hash'] as String),
      )) {
        throw StateError(
          'Đã có quản trị viên hoạt động với mật khẩu hợp lệ về định dạng.',
        );
      }
      final requiredAccess = await txn.rawQuery('''
        SELECT p.code FROM role_permissions rp
        JOIN roles r ON r.id = rp.role_id
        JOIN permissions p ON p.id = rp.permission_id
        WHERE r.code = 'ADMIN' AND p.code IN ('USER_MANAGE', 'ROLE_MANAGE')
      ''');
      if (requiredAccess.length != 2) {
        throw StateError(
          'Vai trò ADMIN thiếu quyền quản trị. Cần sửa bản sao bằng quy trình bảo trì.',
        );
      }
      final id = await AdminSeed.seed(
        txn,
        initialPassword: initialPassword,
        username: login,
      );
      await txn.insert('audit_logs', {
        'action': 'ADMIN_RECOVERY',
        'entity_type': 'USER',
        'entity_id': id,
        'description': 'Tạo tài khoản quản trị qua bảo trì ngoại tuyến.',
      });
    });
  }

  // Lay phien ban Database
  static Future<int> getVersion() async {
    final db = await instance;
    return db.getVersion();
  }

  // Kiem tra tinh toan ven
  static Future<bool> checkIntegrity() async {
    final db = await instance;

    final result = await db.rawQuery('PRAGMA integrity_check');

    return result.length == 1 && result.first.values.first == 'ok';
  }

  // Kiem tra khoa ngoai
  static Future<bool> checkForeignKeys() async {
    final db = await instance;

    final result = await db.rawQuery('PRAGMA foreign_key_check');

    return result.isEmpty;
  }

  // Dong ket noi
  static Future<void> close() async {
    final pending = _database;

    if (pending == null) return;

    try {
      final db = await pending;

      if (db.isOpen) {
        await db.close();
      }
    } finally {
      _database = null;
    }
  }
}

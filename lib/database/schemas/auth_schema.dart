import 'package:sqflite/sqflite.dart';

class AuthSchema {
  AuthSchema._();

  static Future<void> create(DatabaseExecutor db) async {
    await _createRoles(db);
    await _createPermissions(db);
    await _createRolePermissions(db);
    await _createUsers(db);
  }

  // 1. Bang vai tro
  static Future<void> _createRoles(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE roles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        description TEXT
      )
    ''');
  }

  // 2. Bang quyen han
  static Future<void> _createPermissions(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE permissions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        description TEXT
      )
    ''');
  }

  // 3. Bang lien ket vai tro va quyen han
  static Future<void> _createRolePermissions(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE role_permissions (
        role_id INTEGER NOT NULL,
        permission_id INTEGER NOT NULL,

        PRIMARY KEY (role_id, permission_id),

        FOREIGN KEY (role_id)
          REFERENCES roles(id)
          ON DELETE CASCADE,

        FOREIGN KEY (permission_id)
          REFERENCES permissions(id)
          ON DELETE CASCADE
      )
    ''');
  }

  // 4. Bang tai khoan nguoi dung
  static Future<void> _createUsers(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,

        username TEXT NOT NULL COLLATE NOCASE UNIQUE,
        password_hash TEXT NOT NULL,

        full_name TEXT NOT NULL,
        email TEXT COLLATE NOCASE UNIQUE,
        phone TEXT,
        avatar_path TEXT,

        role_id INTEGER NOT NULL,
        reader_id INTEGER UNIQUE,

        is_active INTEGER NOT NULL DEFAULT 1
          CHECK(is_active IN (0, 1)),

        must_change_password INTEGER NOT NULL DEFAULT 0
          CHECK(must_change_password IN (0, 1)),

        session_epoch INTEGER NOT NULL DEFAULT 0 CHECK(session_epoch >= 0),

        last_login_at TEXT,

        created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,

        FOREIGN KEY (role_id)
          REFERENCES roles(id)
          ON DELETE RESTRICT,

        FOREIGN KEY (reader_id)
          REFERENCES readers(id)
          ON DELETE RESTRICT
      )
    ''');
  }
}

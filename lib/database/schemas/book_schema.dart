import 'package:sqflite/sqflite.dart';

class BookSchema {
  BookSchema._();

  static Future<void> create(DatabaseExecutor db) async {
    await _createCategories(db);
    await _createAuthors(db);
    await _createPublishers(db);
    await _createBooks(db);
    await _createBookAuthors(db);
    await _createBookCopies(db);
  }

  // 1. Quan ly the loai
  static Future<void> _createCategories(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL COLLATE NOCASE UNIQUE,
        description TEXT
      )
    ''');
  }

  // 2. Quan ly tac gia
  static Future<void> _createAuthors(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE authors (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        biography TEXT
      )
    ''');
  }

  // 3. Quan ly nha xuat ban
  static Future<void> _createPublishers(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE publishers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        address TEXT,
        phone TEXT,
        email TEXT
      )
    ''');
  }

  // 4. Quan ly dau sach
  static Future<void> _createBooks(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE books (
        id INTEGER PRIMARY KEY AUTOINCREMENT,

        isbn TEXT UNIQUE,
        title TEXT NOT NULL,

        category_id INTEGER,
        publisher_id INTEGER,

        publication_year INTEGER
          CHECK(publication_year > 0),

        description TEXT,
        cover_path TEXT,
        language TEXT DEFAULT 'vi',

        page_count INTEGER
          CHECK(page_count > 0),

        is_active INTEGER NOT NULL DEFAULT 1
          CHECK(is_active IN (0, 1)),

        created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,

        FOREIGN KEY (category_id)
          REFERENCES categories(id)
          ON DELETE RESTRICT,

        FOREIGN KEY (publisher_id)
          REFERENCES publishers(id)
          ON DELETE RESTRICT
      )
    ''');
  }

  // 5. Lien ket sach va tac gia
  static Future<void> _createBookAuthors(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE book_authors (
        book_id INTEGER NOT NULL,
        author_id INTEGER NOT NULL,

        PRIMARY KEY (book_id, author_id),

        FOREIGN KEY (book_id)
          REFERENCES books(id)
          ON DELETE CASCADE,

        FOREIGN KEY (author_id)
          REFERENCES authors(id)
          ON DELETE RESTRICT
      )
    ''');
  }

  // 6. Quan ly tung cuon sach vat ly
  static Future<void> _createBookCopies(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE book_copies (
        id INTEGER PRIMARY KEY AUTOINCREMENT,

        book_id INTEGER NOT NULL,

        copy_code TEXT NOT NULL UNIQUE,
        barcode TEXT UNIQUE,
        shelf_location TEXT,

        condition TEXT NOT NULL DEFAULT 'GOOD'
          CHECK(condition IN (
            'GOOD',
            'DAMAGED'
          )),

        status TEXT NOT NULL DEFAULT 'AVAILABLE'
          CHECK(status IN (
            'AVAILABLE',
            'BORROWED',
            'LOST',
            'MAINTENANCE',
            'RETIRED'
          )),

        acquired_at TEXT,

        price INTEGER NOT NULL DEFAULT 0
          CHECK(price >= 0),

        FOREIGN KEY (book_id)
          REFERENCES books(id)
          ON DELETE RESTRICT
      )
    ''');
  }
}

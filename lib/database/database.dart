import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

String hashPassword(String s) => sha256.convert(utf8.encode(s)).toString();

class AppDatabase {
  static Future<Database>? _db;
  static Future<Database> get instance => _db ??= _open();

  static Future<Database> _open() async => openDatabase(
        join(await getDatabasesPath(), 'library.db'),
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _create,
      );

  static Future<void> _create(Database db, int version) async {
    const id = 'id INTEGER PRIMARY KEY AUTOINCREMENT';
    await db.execute('CREATE TABLE users($id, username TEXT UNIQUE, password TEXT)');
    await db.execute('CREATE TABLE readers($id, name TEXT NOT NULL, phone TEXT NOT NULL)');
    await db.execute('''CREATE TABLE books($id, title TEXT NOT NULL, author TEXT NOT NULL,
      total INTEGER CHECK(total >= 0), available INTEGER CHECK(available >= 0))''');
    await db.execute('''CREATE TABLE borrow_slips($id,
      reader_id INTEGER NOT NULL REFERENCES readers(id),
      book_id INTEGER NOT NULL REFERENCES books(id),
      due_date TEXT NOT NULL, return_date TEXT, fine INTEGER NOT NULL DEFAULT 0)''');

    await db.insert('users', {'username': 'admin', 'password': hashPassword('123456')});
    await db.insert('books',
        {'title': 'Lập trình Dart', 'author': 'Nhiều tác giả', 'total': 3, 'available': 3});
    await db.insert('readers', {'name': 'Độc giả mẫu', 'phone': '0900000000'});
  }
}

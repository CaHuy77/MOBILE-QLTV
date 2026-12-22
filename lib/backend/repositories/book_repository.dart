import '../../database/database.dart';
import '../../models/book.dart';

class BookRepository {
  // Lấy danh sách sách và tìm kiếm
  Future<List<Book>> getAll({
    String keyword = '',
    bool includeInactive = true,
  }) async {
    final db = await AppDatabase.instance;
    final search = '%${keyword.trim()}%';

    final rows = await db.rawQuery('''
      SELECT
        b.*,

        c.name AS category_name,
        p.name AS publisher_name,

        COALESCE((
          SELECT GROUP_CONCAT(a.name, '|||')
          FROM book_authors ba
          JOIN authors a ON a.id = ba.author_id
          WHERE ba.book_id = b.id
        ), '') AS authors,

        (
          SELECT COUNT(*)
          FROM book_copies bc
          WHERE bc.book_id = b.id
          AND bc.status != 'RETIRED'
        ) AS total,

        (
          SELECT COUNT(*)
          FROM book_copies bc
          WHERE bc.book_id = b.id
          AND bc.status = 'AVAILABLE'
        ) AS available,

        (
          SELECT COUNT(*)
          FROM book_copies bc
          WHERE bc.book_id = b.id
          AND bc.status = 'BORROWED'
        ) AS borrowed

      FROM books b

      LEFT JOIN categories c
        ON c.id = b.category_id

      LEFT JOIN publishers p
        ON p.id = b.publisher_id

      WHERE
        (? = 1 OR b.is_active = 1)
        AND (
          b.title LIKE ? COLLATE NOCASE

          OR COALESCE(b.isbn, '') LIKE ? COLLATE NOCASE

          OR EXISTS (
            SELECT 1
            FROM book_authors ba
            JOIN authors a ON a.id = ba.author_id
            WHERE ba.book_id = b.id
            AND a.name LIKE ? COLLATE NOCASE
          )
        )

      ORDER BY b.title COLLATE NOCASE
    ''', [
      includeInactive ? 1 : 0,
      search,
      search,
      search,
    ]);

    return rows.map((e) => Book.fromMap(e)).toList();
  }

  // Lấy thông tin một quyển sách
  Future<Book?> getById(int id) async {
    final books = await getAll();

    for (final book in books) {
      if (book.id == id) {
        return book;
      }
    }

    return null;
  }

  // Thêm hoặc cập nhật sách
  Future<void> save(
    Book book, {
    required int totalCopies,
  }) async {
    final db = await AppDatabase.instance;

    final title = book.title.trim();

    if (title.isEmpty) {
      throw ArgumentError('Tên sách không được để trống.');
    }

    if (totalCopies < 0) {
      throw ArgumentError('Số lượng sách không hợp lệ.');
    }

    await db.transaction((txn) async {
      // Tìm hoặc tạo thể loại
      final categoryId = await _findOrCreateCategory(
        txn,
        book.categoryName,
      );

      // Tìm hoặc tạo nhà xuất bản
      final publisherId = await _findOrCreatePublisher(
        txn,
        book.publisherName,
      );

      int bookId;

      if (book.id == null) {
        // Thêm sách mới
        bookId = await txn.insert('books', {
          'isbn': _clean(book.isbn),
          'title': title,
          'category_id': categoryId,
          'publisher_id': publisherId,
          'publication_year': book.publicationYear,
          'page_count': book.pageCount,
          'description': _clean(book.description),
          'language': book.language,
          'is_active': book.isActive ? 1 : 0,
        });
      } else {
        // Cập nhật sách
        bookId = book.id!;

        await txn.update(
          'books',
          {
            'isbn': _clean(book.isbn),
            'title': title,
            'category_id': categoryId,
            'publisher_id': publisherId,
            'publication_year': book.publicationYear,
            'page_count': book.pageCount,
            'description': _clean(book.description),
            'language': book.language,
            'is_active': book.isActive ? 1 : 0,
            'updated_at': DateTime.now().toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [bookId],
        );
      }

      // Cập nhật danh sách tác giả
      await txn.delete(
        'book_authors',
        where: 'book_id = ?',
        whereArgs: [bookId],
      );

      final authorNames = book.authors
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toSet();

      for (final name in authorNames) {
        final result = await txn.query(
          'authors',
          columns: ['id'],
          where: 'name = ? COLLATE NOCASE',
          whereArgs: [name],
          limit: 1,
        );

        final authorId = result.isNotEmpty
            ? result.first['id'] as int
            : await txn.insert('authors', {
                'name': name,
              });

        await txn.insert('book_authors', {
          'book_id': bookId,
          'author_id': authorId,
        });
      }

      // Kiểm tra số lượng bản sách hiện tại
      final inventory = await txn.rawQuery('''
        SELECT
          COUNT(*) AS total,

          SUM(
            CASE WHEN status = 'AVAILABLE'
            THEN 1 ELSE 0 END
          ) AS available,

          SUM(
            CASE WHEN status = 'BORROWED'
            THEN 1 ELSE 0 END
          ) AS borrowed

        FROM book_copies
        WHERE book_id = ?
        AND status != 'RETIRED'
      ''', [bookId]);

      final currentTotal =
          inventory.first['total'] as int? ?? 0;

      final available =
          inventory.first['available'] as int? ?? 0;

      final borrowed =
          inventory.first['borrowed'] as int? ?? 0;

      // Không cho giảm số lượng thấp hơn số sách đang mượn
      if (totalCopies < borrowed) {
        throw StateError(
          'Không thể giảm số lượng xuống dưới $borrowed cuốn đang được mượn.',
        );
      }

      // Thêm bản sách
      if (totalCopies > currentTotal) {
        final addCount = totalCopies - currentTotal;

        for (int i = 0; i < addCount; i++) {
          final uniqueCode =
              'B${bookId.toString().padLeft(6, '0')}-'
              '${DateTime.now().microsecondsSinceEpoch}-$i';

          await txn.insert('book_copies', {
            'book_id': bookId,
            'copy_code': uniqueCode,
            'condition': 'GOOD',
            'status': 'AVAILABLE',
            'price': 0,
          });
        }
      }

      // Giảm bản sách
      else if (totalCopies < currentTotal) {
        final removeCount = currentTotal - totalCopies;

        if (available < removeCount) {
          throw StateError(
            'Chỉ có $available cuốn có thể giảm số lượng.',
          );
        }

        final copies = await txn.query(
          'book_copies',
          columns: ['id'],
          where: "book_id = ? AND status = 'AVAILABLE'",
          whereArgs: [bookId],
          orderBy: 'id DESC',
          limit: removeCount,
        );

        for (final copy in copies) {
          await txn.update(
            'book_copies',
            {'status': 'RETIRED'},
            where: 'id = ?',
            whereArgs: [copy['id']],
          );
        }
      }
    });
  }

  // Xóa sách
  Future<void> delete(int id) async {
    final db = await AppDatabase.instance;

    await db.transaction((txn) async {
      // Kiểm tra lịch sử mượn
      final result = await txn.rawQuery('''
        SELECT COUNT(*) AS amount

        FROM borrow_details d

        JOIN book_copies c
          ON c.id = d.copy_id

        WHERE c.book_id = ?
      ''', [id]);

      final used = result.first['amount'] as int? ?? 0;

      if (used > 0) {
        throw StateError(
          'Sách đã có lịch sử mượn. '
          'Không thể xóa, hãy ngừng kinh doanh sách.',
        );
      }

      await txn.delete(
        'book_authors',
        where: 'book_id = ?',
        whereArgs: [id],
      );

      await txn.delete(
        'book_copies',
        where: 'book_id = ?',
        whereArgs: [id],
      );

      final deleted = await txn.delete(
        'books',
        where: 'id = ?',
        whereArgs: [id],
      );

      if (deleted == 0) {
        throw StateError('Không tìm thấy sách cần xóa.');
      }
    });
  }

  // Kích hoạt hoặc ngừng kinh doanh
  Future<void> setActive(int id, bool active) async {
    final db = await AppDatabase.instance;

    await db.update(
      'books',
      {
        'is_active': active ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Tìm hoặc tạo thể loại
  Future<int?> _findOrCreateCategory(
    dynamic txn,
    String? value,
  ) async {
    final name = value?.trim() ?? '';

    if (name.isEmpty) return null;

    final rows = await txn.query(
      'categories',
      columns: ['id'],
      where: 'name = ? COLLATE NOCASE',
      whereArgs: [name],
      limit: 1,
    );

    if (rows.isNotEmpty) {
      return rows.first['id'] as int;
    }

    return txn.insert('categories', {
      'name': name,
    });
  }

  // Tìm hoặc tạo nhà xuất bản
  Future<int?> _findOrCreatePublisher(
    dynamic txn,
    String? value,
  ) async {
    final name = value?.trim() ?? '';

    if (name.isEmpty) return null;

    final rows = await txn.query(
      'publishers',
      columns: ['id'],
      where: 'name = ? COLLATE NOCASE',
      whereArgs: [name],
      limit: 1,
    );

    if (rows.isNotEmpty) {
      return rows.first['id'] as int;
    }

    return txn.insert('publishers', {
      'name': name,
    });
  }

  // Xử lý chuỗi rỗng
  String? _clean(String? value) {
    final result = value?.trim();

    if (result == null || result.isEmpty) {
      return null;
    }

    return result;
  }
}
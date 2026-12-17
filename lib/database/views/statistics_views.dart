import 'package:sqflite/sqflite.dart';

class StatisticsViews {
  StatisticsViews._();

  static Future<void> refreshStockViews(DatabaseExecutor db) async {
    await db.execute('DROP VIEW v_dashboard_summary');
    await db.execute('DROP VIEW v_book_inventory');
    await _createBookInventory(db);
    await _createDashboardSummary(db);
  }

  static Future<void> create(DatabaseExecutor db) async {
    await _createBookInventory(db);
    await _createBorrowStatus(db);
    await _createOverdueBooks(db);
    await _createReaderHistory(db);
    await _createPopularBooks(db);
    await _createMonthlyBorrows(db);
    await _createFineSummary(db);
    await _createDashboardSummary(db);
  }

  // 1. Thong ke kho sach
  static Future<void> _createBookInventory(DatabaseExecutor db) async {
    await db.execute('''
      CREATE VIEW v_book_inventory AS
      SELECT
        b.id AS book_id,
        b.title,
        b.isbn,
        b.is_active,
        SUM(CASE WHEN bc.status != 'RETIRED' THEN 1 ELSE 0 END) AS total,
        SUM(CASE WHEN b.is_active = 1 AND bc.status = 'AVAILABLE'
          AND bc.condition = 'GOOD' AND NOT EXISTS (
            SELECT 1 FROM borrow_details bd
            WHERE bd.copy_id = bc.id AND bd.status = 'BORROWING')
          THEN 1 ELSE 0 END) AS available,
        SUM(CASE WHEN bc.status = 'BORROWED'
          THEN 1 ELSE 0 END) AS borrowed,
        SUM(CASE WHEN bc.status = 'LOST'
          THEN 1 ELSE 0 END) AS lost,
        SUM(CASE WHEN bc.status = 'MAINTENANCE'
          THEN 1 ELSE 0 END) AS maintenance,
        SUM(CASE WHEN bc.status = 'RETIRED'
          THEN 1 ELSE 0 END) AS retired
      FROM books b
      LEFT JOIN book_copies bc ON bc.book_id = b.id
      GROUP BY b.id
    ''');
  }

  // 2. Trang thai muon tra
  static Future<void> _createBorrowStatus(DatabaseExecutor db) async {
    await db.execute('''
      CREATE VIEW v_borrow_status AS
      SELECT
        bd.id AS borrow_detail_id,
        bs.id AS slip_id,
        bs.slip_code,
        r.id AS reader_id,
        r.name AS reader_name,
        b.id AS book_id,
        b.title AS book_title,
        bc.copy_code,
        bs.borrowed_at,
        bd.due_date,
        bd.return_date,
        bd.status,
        CASE
          WHEN bd.status = 'BORROWING'
            AND DATE(bd.due_date) < DATE('now', 'localtime')
          THEN 'OVERDUE'
          ELSE bd.status
        END AS display_status
      FROM borrow_details bd
      JOIN borrow_slips bs ON bs.id = bd.slip_id
      JOIN readers r ON r.id = bs.reader_id
      JOIN book_copies bc ON bc.id = bd.copy_id
      JOIN books b ON b.id = bc.book_id
    ''');
  }

  // 3. Danh sach sach qua han
  static Future<void> _createOverdueBooks(DatabaseExecutor db) async {
    await db.execute('''
      CREATE VIEW v_overdue_books AS
      SELECT
        *,
        CAST(
          JULIANDAY(DATE('now', 'localtime'))
          - JULIANDAY(DATE(due_date))
          AS INTEGER
        ) AS overdue_days
      FROM v_borrow_status
      WHERE display_status = 'OVERDUE'
    ''');
  }

  // 4. Lich su muon sach cua doc gia
  static Future<void> _createReaderHistory(DatabaseExecutor db) async {
    await db.execute('''
      CREATE VIEW v_reader_history AS
      SELECT
        vbs.*,
        COALESCE((
          SELECT SUM(f.amount)
          FROM fines f
          WHERE f.borrow_detail_id = vbs.borrow_detail_id
        ), 0) AS total_fine,
        (
          SELECT COUNT(*)
          FROM renewals rn
          WHERE rn.borrow_detail_id = vbs.borrow_detail_id
        ) AS renewal_count
      FROM v_borrow_status vbs
    ''');
  }

  // 5. Sach duoc muon nhieu
  static Future<void> _createPopularBooks(DatabaseExecutor db) async {
    await db.execute('''
      CREATE VIEW v_popular_books AS
      SELECT
        b.id AS book_id,
        b.title,
        COUNT(bd.id) AS borrow_count
      FROM books b
      LEFT JOIN book_copies bc ON bc.book_id = b.id
      LEFT JOIN borrow_details bd ON bd.copy_id = bc.id
      GROUP BY b.id
    ''');
  }

  // 6. Thong ke muon sach theo thang
  static Future<void> _createMonthlyBorrows(DatabaseExecutor db) async {
    await db.execute('''
      CREATE VIEW v_monthly_borrows AS
      SELECT
        STRFTIME('%Y-%m', bs.borrowed_at) AS month,
        COUNT(DISTINCT bs.id) AS total_slips,
        COUNT(bd.id) AS total_borrows,
        COUNT(DISTINCT bs.reader_id) AS total_readers
      FROM borrow_slips bs
      JOIN borrow_details bd ON bd.slip_id = bs.id
      WHERE bs.borrowed_at IS NOT NULL
      GROUP BY STRFTIME('%Y-%m', bs.borrowed_at)
    ''');
  }

  // 7. Thong ke tien phat
  static Future<void> _createFineSummary(DatabaseExecutor db) async {
    await db.execute('''
      CREATE VIEW v_fine_summary AS
      SELECT
        f.id AS fine_id,
        f.borrow_detail_id,
        f.fine_type,
        f.amount AS total_amount,
        COALESCE(SUM(fp.amount), 0) AS paid_amount,
        f.amount - COALESCE(SUM(fp.amount), 0)
          AS remaining_amount,
        CASE
          WHEN COALESCE(SUM(fp.amount), 0) >= f.amount
            THEN 'PAID'
          WHEN COALESCE(SUM(fp.amount), 0) > 0
            THEN 'PARTIAL'
          ELSE 'UNPAID'
        END AS payment_status
      FROM fines f
      LEFT JOIN fine_payments fp ON fp.fine_id = f.id
      GROUP BY f.id
    ''');
  }

  // 8. Thong ke dashboard
  static Future<void> _createDashboardSummary(DatabaseExecutor db) async {
    await db.execute('''
      CREATE VIEW v_dashboard_summary AS
      SELECT
        (SELECT COUNT(*) FROM users)
          AS total_users,

        (SELECT COUNT(*) FROM readers)
          AS total_readers,

        (SELECT COUNT(*) FROM readers
          WHERE status = 'ACTIVE'
          AND (expired_at IS NULL
            OR DATE(expired_at) >= DATE('now', 'localtime')))
          AS active_readers,

        (SELECT COUNT(*) FROM books)
          AS total_titles,

        (SELECT COALESCE(SUM(total), 0) FROM v_book_inventory)
          AS total_copies,

        (SELECT COALESCE(SUM(available), 0) FROM v_book_inventory)
          AS available_copies,

        (SELECT COUNT(*) FROM book_copies
          WHERE status = 'BORROWED')
          AS borrowed_copies,

        (SELECT COUNT(*) FROM borrow_slips)
          AS total_borrow_slips,

        (SELECT COUNT(*) FROM borrow_details
          WHERE status = 'RETURNED')
          AS total_returns,

        (SELECT COUNT(*) FROM v_overdue_books)
          AS overdue_count,

        (SELECT COALESCE(SUM(total_amount), 0)
          FROM v_fine_summary)
          AS total_fines,

        (SELECT COALESCE(SUM(paid_amount), 0)
          FROM v_fine_summary)
          AS paid_fines,

        (SELECT COALESCE(SUM(remaining_amount), 0)
          FROM v_fine_summary)
          AS unpaid_fines
    ''');
  }
}

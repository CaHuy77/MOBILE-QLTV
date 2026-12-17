import 'package:sqflite/sqflite.dart';

class DatabaseIndexes {
  DatabaseIndexes._();

  static Future<void> create(DatabaseExecutor db) async {
    const statements = <String>[
      // AUTH
      'CREATE INDEX idx_users_role ON users(role_id)',

      'CREATE INDEX idx_users_active ON users(is_active)',

      'CREATE INDEX idx_role_permissions_permission '
          'ON role_permissions(permission_id)',

      // READERS
      'CREATE INDEX idx_readers_name ON readers(name)',

      'CREATE INDEX idx_readers_phone ON readers(phone)',

      'CREATE INDEX idx_readers_status ON readers(status)',

      // BOOKS
      'CREATE INDEX idx_books_title ON books(title)',

      'CREATE INDEX idx_books_category ON books(category_id)',

      'CREATE INDEX idx_books_publisher ON books(publisher_id)',

      'CREATE INDEX idx_authors_name ON authors(name)',

      'CREATE INDEX idx_book_authors_author '
          'ON book_authors(author_id)',

      'CREATE INDEX idx_book_copies_book_status '
          'ON book_copies(book_id, status)',

      // BORROW
      'CREATE INDEX idx_borrow_slips_reader '
          'ON borrow_slips(reader_id)',

      'CREATE INDEX idx_borrow_slips_created_by '
          'ON borrow_slips(created_by)',

      'CREATE INDEX idx_borrow_slips_date '
          'ON borrow_slips(borrowed_at)',

      'CREATE INDEX idx_borrow_details_copy '
          'ON borrow_details(copy_id)',

      'CREATE INDEX idx_borrow_details_status_due '
          'ON borrow_details(status, due_date)',

      'CREATE INDEX idx_borrow_details_returned_by '
          'ON borrow_details(returned_by)',

      // Prevent duplicate active borrowing
      '''
      CREATE UNIQUE INDEX idx_unique_active_borrow
      ON borrow_details(copy_id)
      WHERE status = 'BORROWING'
      ''',

      // RENEWALS
      'CREATE INDEX idx_renewals_detail '
          'ON renewals(borrow_detail_id)',

      'CREATE INDEX idx_renewals_user '
          'ON renewals(renewed_by)',

      // FINES
      'CREATE INDEX idx_fines_created_by '
          'ON fines(created_by)',

      'CREATE INDEX idx_fine_payments_fine '
          'ON fine_payments(fine_id)',

      'CREATE INDEX idx_fine_payments_date '
          'ON fine_payments(paid_at)',

      'CREATE INDEX idx_fine_payments_user '
          'ON fine_payments(received_by)',

      // AUDIT LOGS
      'CREATE INDEX idx_audit_logs_user '
          'ON audit_logs(user_id)',

      'CREATE INDEX idx_audit_logs_action '
          'ON audit_logs(action)',

      'CREATE INDEX idx_audit_logs_date '
          'ON audit_logs(created_at)',

      'CREATE INDEX idx_audit_logs_entity '
          'ON audit_logs(entity_type, entity_id)',
    ];

    for (final statement in statements) {
      await db.execute(statement);
    }
  }
}

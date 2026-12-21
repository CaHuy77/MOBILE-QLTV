import 'package:sqflite/sqflite.dart';

class IntegrityTriggers {
  IntegrityTriggers._();

  static const paymentInsert = 'trg_fine_payment_insert_limit';

  static Future<void> create(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TRIGGER IF NOT EXISTS $paymentInsert
      BEFORE INSERT ON fine_payments
      WHEN typeof(NEW.amount) != 'integer' OR NEW.amount > (SELECT amount FROM fines WHERE id = NEW.fine_id)
        - COALESCE((SELECT SUM(amount) FROM fine_payments
                    WHERE fine_id = NEW.fine_id), 0)
      BEGIN
        SELECT RAISE(ABORT, 'Fine payment exceeds balance');
      END
    ''');
    await db.execute('''
      CREATE TRIGGER IF NOT EXISTS trg_fine_payment_update_limit
      BEFORE UPDATE OF amount, fine_id ON fine_payments
      WHEN typeof(NEW.amount) != 'integer' OR NEW.amount > (SELECT amount FROM fines WHERE id = NEW.fine_id)
        - COALESCE((SELECT SUM(amount) FROM fine_payments
                    WHERE fine_id = NEW.fine_id AND id != OLD.id), 0)
      BEGIN
        SELECT RAISE(ABORT, 'Fine payment exceeds balance');
      END
    ''');
    await db.execute('''
      CREATE TRIGGER IF NOT EXISTS trg_fine_amount_update_limit
      BEFORE UPDATE OF amount ON fines
      WHEN typeof(NEW.amount) != 'integer' OR NEW.amount < COALESCE((SELECT SUM(amount) FROM fine_payments
                                  WHERE fine_id = OLD.id), 0)
      BEGIN
        SELECT RAISE(ABORT, 'Fine amount below payments');
      END
    ''');
    await db.execute('''
      CREATE TRIGGER IF NOT EXISTS trg_fine_amount_insert_integer
      BEFORE INSERT ON fines
      WHEN typeof(NEW.amount) != 'integer'
      BEGIN
        SELECT RAISE(ABORT, 'Fine amount must be an integer');
      END
    ''');
  }
}

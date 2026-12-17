import 'package:sqflite/sqflite.dart';

import '../../database/database_dates.dart';

class AuditRepository {
  const AuditRepository();

  Future<void> record(
    DatabaseExecutor db, {
    required int actorId,
    required String action,
    required String entity,
    required int entityId,
    String? description,
  }) async {
    await db.insert('audit_logs', {
      'user_id': actorId,
      'action': action,
      'entity_type': entity,
      'entity_id': entityId,
      'description': description,
      'created_at': DatabaseDates.nowUtc(),
    });
  }
}

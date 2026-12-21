import 'package:sqflite/sqflite.dart';

import 'database_v2.dart';

/// Compatibility entry point for the original library screens.
///
/// All repositories now share the versioned V2 database. V1 files are upgraded
/// in place by AppDatabaseV2's 1 -> 2 migration.
class AppDatabase {
  AppDatabase._();

  static Future<Database> get instance => AppDatabaseV2.instance;

  static Future<void> close() => AppDatabaseV2.close();
}

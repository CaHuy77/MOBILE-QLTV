class DatabaseConfig {
  DatabaseConfig._();

  static const String databaseName = 'library_v2_preview.db';

  static const int databaseVersion = 2;

  static const int defaultBorrowDays = 14;

  static const int overdueFinePerDay = 5000;
}

class DatabaseDates {
  DatabaseDates._();

  static final _sqliteUtc = RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$');

  static DateTime? parse(String? value) => value == null
      ? null
      : DateTime.parse(_sqliteUtc.hasMatch(value) ? '${value}Z' : value);

  static String day(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static DateTime? parseDay(String? value) {
    if (value == null) return null;
    final calendarDay = value.length >= 10 ? value.substring(0, 10) : value;
    final date = DateTime.tryParse(calendarDay);
    return date != null && day(date) == calendarDay ? date : null;
  }

  static String nowUtc() => DateTime.now().toUtc().toIso8601String();
}

class MonthlyBorrow {
  final String month;

  final int totalSlips;
  final int totalBorrows;
  final int totalReaders;

  const MonthlyBorrow({
    required this.month,
    required this.totalSlips,
    required this.totalBorrows,
    required this.totalReaders,
  });

  factory MonthlyBorrow.fromMap(Map<String, dynamic> map) {
    return MonthlyBorrow(
      month: map['month'] as String,
      totalSlips: map['total_slips'] as int,
      totalBorrows: map['total_borrows'] as int,
      totalReaders: map['total_readers'] as int,
    );
  }

  int get year => int.parse(month.split('-')[0]);

  int get monthNumber => int.parse(month.split('-')[1]);

  String get displayMonth => '$monthNumber/$year';

  double get averageBooksPerSlip =>
      totalSlips == 0 ? 0.0 : totalBorrows / totalSlips;
}

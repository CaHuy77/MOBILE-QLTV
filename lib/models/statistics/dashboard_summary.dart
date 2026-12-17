class DashboardSummary {
  final int totalUsers;

  final int totalReaders;
  final int activeReaders;

  final int totalTitles;
  final int totalCopies;
  final int availableCopies;
  final int borrowedCopies;

  final int totalBorrowSlips;
  final int totalReturns;
  final int overdueCount;

  final int totalFines;
  final int paidFines;
  final int unpaidFines;

  const DashboardSummary({
    required this.totalUsers,
    required this.totalReaders,
    required this.activeReaders,
    required this.totalTitles,
    required this.totalCopies,
    required this.availableCopies,
    required this.borrowedCopies,
    required this.totalBorrowSlips,
    required this.totalReturns,
    required this.overdueCount,
    required this.totalFines,
    required this.paidFines,
    required this.unpaidFines,
  });

  factory DashboardSummary.fromMap(Map<String, dynamic> map) {
    return DashboardSummary(
      totalUsers: map['total_users'] as int,
      totalReaders: map['total_readers'] as int,
      activeReaders: map['active_readers'] as int,
      totalTitles: map['total_titles'] as int,
      totalCopies: map['total_copies'] as int,
      availableCopies: map['available_copies'] as int,
      borrowedCopies: map['borrowed_copies'] as int,
      totalBorrowSlips: map['total_borrow_slips'] as int,
      totalReturns: map['total_returns'] as int,
      overdueCount: map['overdue_count'] as int,
      totalFines: map['total_fines'] as int,
      paidFines: map['paid_fines'] as int,
      unpaidFines: map['unpaid_fines'] as int,
    );
  }

  int get nonActiveReaders => totalReaders - activeReaders;

  double get activeReaderRate =>
      totalReaders == 0 ? 0.0 : activeReaders / totalReaders;

  double get borrowedCopyRate =>
      totalCopies == 0 ? 0.0 : borrowedCopies / totalCopies;

  double get finePaymentRate => totalFines == 0 ? 0.0 : paidFines / totalFines;
}

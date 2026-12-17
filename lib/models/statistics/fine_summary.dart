import '../fine/fine.dart';

enum FinePaymentStatus {
  unpaid,
  partial,
  paid;

  String get databaseValue => name.toUpperCase();

  static FinePaymentStatus fromValue(String value) {
    return FinePaymentStatus.values.firstWhere(
      (status) => status.databaseValue == value,
    );
  }
}

class FineSummary {
  final int fineId;
  final int borrowDetailId;

  final FineType fineType;

  final int totalAmount;
  final int paidAmount;
  final int remainingAmount;

  final FinePaymentStatus paymentStatus;

  const FineSummary({
    required this.fineId,
    required this.borrowDetailId,
    required this.fineType,
    required this.totalAmount,
    required this.paidAmount,
    required this.remainingAmount,
    required this.paymentStatus,
  });

  factory FineSummary.fromMap(Map<String, dynamic> map) {
    return FineSummary(
      fineId: map['fine_id'] as int,
      borrowDetailId: map['borrow_detail_id'] as int,
      fineType: FineType.fromValue(map['fine_type'] as String),
      totalAmount: map['total_amount'] as int,
      paidAmount: map['paid_amount'] as int,
      remainingAmount: map['remaining_amount'] as int,
      paymentStatus: FinePaymentStatus.fromValue(
        map['payment_status'] as String,
      ),
    );
  }

  bool get isPaid => paymentStatus == FinePaymentStatus.paid;

  bool get isPartial => paymentStatus == FinePaymentStatus.partial;

  bool get isUnpaid => paymentStatus == FinePaymentStatus.unpaid;

  double get paymentRate => totalAmount == 0 ? 0.0 : paidAmount / totalAmount;
}

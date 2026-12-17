enum PaymentMethod {
  cash,
  bankTransfer,
  other;

  String get databaseValue {
    switch (this) {
      case PaymentMethod.cash:
        return 'CASH';
      case PaymentMethod.bankTransfer:
        return 'BANK_TRANSFER';
      case PaymentMethod.other:
        return 'OTHER';
    }
  }

  static PaymentMethod fromValue(String value) {
    return PaymentMethod.values.firstWhere(
      (method) => method.databaseValue == value,
    );
  }
}

class FinePayment {
  final int? id;

  final int fineId;
  final int amount;

  final PaymentMethod paymentMethod;

  final DateTime? paidAt;
  final int receivedBy;

  final String? notes;

  const FinePayment({
    this.id,
    required this.fineId,
    required this.amount,
    this.paymentMethod = PaymentMethod.cash,
    this.paidAt,
    required this.receivedBy,
    this.notes,
  });

  factory FinePayment.fromMap(Map<String, dynamic> map) {
    return FinePayment(
      id: map['id'] as int?,
      fineId: map['fine_id'] as int,
      amount: map['amount'] as int,
      paymentMethod: PaymentMethod.fromValue(map['payment_method'] as String),
      paidAt: _parseDate(map['paid_at']),
      receivedBy: map['received_by'] as int,
      notes: map['notes'] as String?,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;

    final text = value as String;

    final sqliteFormat = RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$');

    return DateTime.parse(sqliteFormat.hasMatch(text) ? '${text}Z' : text);
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'fine_id': fineId,
      'amount': amount,
      'payment_method': paymentMethod.databaseValue,
      if (paidAt != null) 'paid_at': paidAt!.toUtc().toIso8601String(),
      'received_by': receivedBy,
      'notes': notes,
    };
  }

  bool get isCash => paymentMethod == PaymentMethod.cash;

  bool get isBankTransfer => paymentMethod == PaymentMethod.bankTransfer;

  bool get isValid => amount > 0;
}

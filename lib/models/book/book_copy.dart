enum BookCondition {
  good,
  damaged;

  String get databaseValue => name.toUpperCase();

  static BookCondition fromValue(String value) {
    return BookCondition.values.firstWhere(
      (condition) => condition.databaseValue == value,
    );
  }
}

enum BookCopyStatus {
  available,
  borrowed,
  lost,
  maintenance,
  retired;

  String get databaseValue => name.toUpperCase();

  static BookCopyStatus fromValue(String value) {
    return BookCopyStatus.values.firstWhere(
      (status) => status.databaseValue == value,
    );
  }
}

class BookCopy {
  final int? id;

  final int bookId;
  final String copyCode;

  final String? barcode;
  final String? shelfLocation;

  final BookCondition condition;
  final BookCopyStatus status;

  final DateTime? acquiredAt;

  final int price;

  const BookCopy({
    this.id,
    required this.bookId,
    required this.copyCode,
    this.barcode,
    this.shelfLocation,
    this.condition = BookCondition.good,
    this.status = BookCopyStatus.available,
    this.acquiredAt,
    this.price = 0,
  });

  factory BookCopy.fromMap(Map<String, dynamic> map) {
    return BookCopy(
      id: map['id'] as int?,
      bookId: map['book_id'] as int,
      copyCode: map['copy_code'] as String,
      barcode: map['barcode'] as String?,
      shelfLocation: map['shelf_location'] as String?,
      condition: BookCondition.fromValue(map['condition'] as String),
      status: BookCopyStatus.fromValue(map['status'] as String),
      acquiredAt: _parseDate(map['acquired_at']),
      price: map['price'] as int,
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
      'book_id': bookId,
      'copy_code': copyCode,
      'barcode': barcode,
      'shelf_location': shelfLocation,
      'condition': condition.databaseValue,
      'status': status.databaseValue,
      'acquired_at': acquiredAt?.toUtc().toIso8601String(),
      'price': price,
    };
  }

  bool get isAvailable => status == BookCopyStatus.available;

  bool get isBorrowed => status == BookCopyStatus.borrowed;

  bool get isLost => status == BookCopyStatus.lost;

  bool get isMaintenance => status == BookCopyStatus.maintenance;

  bool get isRetired => status == BookCopyStatus.retired;

  bool get isDamaged => condition == BookCondition.damaged;

  bool get canBorrow => isAvailable && !isDamaged;
}

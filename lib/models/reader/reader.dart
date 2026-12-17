import '../../database/database_dates.dart';

enum ReaderStatus {
  active,
  suspended,
  inactive;

  String get databaseValue => name.toUpperCase();

  static ReaderStatus fromValue(String value) {
    return ReaderStatus.values.firstWhere(
      (status) => status.databaseValue == value,
    );
  }
}

class Reader {
  final int? id;
  final String readerCode;
  final String name;
  final String phone;
  final String? email;
  final String? address;

  final DateTime? dateOfBirth;
  final DateTime? registeredAt;
  final DateTime? expiredAt;

  final ReaderStatus status;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Reader({
    this.id,
    required this.readerCode,
    required this.name,
    required this.phone,
    this.email,
    this.address,
    this.dateOfBirth,
    this.registeredAt,
    this.expiredAt,
    this.status = ReaderStatus.active,
    this.createdAt,
    this.updatedAt,
  });

  factory Reader.fromMap(Map<String, dynamic> map) {
    return Reader(
      id: map['id'] as int?,
      readerCode: map['reader_code'] as String,
      name: map['name'] as String,
      phone: map['phone'] as String,
      email: map['email'] as String?,
      address: map['address'] as String?,
      dateOfBirth: DatabaseDates.parseDay(map['date_of_birth'] as String?),
      registeredAt: DatabaseDates.parseDay(map['registered_at'] as String?),
      expiredAt: DatabaseDates.parseDay(map['expired_at'] as String?),
      status: ReaderStatus.fromValue(map['status'] as String),
      createdAt: DatabaseDates.parse(map['created_at'] as String?),
      updatedAt: DatabaseDates.parse(map['updated_at'] as String?),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'reader_code': readerCode,
      'name': name,
      'phone': phone,
      'email': email,
      'address': address,
      'date_of_birth': dateOfBirth == null
          ? null
          : DatabaseDates.day(dateOfBirth!),
      if (registeredAt != null)
        'registered_at': DatabaseDates.day(registeredAt!),
      'expired_at': expiredAt == null ? null : DatabaseDates.day(expiredAt!),
      'status': status.databaseValue,
      if (createdAt != null) 'created_at': createdAt!.toUtc().toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toUtc().toIso8601String(),
    };
  }

  bool get isActive => status == ReaderStatus.active;

  bool get isSuspended => status == ReaderStatus.suspended;

  bool isExpiredOn(DateTime date) =>
      expiredAt != null &&
      DatabaseDates.day(date).compareTo(DatabaseDates.day(expiredAt!)) > 0;

  bool get isExpired => isExpiredOn(DateTime.now());

  bool get canBorrow => isActive && expiredAt != null && !isExpired;
}

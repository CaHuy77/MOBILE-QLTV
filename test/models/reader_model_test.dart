import 'package:flutter_test/flutter_test.dart';
import 'package:library_management/models/reader/reader.dart';

void main() {
  test('MD03 - Reader giữ ngày lịch, UTC và hạn thẻ đến hết ngày', () {
    final reader = Reader.fromMap({
      'id': 1,
      'reader_code': 'DG1',
      'name': 'Reader',
      'phone': '0912345678',
      'date_of_birth': '2000-02-29',
      'registered_at': '2026-02-10 23:01:00',
      'expired_at': '2026-12-31',
      'created_at': '2026-02-10 23:01:00',
      'status': 'ACTIVE',
    });
    expect(reader.toMap()['registered_at'], '2026-02-10');
    expect(reader.toMap()['date_of_birth'], '2000-02-29');
    expect(reader.createdAt!.isUtc, isTrue);
    expect(reader.isExpiredOn(DateTime(2026, 12, 31, 23, 59)), isFalse);
    expect(reader.isExpiredOn(DateTime(2027, 1, 1)), isTrue);
    expect(ReaderStatus.fromValue('SUSPENDED'), ReaderStatus.suspended);
    expect(
      const Reader(
        readerCode: 'DG2',
        name: 'Legacy',
        phone: '0912345678',
      ).canBorrow,
      isFalse,
    );
  });
}

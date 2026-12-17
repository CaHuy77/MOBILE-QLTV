import 'package:sqflite/sqflite.dart';

import '../../database/database_dates.dart';
import '../../models/reader/reader.dart';
import '../repositories/audit_repository.dart';
import '../repositories/reader_v2_repository.dart';
import 'member_validation.dart';
import 'permission_service.dart';

class ReaderService {
  static const _read = {'READER_VIEW', 'READER_MANAGE'};
  static const _manage = {'READER_MANAGE'};
  final PermissionService permissions;
  final _readers = const ReaderV2Repository();
  final _audit = const AuditRepository();

  const ReaderService(this.permissions);

  Future<List<Reader>> list({String search = '', ReaderStatus? status}) =>
      permissions.run(
        (txn, _) => _readers.list(txn, search: search, status: status),
        anyOf: _read,
      );

  Future<Reader> detail(int id) async {
    final db = await permissions.auth.database;
    return db.transaction((txn) async {
      await permissions.requireReaderScope(txn, id, staffPermissions: _read);
      return _find(txn, id);
    });
  }

  Future<int> create(Reader draft) => permissions.run((txn, actor) async {
    final fields = await _fields(txn, draft);
    final id = await txn.insert('readers', {
      ...fields,
      'status': draft.status.databaseValue,
    });
    await _log(txn, actor, id, 'READER_CREATE');
    return id;
  }, anyOf: _manage);

  Future<void> update(int id, Reader draft) =>
      permissions.run((txn, actor) async {
        final previous = await _find(txn, id);
        final fields = await _fields(txn, draft, previous: previous);
        await _update(txn, id, fields);
        await _log(txn, actor, id, 'READER_UPDATE');
      }, anyOf: _manage);

  Future<void> setStatus(int id, ReaderStatus status) =>
      permissions.run((txn, actor) async {
        final reader = await _find(txn, id);
        if (reader.status == status) return;
        await _update(txn, id, {'status': status.databaseValue});
        await _log(
          txn,
          actor,
          id,
          'READER_STATUS_CHANGE',
          '${reader.status.databaseValue} → ${status.databaseValue}',
        );
      }, anyOf: _manage);

  Future<void> renewCard(int id, DateTime expires) => permissions.run((
    txn,
    actor,
  ) async {
    final reader = await _find(txn, id);
    final today = DatabaseDates.day(DateTime.now());
    final expiry = DatabaseDates.day(expires);
    final previous = reader.expiredAt;
    if (expires.year < 1 ||
        expires.year > 9999 ||
        expiry.compareTo(today) <= 0 ||
        (previous != null &&
            expiry.compareTo(DatabaseDates.day(previous)) <= 0) ||
        (reader.registeredAt != null &&
            expiry.compareTo(DatabaseDates.day(reader.registeredAt!)) < 0)) {
      throw const MemberException(
        'Hạn thẻ mới phải sau hôm nay và sau hạn thẻ hiện tại.',
      );
    }
    await _update(txn, id, {'expired_at': expiry});
    await _log(txn, actor, id, 'READER_CARD_RENEW', 'Hạn thẻ mới $expiry.');
  }, anyOf: _manage);

  /// Call inside the same V2 transaction that will create the loan.
  Future<void> requireBorrowEligible(
    DatabaseExecutor db,
    int id, {
    DateTime? onDate,
  }) async {
    await permissions.require(db, anyOf: {'BORROW_CREATE'});
    final reader = await _find(db, id);
    if (!reader.isActive) {
      throw const MemberException(
        'Độc giả đang đình chỉ hoặc ngừng hoạt động.',
      );
    }
    if (reader.expiredAt == null) {
      throw const MemberException('Thẻ độc giả chưa có ngày hết hạn.');
    }
    final loanDate = onDate ?? DateTime.now();
    if (reader.registeredAt case final registered?
        when DatabaseDates.day(
              loanDate,
            ).compareTo(DatabaseDates.day(registered)) <
            0) {
      throw const MemberException('Ngày mượn trước ngày đăng ký độc giả.');
    }
    if (reader.isExpiredOn(loanDate)) {
      throw const MemberException('Thẻ độc giả đã hết hạn.');
    }
  }

  Future<Reader> _find(DatabaseExecutor db, int id) async =>
      await _readers.find(db, id) ??
      (throw const MemberException('Không tìm thấy độc giả.'));

  Future<Map<String, Object?>> _fields(
    DatabaseExecutor db,
    Reader draft, {
    Reader? previous,
  }) async {
    var code = draft.readerCode.trim().toUpperCase();
    if (code.isEmpty) {
      code = previous?.readerCode ?? await _readers.nextCode(db);
    }
    if (!RegExp(r'^[A-Z0-9_-]{2,40}$').hasMatch(code)) {
      throw const MemberException(
        'Mã độc giả phải có 2–40 chữ cái, chữ số hoặc dấu _ -.',
      );
    }
    if (await _readers.hasCode(db, code, except: previous?.id)) {
      throw const MemberException('Mã độc giả đã được sử dụng.');
    }
    final birth = draft.dateOfBirth;
    final registered = draft.registeredAt ?? previous?.registeredAt;
    final expiry = draft.expiredAt;
    final today = DatabaseDates.day(DateTime.now());
    if ([
      birth,
      registered,
      expiry,
    ].whereType<DateTime>().any((date) => date.year < 1 || date.year > 9999)) {
      throw const MemberException('Năm phải nằm trong khoảng 0001–9999.');
    }
    final birthDay = birth == null ? null : DatabaseDates.day(birth);
    final registrationDay = registered == null
        ? (previous == null ? today : null)
        : DatabaseDates.day(registered);
    final expiryDay = expiry == null ? null : DatabaseDates.day(expiry);
    if (birthDay != null && birthDay.compareTo(registrationDay ?? today) > 0) {
      throw const MemberException(
        'Ngày sinh không được sau ngày đăng ký hoặc sau hôm nay.',
      );
    }
    if (registrationDay != null && registrationDay.compareTo(today) > 0) {
      throw const MemberException('Ngày đăng ký không được sau hôm nay.');
    }
    if (previous == null && expiryDay == null) {
      throw const MemberException('Vui lòng nhập ngày hết hạn thẻ.');
    }
    if (expiryDay != null &&
        (registrationDay ?? birthDay ?? '').compareTo(expiryDay) > 0) {
      throw const MemberException(
        'Ngày hết hạn không được trước ngày đăng ký hoặc ngày sinh.',
      );
    }
    return {
      'reader_code': code,
      'name': MemberValidation.requiredText(draft.name, 'họ tên độc giả'),
      'phone': MemberValidation.phone(draft.phone, required: true),
      'email': MemberValidation.email(draft.email),
      'address': MemberValidation.optionalText(draft.address),
      'date_of_birth': birthDay,
      'registered_at': ?registrationDay,
      'expired_at': expiryDay,
    };
  }

  Future<void> _update(
    DatabaseExecutor db,
    int id,
    Map<String, Object?> fields,
  ) async {
    await db.update(
      'readers',
      {...fields, 'updated_at': DatabaseDates.nowUtc()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> _log(
    DatabaseExecutor db,
    AccountAccess actor,
    int id,
    String action, [
    String? description,
  ]) => _audit.record(
    db,
    actorId: actor.user.id!,
    action: action,
    entity: 'READER',
    entityId: id,
    description: description,
  );
}

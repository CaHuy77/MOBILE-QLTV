import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_management/backend/security/password_hasher.dart';
import 'package:library_management/backend/services/auth_service.dart';
import 'package:library_management/backend/services/member_validation.dart';
import 'package:library_management/backend/services/permission_service.dart';
import 'package:library_management/backend/services/reader_service.dart';
import 'package:library_management/backend/services/role_service.dart';
import 'package:library_management/backend/services/user_service.dart';
import 'package:library_management/database/database_v2.dart';
import 'package:library_management/models/auth/user.dart';
import 'package:library_management/models/reader/reader.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database db;
  late AuthService auth;
  late PermissionService access;
  late UserService users;
  late RoleService roles;
  late ReaderService readers;
  late Map<String, int> roleIds;
  late String passwordHash;
  late int adminId;
  const password = 'Account password 1';
  const temporary = 'Temporary password 2';
  const replacement = 'Permanent password 3';
  final denied = throwsA(isA<MemberException>());

  Future<int> seedUser(
    String username,
    String role, {
    bool active = true,
    String? hash,
    int? readerId,
  }) => db.insert('users', {
    'username': username,
    'full_name': username,
    'password_hash': hash ?? passwordHash,
    'role_id': roleIds[role],
    'is_active': active ? 1 : 0,
    'reader_id': readerId,
  });

  Reader draft({
    String code = '',
    String name = 'Nguyễn Đình An',
    String phone = '0912345678',
    String email = 'an@example.test',
    DateTime? expiry,
  }) => Reader(
    readerCode: code,
    name: name,
    phone: phone,
    email: email,
    expiredAt: expiry ?? DateTime(2099, 1, 1),
  );

  Future<void> admin() async {
    await auth.login('admin', password);
  }

  setUpAll(() async {
    sqfliteFfiInit();
    passwordHash = await PasswordHasher.hash(password);
  });

  setUp(() async {
    db = await AppDatabaseV2.openAt(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    roleIds = {
      for (final row in await db.query('roles'))
        row['code'] as String: row['id'] as int,
    };
    adminId = await seedUser('admin', 'ADMIN');
    auth = AuthService(openDatabase: () async => db);
    access = PermissionService(auth);
    users = UserService(access);
    roles = RoleService(access);
    readers = ReaderService(access);
  });

  tearDown(() async => db.close());

  test('TK01 - Đăng nhập đúng, cập nhật lần cuối và đăng xuất', () async {
    final user = await auth.login(' ADMIN ', password);
    expect(user.lastLoginAt!.isUtc, isTrue);
    expect(user.toMap(), isNot(contains('password_hash')));
    expect((await access.access()).role.code, 'ADMIN');
    auth.logout();
    await expectLater(users.profile(), denied);
  });

  test('TK02 - Từ chối sai mật khẩu, tài khoản lạ và tài khoản khóa', () async {
    await seedUser('locked', 'READER', active: false);
    await expectLater(auth.login('admin', 'sai'), denied);
    await expectLater(auth.login('missing', password), denied);
    await expectLater(
      auth.login('locked', password),
      throwsA(
        isA<MemberException>().having(
          (e) => e.message,
          'message',
          contains('bị khóa'),
        ),
      ),
    );
    expect(
      (await db.query('users')).every((row) => row['last_login_at'] == null),
      isTrue,
    );
  });

  test(
    'TK03 - Tạo, tìm kiếm, lọc, xem và sửa tài khoản; kiểm tra trùng tên và email',
    () async {
      await admin();
      final staff = roleIds['LIBRARIAN']!;
      final id = await users.create(
        User(
          username: 'new.user',
          fullName: 'Trần Văn Bình',
          roleId: staff,
          email: 'binh@example.test',
        ),
        temporary,
      );
      await expectLater(
        users.create(
          User(username: 'NEW.USER', fullName: 'Trùng', roleId: staff),
          temporary,
        ),
        denied,
      );
      await expectLater(
        users.create(
          User(
            username: 'second',
            fullName: 'Trùng',
            email: 'BINH@example.test',
            roleId: staff,
          ),
          temporary,
        ),
        denied,
      );
      final found = await users.list(
        search: 'VĂN BÌNH',
        roleId: staff,
        active: true,
      );
      expect(found.single.id, id);
      expect(found.single.mustChangePassword, isTrue);
      await users.update(
        id,
        User(
          username: 'new.user',
          fullName: 'Bình Nguyễn',
          roleId: staff,
          phone: '0912345678',
        ),
      );
      expect((await users.detail(id)).fullName, 'Bình Nguyễn');
      expect(await users.list(roleId: staff, active: false), isEmpty);
    },
  );

  test('TK04 - Khóa và mở khóa vô hiệu hóa phiên cũ', () async {
    await admin();
    final id = await seedUser('staff', 'LIBRARIAN');
    final other = AuthService(openDatabase: () async => db);
    await other.login('staff', password);
    await users.setActive(id, false);
    await expectLater(other.login('staff', password), denied);
    await users.setActive(id, true);
    await other.login('staff', password);
    await users.setActive(id, false);
    await users.setActive(id, true);
    await expectLater(PermissionService(other).access(), denied);
    expect((await other.login('staff', password)).isActive, isTrue);
  });

  test(
    'TK05 - Đặt lại mật khẩu, đổi bắt buộc, kiểm tra hồ sơ và audit',
    () async {
      await admin();
      final id = await seedUser('staff', 'LIBRARIAN');
      final other = AuthService(openDatabase: () async => db);
      final permission = PermissionService(other);
      final self = UserService(permission);
      await other.login('staff', password);
      await users.resetPassword(id, temporary);
      await expectLater(self.profile(), denied);
      await expectLater(other.login('staff', password), denied);
      expect(
        (await other.login('staff', temporary)).mustChangePassword,
        isTrue,
      );
      await expectLater(self.profile(), denied);
      await expectLater(other.changePassword('wrong', replacement), denied);
      await expectLater(other.changePassword(temporary, temporary), denied);
      await other.changePassword(temporary, replacement);
      expect((await self.profile()).mustChangePassword, isFalse);
      await self.updateProfile(fullName: 'Lê Bình', email: 'le@example.test');
      expect((await self.profile()).fullName, 'Lê Bình');
      final audit = await db.query('audit_logs');
      expect(
        audit.map((row) => row['action']),
        containsAll(['PASSWORD_RESET', 'PASSWORD_CHANGE', 'PROFILE_UPDATE']),
      );
      expect(
        audit.toString(),
        allOf(
          isNot(contains(temporary)),
          isNot(contains(replacement)),
          isNot(contains('pbkdf2_sha256')),
        ),
      );
    },
  );

  test(
    'TK06 - Giữ quản trị viên hợp lệ cuối cùng và ngăn tự đổi vai trò',
    () async {
      await admin();
      await expectLater(users.setActive(adminId, false), denied);
      await expectLater(
        users.update(
          adminId,
          User(
            username: 'admin',
            fullName: 'Admin',
            roleId: roleIds['READER']!,
          ),
        ),
        denied,
      );
      final second = await seedUser('admin2', 'ADMIN');
      await users.setActive(second, false);
      final record = (await db.query(
        'users',
        where: 'id = ?',
        whereArgs: [adminId],
      )).single;
      expect(record['is_active'], 1);
    },
  );

  test(
    'TK07 - SHA-256 được giữ khi đăng nhập sai và nâng cấp sau khi đăng nhập đúng',
    () async {
      final legacy = sha256.convert(utf8.encode(password)).toString();
      final id = await seedUser('old', 'LIBRARIAN', hash: legacy);
      Future<Object?> hash() async => (await db.query(
        'users',
        where: 'id = ?',
        whereArgs: [id],
      )).single['password_hash'];
      await expectLater(auth.login('old', 'sai'), denied);
      expect(await hash(), legacy);
      await auth.login('old', password);
      expect(await hash(), startsWith('pbkdf2_sha256\$'));
    },
  );

  test('PQ01 - Quyền mặc định theo vai trò và từ chối tại Service', () async {
    await seedUser('staff', 'LIBRARIAN');
    await seedUser('reader', 'READER');
    await admin();
    expect((await access.access()).permissions.length, 14);
    await auth.login('staff', password);
    expect((await access.access()).permissions.length, 11);
    await expectLater(users.list(), denied);
    await expectLater(roles.list(), denied);
    await auth.login('reader', password);
    expect((await access.access()).permissions, {
      'BOOK_VIEW',
      'HISTORY_VIEW_OWN',
    });
    await expectLater(readers.list(), denied);
    await expectLater(readers.create(draft()), denied);
    await expectLater(
      users.update(
        (await users.profile()).id!,
        User(username: 'reader', fullName: 'Reader', roleId: roleIds['ADMIN']!),
      ),
      denied,
    );
  });

  test(
    'PQ02 - Thay đổi quyền và vai trò có hiệu lực cho phiên đang mở',
    () async {
      await admin();
      final id = await seedUser('staff', 'LIBRARIAN');
      final other = AuthService(openDatabase: () async => db);
      await other.login('staff', password);
      final staffAccess = PermissionService(other);
      final staffRole = roleIds['LIBRARIAN']!;
      final granted = (await roles.detail(staffRole)).granted;
      await roles.update(staffRole, granted.difference({'READER_MANAGE'}));
      expect((await staffAccess.access()).allows('READER_MANAGE'), isFalse);
      await expectLater(
        roles.update(staffRole, {...granted, 'USER_MANAGE'}),
        denied,
      );
      await expectLater(
        roles.update(roleIds['READER']!, {'READER_VIEW'}),
        denied,
      );
      await expectLater(
        roles.update(roleIds['ADMIN']!, {'USER_MANAGE'}),
        denied,
      );
      await users.update(
        id,
        User(username: 'staff', fullName: 'Reader', roleId: roleIds['READER']!),
      );
      expect((await staffAccess.access()).role.code, 'READER');
      expect(
        (await db.query('audit_logs')).map((row) => row['action']),
        containsAll(['ROLE_PERMISSIONS_UPDATE', 'USER_ROLE_CHANGE']),
      );
    },
  );

  test(
    'PQ03 - Độc giả chỉ xem hồ sơ và lịch sử thuộc phạm vi của mình',
    () async {
      await admin();
      final own = await readers.create(draft());
      final foreign = await readers.create(draft(name: 'Người khác'));
      final id = await seedUser('reader', 'READER');
      await users.linkReader(id, own);
      await auth.login('reader', password);
      expect((await readers.detail(own)).id, own);
      await expectLater(readers.detail(foreign), denied);
      await db.transaction((txn) async {
        final owner = await access.requireReaderScope(
          txn,
          own,
          staffPermissions: {'HISTORY_VIEW_ALL'},
          ownPermission: 'HISTORY_VIEW_OWN',
        );
        expect(owner.user.readerId, own);
        await expectLater(
          access.requireReaderScope(
            txn,
            foreign,
            staffPermissions: {'HISTORY_VIEW_ALL'},
            ownPermission: 'HISTORY_VIEW_OWN',
          ),
          denied,
        );
      });
    },
  );

  test(
    'DG01 - Tạo mã, tránh trùng, tìm theo mã/tên/điện thoại/email và cập nhật',
    () async {
      await admin();
      final first = await readers.create(draft());
      final second = await readers.create(draft(name: 'Độc giả khác'));
      final row = await readers.detail(first);
      expect((await readers.detail(second)).readerCode, isNot(row.readerCode));
      for (final query in [
        row.readerCode.toLowerCase(),
        'NGUYỄN ĐÌNH',
        '091234',
        'an@example',
      ]) {
        expect(
          (await readers.list(search: query)).map((r) => r.id),
          contains(first),
        );
      }
      await expectLater(
        readers.create(draft(code: row.readerCode.toLowerCase())),
        denied,
      );
      await readers.update(first, draft(name: 'Tên mới'));
      expect((await readers.detail(first)).name, 'Tên mới');
      expect((await readers.detail(first)).readerCode, row.readerCode);
    },
  );

  test('DG02 - Kiểm tra dữ liệu bắt buộc và ngày tháng', () async {
    await admin();
    await expectLater(readers.create(draft(name: ' ')), denied);
    await expectLater(readers.create(draft(email: 'abc@')), denied);
    await expectLater(readers.create(draft(phone: 'abcdefg')), denied);
    await expectLater(
      readers.create(
        const Reader(readerCode: '', name: 'No expiry', phone: '0912345678'),
      ),
      denied,
    );
    await expectLater(
      readers.create(
        Reader(
          readerCode: '',
          name: 'Ngày sinh',
          phone: '0912345678',
          dateOfBirth: DateTime(2090),
          expiredAt: DateTime(2099),
        ),
      ),
      denied,
    );
    await expectLater(
      readers.create(
        Reader(
          readerCode: '',
          name: 'Ngày đăng ký',
          phone: '0912345678',
          registeredAt: DateTime(2090),
          expiredAt: DateTime(2099),
        ),
      ),
      denied,
    );
    expect(() => MemberValidation.date('2025-02-29', 'Ngày sinh'), denied);
    expect(await readers.list(), isEmpty);
  });

  test(
    'DG03 - Hết hạn, gia hạn, đình chỉ, ngừng và khôi phục vẫn giữ lịch sử',
    () async {
      await admin();
      final id = await readers.create(
        Reader(
          readerCode: '',
          name: 'Lê An',
          phone: '0912345678',
          registeredAt: DateTime(2020),
          expiredAt: DateTime(2021),
        ),
      );
      await db.insert('borrow_slips', {
        'slip_code': 'HISTORY',
        'reader_id': id,
      });
      Future<void> check(DateTime day) => db.transaction(
        (txn) => readers.requireBorrowEligible(txn, id, onDate: day),
      );
      await expectLater(check(DateTime(2021, 1, 2)), denied);
      await readers.renewCard(id, DateTime(2099));
      await check(DateTime(2099));
      await expectLater(readers.renewCard(id, DateTime(2098)), denied);
      await readers.setStatus(id, ReaderStatus.suspended);
      await expectLater(check(DateTime(2099)), denied);
      expect(
        (await readers.list(status: ReaderStatus.suspended)).single.id,
        id,
      );
      await readers.setStatus(id, ReaderStatus.inactive);
      await expectLater(check(DateTime(2099)), denied);
      await readers.setStatus(id, ReaderStatus.active);
      await check(DateTime(2099));
      expect((await db.query('borrow_slips')).single['reader_id'], id);
      await expectLater(
        db.delete('readers', where: 'id = ?', whereArgs: [id]),
        throwsA(isA<DatabaseException>()),
      );
    },
  );

  test(
    'DG04 - Liên kết thẻ duy nhất và từ chối tài khoản ngoài vai trò Độc giả',
    () async {
      await admin();
      final reader = await readers.create(draft());
      final first = await seedUser('first', 'READER');
      final second = await seedUser('second', 'READER');
      await expectLater(users.linkReader(adminId, reader), denied);
      await users.linkReader(first, reader);
      await expectLater(users.linkReader(second, reader), denied);
      await users.linkReader(first, null);
      await users.linkReader(second, reader);
      expect((await users.detail(second)).readerId, reader);
    },
  );
}

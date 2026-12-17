# Phân quyền theo vai trò

Database V2 nạp 3 vai trò và 14 quyền khi tạo cơ sở dữ liệu mới hoặc khi migration từ V1. Các chỉnh sửa sau đó nằm trong `role_permissions` và có hiệu lực ngay khi Service kiểm tra lại. Cấp phát mặc định chỉ chạy khi danh mục quyền chưa có dữ liệu.

## Ma trận mặc định

| Mã quyền | Chức năng | ADMIN | LIBRARIAN | READER |
|---|---|---|---|---|
| `USER_MANAGE` | Quản lý tài khoản | ✓ | | |
| `ROLE_MANAGE` | Quản lý phân quyền | ✓ | | |
| `READER_VIEW` | Xem danh sách độc giả | ✓ | ✓ | |
| `READER_MANAGE` | Quản lý độc giả | ✓ | ✓ | |
| `BOOK_VIEW` | Tra cứu sách | ✓ | ✓ | ✓ |
| `BOOK_MANAGE` | Quản lý sách | ✓ | ✓ | |
| `BORROW_CREATE` | Tạo phiếu mượn | ✓ | ✓ | |
| `BORROW_RETURN` | Trả sách | ✓ | ✓ | |
| `BORROW_RENEW` | Gia hạn sách | ✓ | ✓ | |
| `HISTORY_VIEW_ALL` | Xem toàn bộ lịch sử | ✓ | ✓ | |
| `HISTORY_VIEW_OWN` | Xem lịch sử cá nhân | ✓ | ✓ | ✓ |
| `FINE_MANAGE` | Quản lý tiền phạt | ✓ | ✓ | |
| `STATISTICS_VIEW` | Xem thống kê | ✓ | ✓ | |
| `AUDIT_VIEW` | Xem nhật ký hệ thống | ✓ | | |

`ADMIN` là quản trị viên. `LIBRARIAN` là thủ thư. `READER` là độc giả. `USER_MANAGE` và `ROLE_MANAGE` dành cho ADMIN và luôn phải được giữ cho vai trò này. READER có thể được cấp `BOOK_VIEW` và `HISTORY_VIEW_OWN` trong phạm vi được cho phép. Quyền xem thẻ của chính mình đến từ `users.reader_id`. Việc đọc danh sách độc giả cần một trong hai quyền `READER_VIEW` hoặc `READER_MANAGE`. Quản trị viên quản lý liên kết tài khoản và vai trò qua `UserService`. Thay đổi trạng thái, vai trò và tập quyền được ghi audit trong cùng transaction.

## Repository và Service

Tạo `PermissionService` từ cùng `AuthService` được dùng để đăng nhập. Mỗi lần kiểm tra sẽ đọc lại tài khoản hoạt động, vai trò và quyền từ V2. Phiên lưu trong bộ nhớ và kết thúc khi đóng luồng đăng nhập hoặc khi thông tin xác thực mất hiệu lực. Người dùng đang được yêu cầu đổi mật khẩu chỉ truy cập được luồng đổi mật khẩu và đăng xuất.

Repository nhận `DatabaseExecutor` và ID đã được Service xác định. Ví dụ một truy vấn lịch sử chỉ trả dữ liệu của độc giả đã qua kiểm tra phạm vi.

```dart
Future<List<Map<String, Object?>>> findHistory(
  DatabaseExecutor executor,
  int readerId,
) => executor.query(
  'v_reader_history',
  where: 'reader_id = ?',
  whereArgs: [readerId],
  orderBy: 'borrow_detail_id DESC',
);
```

```dart
final db = await authService.database;
return db.transaction((txn) async {
  await permissionService.requireReaderScope(
    txn,
    readerId,
    staffPermissions: {'HISTORY_VIEW_ALL'},
    ownPermission: 'HISTORY_VIEW_OWN',
  );
  return findHistory(txn, readerId);
});
```

Với quyền theo chức năng, `PermissionService.run` kiểm tra phiên và một trong các quyền được truyền qua `anyOf`, rồi đưa transaction và `AccountAccess` vào callback. Để kiểm tra đồng thời nhiều điều kiện quyền, dùng `require` trong transaction hiện tại với tập quyền có đúng một mã cho từng điều kiện. Với chức năng đọc dữ liệu tất cả độc giả, dùng `HISTORY_VIEW_ALL`. Các truy vấn dành cho READER phải có điều kiện theo `reader_id` đã xác minh. Khi lập phiếu mượn, gọi `ReaderService.requireBorrowEligible(txn, readerId)` trong transaction để kiểm tra `BORROW_CREATE`, trạng thái hồ sơ và hạn thẻ.

```dart
return permissionService.run((txn, actor) async {
  return bookRepository.listAvailable(txn);
}, anyOf: {'BOOK_VIEW'});
```

## Frontend

```dart
final access = await permissionService.access();
if (access.allows('BOOK_MANAGE')) {
  // Hiển thị nút quản lý sau khi tải AccountAccess.
}
```

Làm mới menu sau khi quay lại từ màn hình chỉnh sửa quyền. Xử lý `MemberException` bằng thông báo tiếng Việt và cho người dùng đăng nhập lại khi phiên hết hiệu lực. `AccountAccess.user` có vai trò và liên kết độc giả nhưng chỉ chứa các trường hồ sơ công khai của tài khoản đối với giao diện. Phương thức Service kiểm tra quyền lần nữa khi người dùng bấm nút.

Các thành viên sách, mượn trả, tiền phạt và thống kê có thể tiếp nhận hợp đồng quyền như trên khi Repository của họ chuyển sang V2. Các màn hình nghiệp vụ V1 tiếp tục dùng tài khoản V1 và lưu trữ V1 trong thời gian chuyển đổi. SQLite của ứng dụng là kho cục bộ và các quyền Service giả định người dùng truy cập qua ứng dụng, còn người vận hành có quyền truy cập trực tiếp tệp DB thực hiện bảo trì ngoại tuyến.

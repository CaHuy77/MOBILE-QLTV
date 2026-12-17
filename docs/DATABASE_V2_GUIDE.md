# Cơ sở dữ liệu SQLite V2

Ứng dụng mở V1 từ `library.db` cho các màn hình cũ. Màn hình **Mở quản trị V2 (bản thử nghiệm)** dùng `library_v2_preview.db` trong cùng thư mục cơ sở dữ liệu của ứng dụng. Hai tệp có ID, tài khoản và dữ liệu độc giả riêng. `DatabaseConfig.databaseVersion` là `2`.

## 17 bảng

Các trường trong cột PK là khóa chính. Các FK dùng `RESTRICT` khi xóa bản ghi cha, trừ các trường được ghi rõ `CASCADE`. Tất cả khóa `id` đơn dùng `INTEGER PRIMARY KEY AUTOINCREMENT`. Tiền lưu bằng số nguyên đồng.

| Bảng | PK | Các trường còn lại | FK và quan hệ |
|---|---|---|---|
| `users` | `id` | `username`, `password_hash`, `full_name`, `email`, `phone`, `avatar_path`, `role_id`, `reader_id`, `is_active`, `must_change_password`, `session_epoch`, `last_login_at`, `created_at`, `updated_at` | `role_id → roles.id` N–1. `reader_id → readers.id` 0–1, duy nhất. |
| `roles` | `id` | `code`, `name`, `description` | Một vai trò có nhiều tài khoản và nhiều quyền. |
| `permissions` | `id` | `code`, `name`, `description` | Một quyền có thể cấp cho nhiều vai trò. |
| `role_permissions` | `role_id, permission_id` | | `role_id → roles.id`, `permission_id → permissions.id`, cả hai `CASCADE`. |
| `readers` | `id` | `reader_code`, `name`, `phone`, `email`, `address`, `date_of_birth`, `registered_at`, `expired_at`, `status`, `created_at`, `updated_at` | Một độc giả có nhiều phiếu mượn. |
| `books` | `id` | `isbn`, `title`, `category_id`, `publisher_id`, `publication_year`, `description`, `cover_path`, `language`, `page_count`, `is_active`, `created_at`, `updated_at` | `category_id → categories.id`, `publisher_id → publishers.id`, đều tùy chọn. |
| `book_copies` | `id` | `book_id`, `copy_code`, `barcode`, `shelf_location`, `condition`, `status`, `acquired_at`, `price` | `book_id → books.id` N–1. |
| `categories` | `id` | `name`, `description` | Một thể loại có nhiều đầu sách. |
| `authors` | `id` | `name`, `biography` | Tác giả và đầu sách quan hệ N–N. |
| `publishers` | `id` | `name`, `address`, `phone`, `email` | Một nhà xuất bản có nhiều đầu sách. |
| `book_authors` | `book_id, author_id` | | `book_id → books.id` với `CASCADE`, `author_id → authors.id`. |
| `borrow_slips` | `id` | `slip_code`, `reader_id`, `created_by`, `borrowed_at`, `notes` | `reader_id → readers.id` bắt buộc và `created_by → users.id` tùy chọn. |
| `borrow_details` | `id` | `slip_id`, `copy_id`, `due_date`, `return_date`, `returned_by`, `status`, `condition_on_return` | `slip_id → borrow_slips.id`, `copy_id → book_copies.id`, `returned_by → users.id` tùy chọn. |
| `renewals` | `id` | `borrow_detail_id`, `old_due_date`, `new_due_date`, `renewed_by`, `renewed_at`, `reason` | `borrow_detail_id → borrow_details.id`, `renewed_by → users.id`. |
| `fines` | `id` | `borrow_detail_id`, `fine_type`, `amount`, `reason`, `created_by`, `created_at` | `borrow_detail_id → borrow_details.id`, `created_by → users.id` tùy chọn. |
| `fine_payments` | `id` | `fine_id`, `amount`, `payment_method`, `paid_at`, `received_by`, `notes` | `fine_id → fines.id`, `received_by → users.id`. |
| `audit_logs` | `id` | `user_id`, `action`, `entity_type`, `entity_id`, `description`, `created_at` | `user_id → users.id` tùy chọn. `entity_type` và `entity_id` nhận diện đối tượng nghiệp vụ. |

## 29 index khai báo

Bảng dưới đây liệt kê các index trong `DatabaseIndexes`. SQLite còn tạo index nội bộ cho một số khóa chính và ràng buộc `UNIQUE`.

| Bảng | Index |
|---|---|
| `users` | `idx_users_role`, `idx_users_active` |
| `role_permissions` | `idx_role_permissions_permission` |
| `readers` | `idx_readers_name`, `idx_readers_phone`, `idx_readers_status` |
| `books` | `idx_books_title`, `idx_books_category`, `idx_books_publisher` |
| `authors` | `idx_authors_name` |
| `book_authors` | `idx_book_authors_author` |
| `book_copies` | `idx_book_copies_book_status` |
| `borrow_slips` | `idx_borrow_slips_reader`, `idx_borrow_slips_created_by`, `idx_borrow_slips_date` |
| `borrow_details` | `idx_borrow_details_copy`, `idx_borrow_details_status_due`, `idx_borrow_details_returned_by`, `idx_unique_active_borrow` |
| `renewals` | `idx_renewals_detail`, `idx_renewals_user` |
| `fines` | `idx_fines_created_by` |
| `fine_payments` | `idx_fine_payments_fine`, `idx_fine_payments_date`, `idx_fine_payments_user` |
| `audit_logs` | `idx_audit_logs_user`, `idx_audit_logs_action`, `idx_audit_logs_date`, `idx_audit_logs_entity` |

## 8 view

| View | Dữ liệu |
|---|---|
| `v_book_inventory` | Tồn theo đầu sách với `total`, `available`, `borrowed`, `lost`, `maintenance`, `retired`. `total` đếm bản sao ngoài trạng thái `RETIRED`. |
| `v_borrow_status` | Một dòng mỗi chi tiết mượn, có người mượn, đầu sách, mã cuốn, hạn và `display_status`. |
| `v_overdue_books` | Chi tiết đang mượn đã quá ngày hạn, kèm `overdue_days`. |
| `v_reader_history` | Dữ liệu `v_borrow_status` cùng `total_fine` và `renewal_count`. |
| `v_popular_books` | Tổng lượt mượn mỗi đầu sách. |
| `v_monthly_borrows` | Tổng phiếu, lượt mượn và độc giả theo tháng của `borrowed_at` trong UTC. Chỉ cộng các phiếu có thời điểm mượn. |
| `v_fine_summary` | Tiền phạt, tổng đã trả, số còn lại và trạng thái thanh toán. |
| `v_dashboard_summary` | Tổng hợp tài khoản, độc giả, đầu sách, kho, lượt mượn trả, quá hạn và tiền phạt. `total_copies` và `available_copies` lấy từ `v_book_inventory`. |

## Toàn vẹn và quy ước dữ liệu

| SQLite thực thi | Service nghiệp vụ chịu trách nhiệm |
|---|---|
| `PRAGMA foreign_keys = ON` trên kết nối V2. PK, FK, `UNIQUE`, trường bắt buộc, mặc định và `CHECK` theo schema. Mã vai trò/quyền, username/email tài khoản, mã độc giả, mã cuốn, mã phiếu và các khóa ghép có ràng buộc duy nhất. Username/email dùng `NOCASE` của SQLite. | Chuẩn hóa và kiểm tra dữ liệu nhập. Kiểm tra RBAC trong cùng transaction với nghiệp vụ. Giữ lịch sử bằng thay đổi trạng thái. `ReaderService` kiểm tra mã độc giả không phân biệt hoa/thường; dùng Service khi tạo hoặc sửa mã. |
| `idx_unique_active_borrow` cho phép tối đa một chi tiết `BORROWING` mỗi `copy_id`. `CHECK` đối chiếu ngày trả với trạng thái. `v_book_inventory.available` chỉ đếm cuốn `AVAILABLE`, còn tốt, thuộc đầu sách đang hoạt động và chưa có chi tiết đang mượn. | Service mượn phải kiểm tra điều kiện thẻ, trạng thái đầu sách và bản sao rồi tạo phiếu, ghi chi tiết, đặt trạng thái `BORROWED` cùng transaction. Cập nhật chi tiết, cuốn sách, tiền phạt và nhật ký cùng transaction khi trả. View là nguồn đọc tồn kho. |
| `fines.amount` và `fine_payments.amount` là số nguyên dương. Bốn trigger `trg_fine_payment_insert_limit`, `trg_fine_payment_update_limit`, `trg_fine_amount_update_limit`, `trg_fine_amount_insert_integer` kiểm tra tổng tiền và kiểu lưu. Giới hạn áp dụng khi thêm, sửa, dời khoản thanh toán và khi hạ số tiền phạt. | Service tiền phạt kiểm tra quyền, số dư, phương thức, quy tắc điều chỉnh và nhật ký. Service gia hạn sách kiểm tra điều kiện gia hạn và ngày mới rồi cập nhật `borrow_details` cùng với bản ghi `renewals`. |
| Schema kiểm tra các trạng thái, cờ 0/1, số dương và giới hạn quan hệ bắt buộc. `fines` duy nhất theo `(borrow_detail_id, fine_type)`. | `ReaderService` kiểm tra ngày sinh, ngày đăng ký, ngày hết hạn, thời điểm mượn và trạng thái thẻ. Thẻ dùng đến hết ngày hạn của thiết bị. Độc giả V1 thiếu hạn cần được cập nhật trước khi dùng để mượn trên V2. |

Ngày sinh, ngày đăng ký thẻ, ngày hết hạn và hạn mượn mới dùng `YYYY-MM-DD`. Tính quá hạn theo ngày địa phương của thiết bị. Các thời điểm mới như đăng nhập, trả sách, thanh toán và nhật ký nên ghi UTC ISO 8601 có `Z`. Các mặc định `CURRENT_TIMESTAMP` của SQLite cũng dùng UTC, dưới dạng `YYYY-MM-DD HH:MM:SS`. Khi chuyển V1, chuỗi hạn mượn và ngày trả cũ giữ nguyên để bảo toàn giá trị và độ chính xác ban đầu. Dùng `DATE(due_date)` cho so sánh ngày với dữ liệu hỗn hợp. Khi thiết bị của thư viện dùng múi giờ khác nhau, cả nhóm cần chốt múi giờ nghiệp vụ trước khi đưa V2 vào sử dụng chung.

## Mở cơ sở dữ liệu và dùng transaction

```dart
final db = await AppDatabaseV2.instance;
final inventory = await db.query(
  'v_book_inventory',
  where: 'is_active = ? AND available > ?',
  whereArgs: [1, 0],
  orderBy: 'title COLLATE NOCASE',
);
```

```dart
final activeLoan = await db.query(
  'borrow_details',
  where: 'copy_id = ? AND status = ?',
  whereArgs: [copyId, 'BORROWING'],
);
```

Dùng `AppDatabaseV2.openAt(path: copiedPath, factory: databaseFactory)` để mở bản sao riêng hoặc `databaseFactoryFfi` trong test. Dùng `db.transaction((txn) async { ... })` cho nhiều câu lệnh thay đổi cùng nghiệp vụ. Truyền `txn` làm `DatabaseExecutor` cho Repository. Để lỗi thoát khỏi callback để SQLite rollback toàn bộ, rồi xử lý ở ngoài transaction.

```dart
await db.transaction((txn) async {
  final actor = await permissionService.require(txn, anyOf: {'BORROW_CREATE'});
  await readerService.requireBorrowEligible(txn, readerId);
  // Repository của thành viên mượn trả dùng txn và actor.user.id.
});
```

## Chuyển Repository từ V1 sang V2

1. Sao lưu nhất quán `library.db` khi đã đóng kết nối. Dùng bản sao riêng cho migration, giữ nguyên bản gốc và chuẩn bị khôi phục nếu kiểm tra không đạt. `onUpgrade` của sqflite chạy migration trong transaction.
2. Đối chiếu người dùng, độc giả, đầu sách, phiếu mượn, số lượng bản sao, tổng tiền phạt và `PRAGMA foreign_key_check`. Migration giữ ID gốc. `borrowed_at`, người thao tác và ngày đăng ký độc giả chưa biết được giữ trống. Bản ghi `LEGACY-*` với trạng thái `RETIRED` chỉ làm FK lưu lịch sử khi đầu sách đã hết bản trong kho. Bản ghi chuyển đổi giữ thông tin bản sao gốc ở trạng thái chưa biết. Với dữ liệu V1 không nhất quán, lỗi làm rollback để đội kiểm tra bản sao.
3. Đổi Repository sách từ cách đếm `books.total/available` sang `books`, `book_copies` và `v_book_inventory`. Cập nhật mapping tác giả, thể loại, nhà xuất bản và quyết định quy tắc lọc đầu sách vô hiệu hóa.
4. Đổi Repository mượn trả từ một dòng `borrow_slips` có `book_id` sang phiếu và chi tiết theo `copy_id`. Dùng ID độc giả, khoản phạt và dữ liệu thanh toán từ cùng tệp V2. Dùng `txn` cho tất cả thao tác liên quan.
5. Đổi đọc lịch sử, tiền phạt, thống kê từ V1 hoặc từ phép tính cục bộ sang các view và bảng V2. Tích hợp quyền ở Service theo [Hướng dẫn RBAC](RBAC_GUIDE.md).
6. Xác minh tài khoản quản trị trên bản sao. Migration chỉ xem tài khoản V1 tên `admin` là ứng viên quản trị và yêu cầu đổi mật khẩu, các tài khoản khác được giữ ở trạng thái khóa. Với cơ sở dữ liệu đã có người dùng và chưa có ADMIN hoạt động với định dạng mật khẩu được hỗ trợ, người vận hành có thể dùng `AppDatabaseV2.recoverAdmin` trên bản sao ngoại tuyến, chọn username chưa dùng và mật khẩu khởi tạo riêng. Thao tác có audit và yêu cầu vai trò ADMIN còn đủ hai quyền quản trị. Giao diện tạo ADMIN lần đầu chỉ xuất hiện khi bảng `users` trống. Admin đang hoạt động với mật khẩu thất lạc cần quy trình bảo trì riêng của đơn vị sở hữu dữ liệu.
7. Chỉ chuyển cơ sở dữ liệu chính khi tất cả module đã chạy bằng V2 và cả nhóm đã đối soát một bản sao dữ liệu thực, chạy smoke test trên Android, thử rollback và chốt thời điểm chuyển. Giữ bản sao V1 và ngừng ghi V1 trước khi bắt đầu chuyển chính thức.

Các tệp preview V2 đã tồn tại tự bổ sung `session_epoch`, các trigger và hai view tồn kho khi mở. Những hàng dữ liệu cũ và quyền RBAC được giữ. Nếu preview cũ từng nhận khoản thanh toán vượt mức trước khi có trigger, đối soát dữ liệu gốc và xử lý theo quy trình điều chỉnh tiền phạt trước khi chuyển chính thức. Với tệp đã migration bằng mã cũ, kiểm tra lại giá trị `registered_at` nếu đơn vị cần phân biệt ngày đăng ký thật với giá trị mặc định được ghi trong lần chuyển trước.

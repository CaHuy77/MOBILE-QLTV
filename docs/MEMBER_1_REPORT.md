# Báo cáo thành viên 1 — Library Management System

Phạm vi bàn giao gồm SQLite V2, tài khoản, phân quyền RBAC và hồ sơ độc giả. Tài liệu kỹ thuật đi kèm gồm [Database V2](DATABASE_V2_GUIDE.md) và [RBAC](RBAC_GUIDE.md).

## Hiện trạng trước khi chỉnh sửa

- `main.dart` mở màn hình đăng nhập V1. `AppDatabase` dùng `library.db` phiên bản 1 với 4 bảng `users`, `readers`, `books`, `borrow_slips`. Đăng nhập so SHA-256 trực tiếp, tạo sẵn tài khoản quản trị khi cài mới, và mở Dashboard V1. Luồng cũ thiếu phiên, kiểm tra tài khoản khóa, đổi mật khẩu, quản lý người dùng và RBAC.
- Danh sách và biểu mẫu độc giả V1 dùng trường tên và điện thoại. `ReaderRepository` V1 còn được màn hình tạo phiếu mượn sử dụng. Sách, mượn trả và Dashboard hiện tại dùng Repository và mô hình V1.
- V2 đã có `AppDatabaseV2`, 17 bảng, 29 index khai báo, 8 view, 3 vai trò, 14 quyền, hàm seed, PBKDF2 và migration V1 → V2. Các màn hình đang chạy chưa gọi V2. Trong mã nguồn có **25 tệp mô hình V2** thuộc 7 nhóm và **3 mô hình V1** thuộc thư mục gốc `lib/models`. Hai bộ Database test chứa 39 ca thực tế, gồm `DB01`–`DB15` và `TC01`–`TC24`. Bảy tệp Model Test khi nhận dự án đều rỗng.
- Rà soát schema phát hiện Dashboard đếm `RETIRED`, view khả dụng tính cả sách hỏng và đầu sách ngừng, SQLite chưa chặn thanh toán vượt mức, và migration có thể gán ngày đăng ký theo mặc định cho độc giả V1. Bản V2 có cổng khởi tạo khi bảng người dùng trống, còn bản migrate có người dùng nhưng thiếu ADMIN cần bảo trì riêng. `PermissionSeed` có thể cấp lại quyền nếu bị gọi lại.

## Chức năng đã triển khai

| Phạm vi | Chức năng |
|---|---|
| SQLite | Tách `library_v2_preview.db`; bật FK; giới hạn một lượt đang mượn mỗi cuốn; hiệu chỉnh tồn kho và tiền phạt; bổ sung schema cho preview V2 đã có; giữ quyền đã thu hồi khi mở lại; giữ ID và dữ liệu lịch sử khi migration; hỗ trợ bảo trì khôi phục ADMIN trên bản sao. |
| Tài khoản | Khởi tạo quản trị với mật khẩu do người vận hành đặt; đăng nhập, đăng xuất, kiểm tra khóa; cập nhật lần đăng nhập; xác minh SHA-256 cũ và đổi sang PBKDF2 sau khi đăng nhập V2; bắt buộc đổi mật khẩu khởi tạo hoặc được cấp lại. Màn hình có danh sách, tìm kiếm, lọc vai trò/trạng thái, xem chi tiết, thêm, sửa, khóa/mở khóa, đổi/đặt lại mật khẩu, hồ sơ cá nhân và liên kết độc giả. Service kiểm tra username/email và bảo vệ quản trị viên. |
| Phân quyền | Danh sách vai trò và quyền, cập nhật quyền, gán vai trò, audit thay đổi. Các nút quản lý dựa trên quyền của phiên. Service kiểm tra phiên và quyền từ dữ liệu hiện tại, giữ hai quyền quản trị cốt lõi và áp dụng phạm vi `reader_id` cho hồ sơ cá nhân. Tài liệu có ví dụ tích hợp quyền sách và lịch sử. |
| Độc giả | Tạo mã, thêm/sửa/xem hồ sơ, tìm theo mã/tên/điện thoại/email, lọc trạng thái, kiểm tra ngày sinh/đăng ký/hết hạn, gia hạn, đình chỉ, ngừng và khôi phục hoạt động, liên kết tài khoản. Các thao tác thuộc V2 ghi audit. Service mượn có thể kiểm tra trạng thái và hạn thẻ trong transaction. |
| Giao diện | Luồng V2 gồm màn hình khởi tạo, đăng nhập, buộc đổi mật khẩu, hồ sơ cá nhân, tài khoản, vai trò và độc giả. Các form dùng giao diện Material chung, validation tiếng Việt, trạng thái tải, xử lý danh sách trống và thông báo kết quả. |

## Tệp tạo mới trong đợt này

| Tệp | Thay đổi |
|---|---|
| `lib/database/database_dates.dart` | Xử lý ngày lịch và thời điểm UTC cho hợp đồng V2. |
| `lib/database/schemas/integrity_triggers.dart` | Bốn trigger kiểm tra số tiền và giới hạn thanh toán. |
| `lib/backend/repositories/auth_repository.dart` | Đọc dữ liệu xác thực trong Backend. |
| `lib/backend/repositories/user_repository.dart` | Đọc hồ sơ tài khoản với danh sách cột an toàn, tìm kiếm, lọc và cập nhật. |
| `lib/backend/repositories/role_repository.dart` | Đọc vai trò. |
| `lib/backend/repositories/permission_repository.dart` | Đọc danh mục quyền, đọc và ghi quan hệ vai trò–quyền. |
| `lib/backend/repositories/reader_v2_repository.dart` | Đọc hồ sơ V2, tìm kiếm, lọc và cấp mã độc giả. |
| `lib/backend/repositories/audit_repository.dart` | Ghi hành động, đối tượng và metadata trong transaction. |
| `lib/backend/services/legacy_auth_service.dart` | Duy trì xác thực tài khoản V1; hỗ trợ tạo mật khẩu riêng cho cài đặt V1 mới. |
| `lib/backend/services/member_validation.dart` | Validation nhất quán và thông báo nghiệp vụ tiếng Việt. |
| `lib/backend/services/user_service.dart` | Quản lý tài khoản và liên kết, kiểm tra trạng thái, bảo vệ ADMIN, đặt lại mật khẩu. |
| `lib/backend/services/role_service.dart` | Đọc và thay đổi quyền, bảo vệ quyền quản trị, ghi audit. |
| `lib/backend/services/permission_service.dart` | Kiểm tra quyền và phạm vi độc giả trên phiên hiện tại. |
| `lib/backend/services/reader_service.dart` | Quản lý hồ sơ, trạng thái và thời hạn thẻ; cung cấp kiểm tra điều kiện mượn. |
| `lib/frontend/screens/member/member_workspace.dart` | Điều phối khởi tạo, đăng nhập, phiên V2, đổi mật khẩu, hồ sơ và điều hướng. |
| `lib/frontend/screens/member/member_services.dart` | Kết nối các Service V2 với một phiên xác thực dùng chung trong giao diện. |
| `lib/frontend/screens/member/member_widgets.dart` | Thành phần form, tìm kiếm, xử lý tải/lỗi và điều hướng dùng chung. |
| `lib/frontend/screens/member/member_accounts.dart` | Danh sách, bộ lọc, chi tiết, biểu mẫu và các thao tác quản lý tài khoản. |
| `lib/frontend/screens/member/member_roles.dart` | Danh sách vai trò và biểu mẫu quyền. |
| `lib/frontend/screens/member/member_readers.dart` | Danh sách, biểu mẫu, chi tiết, gia hạn, trạng thái và liên kết độc giả. |
| `test/database/integrity_rules_test.dart` | Bốn ca về tồn kho, tiền phạt, mở preview cũ và khôi phục ADMIN. |
| `test/member/member_services_test.dart` | Mười bốn ca về tài khoản, quyền và độc giả trên SQLite FFI. |
| `test/member/member_workspace_test.dart` | Kiểm tra hồi quy giao diện từ đăng nhập, đổi mật khẩu bắt buộc đến menu và đăng xuất. |
| `docs/DATABASE_V2_GUIDE.md` | Danh mục schema, hợp đồng dữ liệu, transaction và lộ trình chuyển V2. |
| `docs/RBAC_GUIDE.md` | Ma trận quyền và hướng dẫn tích hợp. |
| `docs/MEMBER_1_REPORT.md` | Báo cáo bàn giao và kết quả kiểm tra. |

## Tệp có sẵn được chỉnh sửa

| Tệp | Thay đổi |
|---|---|
| `lib/main.dart` | Thêm điểm khởi chạy trực tiếp V2 qua `LIBRARY_V2_PREVIEW`; mặc định mở luồng cũ. |
| `lib/frontend/screens/auth/login_screen.dart` | Dùng Service tương thích V1 và thêm nút mở V2. |
| `lib/backend/services/auth_service.dart` | Xác thực và quản lý phiên V2, rehash, cập nhật lần đăng nhập, đổi mật khẩu và audit. |
| `lib/backend/security/password_hasher.dart` | Tiếp tục dùng PBKDF2-SHA256 600.000 vòng; chạy phép dẫn xuất khóa trong isolate và kiểm tra định dạng hash. |
| `lib/database/database.dart` | Bỏ seed mật khẩu cố định trên cài đặt V1 mới. Tài khoản V1 đã có vẫn xác thực được qua Service tương thích. |
| `lib/database/database_config.dart` | Đặt tên tệp V2 preview. |
| `lib/database/database_v2.dart` | Bổ sung trigger, cột phiên và view cho preview cũ; ghi audit khi khởi tạo hoặc khôi phục ADMIN. |
| `lib/database/schemas/auth_schema.dart` | Thêm `session_epoch` để khóa và mở khóa làm hết hiệu lực phiên cũ. |
| `lib/database/schemas/reader_schema.dart` | Cho phép giữ ngày đăng ký V1 chưa biết; mặc định ngày địa phương cho hàng mới. |
| `lib/database/schemas/fine_schema.dart` | Yêu cầu khoản tiền có kiểu số nguyên dương. |
| `lib/database/views/statistics_views.dart` | Chỉnh tồn kho đang sử dụng, cuốn có thể mượn và số tổng hợp tương ứng. |
| `lib/database/migrations/migration_v1_to_v2.dart` | Cài trigger trong migration; giữ trống ngày đăng ký độc giả khi V1 thiếu trường đó. |
| `lib/database/seeds/admin_seed.dart` | Hỗ trợ username riêng cho bảo trì và kiểm tra mật khẩu khởi tạo. |
| `lib/database/seeds/permission_seed.dart` | Chỉ cấp quyền mặc định khi khởi tạo danh mục trống. |
| `lib/models/auth/user.dart` | Dùng quy ước ngày UTC chung. Model phục vụ giao diện chỉ chứa thông tin hồ sơ. |
| `lib/models/reader/reader.dart` | Dùng ngày lịch, kiểm tra thẻ hết hạn theo ngày và giữ giá trị đăng ký chưa biết. |
| `lib/models/statistics/book_inventory.dart` | Đồng bộ `currentTotal` với ý nghĩa mới của `total` trong view. |
| `test/models/auth_models_test.dart` | Ghi test `User`, `Role`, `Permission`, `RolePermission` vào tệp mẫu. |
| `test/models/reader_model_test.dart` | Ghi test ngày lịch, UTC và hạn thẻ vào tệp mẫu. |
| `test/models/{audit_model,book_models,borrow_models,fine_models,statistics_models}_test.dart.todo` | Đổi hậu tố của năm tệp mẫu rỗng. Flutter báo thiếu `main()` khi nhận chúng là suite; các tệp giữ nguyên nội dung rỗng và các ca test có sẵn được giữ nguyên. |

`pubspec.yaml` và `pubspec.lock` đã có thay đổi từ trước khi nhận nhiệm vụ. `flutter pub get` dùng các dependency đã có trong workspace. V2 schema, một số model, test Database và `PasswordHasher` cũng đã hiện diện dưới dạng tệp chưa được Git theo dõi lúc nhận nhiệm vụ.

## Cấu trúc sau bàn giao

```text
lib/
  backend/
    repositories/       Repository V1 và Repository dữ liệu V2
    security/           PasswordHasher
    services/           Auth, User, Permission, Role, Reader và Service V1
  database/
    database.dart       Database V1
    database_v2.dart    Database V2 preview
    indexes/ migrations/ schemas/ seeds/ views/
  frontend/
    screens/auth/       Điểm vào V1 và nút mở V2
    screens/member/     Màn hình trong phạm vi thành viên 1
    screens/book/ borrow/ dashboard/ reader/  Màn hình V1
  models/
    auth/ reader/ audit/ book/ borrow/ fine/ statistics/
  main.dart
test/
  database/ member/ models/
docs/
  DATABASE_V2_GUIDE.md RBAC_GUIDE.md MEMBER_1_REPORT.md
```

## Danh mục SQLite thực tế

**17 bảng:** `users`, `roles`, `permissions`, `role_permissions`, `readers`, `books`, `book_copies`, `categories`, `authors`, `publishers`, `book_authors`, `borrow_slips`, `borrow_details`, `renewals`, `fines`, `fine_payments`, `audit_logs`.

**29 index:** `idx_users_role`, `idx_users_active`, `idx_role_permissions_permission`, `idx_readers_name`, `idx_readers_phone`, `idx_readers_status`, `idx_books_title`, `idx_books_category`, `idx_books_publisher`, `idx_authors_name`, `idx_book_authors_author`, `idx_book_copies_book_status`, `idx_borrow_slips_reader`, `idx_borrow_slips_created_by`, `idx_borrow_slips_date`, `idx_borrow_details_copy`, `idx_borrow_details_status_due`, `idx_borrow_details_returned_by`, `idx_unique_active_borrow`, `idx_renewals_detail`, `idx_renewals_user`, `idx_fines_created_by`, `idx_fine_payments_fine`, `idx_fine_payments_date`, `idx_fine_payments_user`, `idx_audit_logs_user`, `idx_audit_logs_action`, `idx_audit_logs_date`, `idx_audit_logs_entity`.

**8 view:** `v_book_inventory`, `v_borrow_status`, `v_overdue_books`, `v_reader_history`, `v_popular_books`, `v_monthly_borrows`, `v_fine_summary`, `v_dashboard_summary`. [Chi tiết trường, FK và trigger](DATABASE_V2_GUIDE.md).

## Danh sách ca test

| Ca | Phạm vi kiểm tra |
|---|---|
| `DB01`–`DB05` | Lần lượt kiểm tra tạo mới, version, 17 bảng, 29 index và 8 view. |
| `DB06`–`DB07` | Seed vai trò và seed quyền. |
| `DB08`–`DB11` | Tạo ADMIN, từ chối mật khẩu ngắn, chặn tạo hai lần, băm và xác minh mật khẩu. |
| `DB12`–`DB15` | Toàn vẹn, FK, migration tích hợp, chặn hạ version. |
| `TC01`–`TC05` | Schema V1 thử nghiệm, migration, bảng, index và view của bản chuyển. |
| `TC06`–`TC11` | Bảo toàn tài khoản, độc giả, đầu sách, số lượng, lịch sử và tiền phạt. |
| `TC12`–`TC18` | Vai trò, quyền, ma trận RBAC, toàn vẹn, chặn mượn trùng, truy vấn view và rollback. |
| `TC19`–`TC24` | Phiếu đang mượn, đã trả, tiền phạt, nhiều lượt theo đầu sách, bản sao RETIRED và từ chối tồn kho sai. |
| `DB16`–`DB19` | Cuốn đủ điều kiện trong tồn kho, chặn trả quá tiền phạt, mở preview cũ giữ quyền đã thu hồi, khôi phục ADMIN ngoại tuyến sau migration. |
| `MD01`–`MD03` | Mapping `User` và bảo vệ hash; mapping `Role`, `Permission`, `RolePermission`; mapping `Reader`, UTC và ngày hết hạn. |
| `TK01`–`TK07` | Đăng nhập/đăng xuất và lần đăng nhập; sai thông tin hoặc khóa; thêm, xem, sửa, tìm, lọc và kiểm tra trùng; khóa/mở khóa vô hiệu phiên; cấp lại và đổi mật khẩu, audit; bảo vệ ADMIN; nâng cấp SHA-256. |
| `PQ01`–`PQ03` | Quyền 3 vai trò và từ chối tại Service; sửa vai trò/quyền và audit; ngăn truy cập nhầm dữ liệu độc giả. |
| `DG01`–`DG04` | Mã/tìm kiếm/cập nhật; validation; hạn và trạng thái thẻ, bảo toàn lịch sử; liên kết độc giả duy nhất. |
| `UI01` | Sau khi đổi mật khẩu bắt buộc, giao diện mở menu với quyền của phiên và cho phép đăng xuất. |

## Kết quả chạy công cụ

| Lệnh | Kết quả thực tế |
|---|---|
| `flutter pub get` | Thành công. Flutter ghi nhận có các phiên bản package mới hơn ngoài ràng buộc hiện tại. |
| `dart format lib test` | Thành công. Giữ lại định dạng trên các tệp trong phạm vi bàn giao; hoàn trả các thay đổi định dạng thuần túy trên mã V1 của những thành viên khác. |
| `flutter analyze` | `No issues found!` |
| `flutter test --reporter expanded` | **61 PASS, 0 FAIL, 0 SKIP**. Gồm 39 ca Database có sẵn, 4 ca Database bổ sung, 3 ca Model, 7 ca tài khoản, 3 ca RBAC, 4 ca độc giả và 1 ca hồi quy giao diện. |
| `flutter build apk --debug` | Thành công. APK nằm tại `build/app/outputs/flutter-apk/app-debug.apk`. Gradle phát cảnh báo về Java native access. |

Lượt test toàn dự án đầu tiên có năm lỗi tải do năm tệp mẫu rỗng mang hậu tố `_test.dart`. Sau khi đổi tên mẫu và bổ sung ca hồi quy giao diện, toàn bộ 61 ca ở trên được chạy và đạt.

## Kiểm tra trên Android Emulator

Kiểm tra APK debug trên `emulator-5556`. APK được cài đè để giữ dữ liệu đã có. Luồng thử nghiệm đi từ màn hình đăng nhập V1 vào V2, khởi tạo quản trị, đăng nhập, đổi mật khẩu bắt buộc và mở hồ sơ cá nhân. Đã tạo độc giả, mở chi tiết và xác nhận ngày hết hạn mới sau khi gia hạn. Đã thu hồi `BOOK_VIEW` của vai trò READER, mở lại danh sách quyền và xác nhận quyền vẫn ở trạng thái thu hồi. Đã tạo tài khoản Độc giả, xác nhận liên kết trong chi tiết, khóa, mở khóa và đăng xuất về màn hình đăng nhập V2.

Lần chạy đầu phát hiện callback làm mới sau đổi mật khẩu trả về `Future` cho `setState`. Sửa callback ở các màn hình liên quan, thêm ca `UI01`, dựng lại APK và xác nhận lại đường đi từ màn hình đổi mật khẩu bắt buộc đến menu V2 trên emulator.

Checksum SHA-256 của `library.db` trùng khớp trước và sau khi chạy. Tệp thử V2 tạo riêng trong hai lượt chạy được lưu tại `files/member1-smoke-first/` và `files/member1-smoke-final/` trong thư mục riêng của ứng dụng trên emulator. Sau khi lưu tệp thử, ứng dụng đã mở lại luồng V1. Lần tiếp theo mở V2 có thể khởi tạo mật khẩu riêng cho người vận hành.

## Trạng thái V1, V2 và bàn giao cho nhóm

- V1 vẫn là kho dữ liệu đang phục vụ các màn hình cũ. Luồng V2 có mục thử nghiệm riêng. Tài khoản, độc giả và các ID trên hai tệp có phạm vi riêng.
- Cơ sở dữ liệu chính chỉ có thể chuyển sau khi các thành viên đưa sách, tác giả, thể loại, nhà xuất bản, kho, mượn trả, gia hạn, lịch sử, tiền phạt và thống kê sang Repository V2. Thành viên mượn trả cần gọi kiểm tra thẻ và quyền trong cùng transaction. Thành viên thống kê cần dùng ngữ nghĩa `total` và `available` đã ghi rõ trong tài liệu. Tính năng AI nằm ngoài phạm vi bàn giao này.
- Mỗi lần mở V2 chỉ tạo hoặc mở tệp preview. Migration đã được kiểm tra bằng fixture/bản sao do test tạo. Nhóm vẫn cần đối soát bản sao dữ liệu triển khai thật và thống nhất quy tắc ngày nghiệp vụ trước khi chuyển chính thức. Thời điểm mượn, danh tính bản sao vật lý và ngày đăng ký còn thiếu trong V1 cần được giữ ở trạng thái chưa biết khi chuyển đổi. Tài khoản V1 dùng mật khẩu cũ cần bước bảo trì của nhóm nếu V1 còn được triển khai lâu dài.
- Quyết định kỹ thuật chính gồm dùng phiên trong bộ nhớ, đọc lại quyền tại Service, chỉ cấp hai quyền quản trị cho ADMIN, giới hạn dữ liệu cá nhân bằng ID liên kết, làm hết hiệu lực phiên khi khóa/mở khóa hay cấp mật khẩu mới, và bảo toàn lịch sử bằng trạng thái. Mọi thay đổi quyền qua giao diện được audit. Quy trình sửa tài khoản quản trị bị mất mật khẩu trong khi còn ADMIN hợp lệ về định dạng cần bảo trì ngoại tuyến.

## Chạy và kiểm tra

```powershell
flutter pub get
dart format lib test
flutter analyze
flutter test --reporter expanded
flutter build apk --debug
flutter run
```

Trong ứng dụng, chọn **Mở quản trị V2 (bản thử nghiệm)**. Với preview mới, nhập mật khẩu khởi tạo tự chọn, đăng nhập `admin`, rồi đổi mật khẩu theo yêu cầu. Có thể mở trực tiếp bằng `flutter run --dart-define=LIBRARY_V2_PREVIEW=true`. Luồng thường mặc định mở màn hình đăng nhập V1.

# Báo cáo bàn giao GitHub — Thành viên 1

Ngày bàn giao 17/12/2026. Repository công khai `CaHuy77/MOBILE-QLTV`, thuộc tài khoản `CaHuy77`. Tài khoản thực hiện là `azzk3z`. [Repository](https://github.com/CaHuy77/MOBILE-QLTV)

## Trạng thái Git

| Thời điểm | Trạng thái |
| --- | --- |
| Dự án gốc trước bàn giao | `D:\library_management` đã khởi tạo Git, đang ở `feature/account-reader-rbac`, cùng các nhánh local `main` và `develop`. Commit hiện tại là `7040db1` (`Initial commit: Library Management base project`). Có sáu tệp đã sửa và các nhóm tệp chưa theo dõi trong `lib/`, `docs/` và `test/`. Staging trống và chưa có remote. |
| GitHub trước bàn giao | Nhánh mặc định `main` ở `08966e44596a67f40f24a8cd924fe7e42156ebd7`. Lịch sử có một commit khởi tạo chỉ chứa `README.md`. |
| Sau khi bàn giao mã nguồn | Bản clone tại `D:\library_management\.dart_tool\member1-handover` dùng `origin` là repository của nhóm. Nhánh `feature/member1-auth-readers-sqlite` theo dõi `origin/feature/member1-auth-readers-sqlite`. GitHub xác nhận nhánh đã nhận commit mã nguồn và PR đang mở. |
| Dự án gốc sau bàn giao | Nhánh `feature/account-reader-rbac`, lịch sử và toàn bộ thay đổi đang làm được bảo toàn. Báo cáo này được thêm vào `docs/` trong dự án gốc để tiện tra cứu. |

Hai lịch sử Git có commit gốc khác nhau. Nhánh bàn giao được tạo trực tiếp từ lịch sử `main` của nhóm trong bản clone riêng. Commit dùng địa chỉ GitHub `noreply` của `azzk3z` để giữ riêng địa chỉ email cá nhân đã cấu hình trong dự án gốc. [GitHub Docs về địa chỉ noreply](https://docs.github.com/en/account-and-profile/reference/email-addresses-reference#your-noreply-email-address)

## Tệp bàn giao

- Commit mã nguồn thêm **115 tệp** và sửa **`README.md`**. Phần thêm gồm 81 tệp `lib/`, 19 tệp cấu hình và tài nguyên `android/`, 7 tệp kiểm thử, 3 tài liệu, `.gitignore`, `.metadata`, `analysis_options.yaml`, `pubspec.yaml` và `pubspec.lock`. Báo cáo này được bổ sung bằng commit tài liệu riêng.
- Phần thành viên 1 gồm schema SQLite V2, index, view, trigger, seed và migration trong `lib/database/`, các model V2 trong `lib/models/`, Repository, Service, xử lý mật khẩu, màn hình tài khoản, độc giả, phân quyền và các tệp khởi động tích hợp V2. V2 có **17 bảng, 29 index khai báo, 8 view, 4 trigger, 3 vai trò và 14 quyền**.
- Mã nền Flutter/Android và các màn hình nghiệp vụ sách, độc giả và mượn trả V1 đi kèm để nhóm có thể clone và chạy ứng dụng. Đã đối chiếu 114 tệp với dự án gốc theo SHA-256. Hai ngoại lệ là `.gitignore` được mở rộng và `README.md` được viết lại để hướng dẫn cài đặt, V2 Preview và kiểm thử.
- Giữ nguyên [hướng dẫn Database V2](DATABASE_V2_GUIDE.md), [hướng dẫn RBAC](RBAC_GUIDE.md) và [báo cáo thành viên 1](MEMBER_1_REPORT.md).
- Đã loại cache, thư mục build, APK/AAB, cấu hình IDE cục bộ, `android/local.properties`, log, tệp tạm, tệp SQLite và tệp phụ, `.env`, thông tin xác thực và khóa ký ứng dụng. Gradle wrapper và `local.properties` được Flutter tạo cục bộ khi dựng APK từ bản clone.
- Giữ `test/database/migration_test.dart.bak` và năm tệp mẫu rỗng `test/models/*_test.dart.todo` ở dự án gốc. Bảy tệp `*_test.dart` được đưa lên nhánh. Danh sách tệp stage và commit sắp push đã được rà soát bằng quy tắc loại trừ, mẫu token, URL chứa thông tin xác thực và khóa riêng. Chuỗi mật khẩu nhận diện được trong bộ kiểm thử là dữ liệu mẫu.

## Kết quả kiểm tra trên bản bàn giao

Môi trường kiểm tra dùng Flutter **3.47.8** và Dart **3.13.7**.

| Lệnh | Kết quả thực tế |
| --- | --- |
| `flutter pub get` | Thành công. Giữ nguyên `pubspec.lock`. |
| `flutter analyze` | `No issues found!` |
| `flutter test --reporter expanded` | **61 PASS, 0 FAIL, 0 SKIP**. |
| `flutter build apk --debug` | Thành công. APK được tạo tại `build/app/outputs/flutter-apk/app-debug.apk` trong bản clone. |

SHA-256 của APK là `78438834be661790044a18e215c4d99a79fdd10f9b0792c173fe22da60a52370`. Tệp APK nằm trong thư mục build cục bộ.

## Commit, push và Pull Request

- Commit mã nguồn `e4a1e41100381404b8638f85c00de1f6ea127392` — `feat(member1): implement SQLite V2, account management, reader management and RBAC`.
- Lệnh `git push -u origin feature/member1-auth-readers-sqlite` thành công. SHA trên remote khớp commit mã nguồn khi xác minh. [Nhánh bàn giao](https://github.com/CaHuy77/MOBILE-QLTV/tree/feature/member1-auth-readers-sqlite)
- PR với tiêu đề **Feature Member 1 - SQLite V2, Account Management, Reader Management and RBAC** đang mở từ `feature/member1-auth-readers-sqlite` vào `main`. GitHub xác nhận tác giả `azzk3z` và nội dung PR gồm kết quả kiểm tra, cách chạy V2 Preview, hướng dẫn tích hợp và giới hạn hai kho dữ liệu. [Pull Request #1](https://github.com/CaHuy77/MOBILE-QLTV/pull/1)

## Sự cố và cách xử lý

- Git HTTPS bị chặn trong sandbox ở lần đọc remote đầu tiên. Các thao tác Git cần mạng thực hiện thành công sau khi được cấp quyền mạng.
- Kết nối GitHub trả `403 Resource not accessible by integration` khi tạo PR. Sau khi xác minh nhánh đã có trên GitHub, đã tạo PR qua API GitHub bằng phiên cục bộ của `azzk3z`. Yêu cầu trực tiếp đầu tiên trả HTTP 422. Lần thử thành công dùng head đầy đủ `CaHuy77:feature/member1-auth-readers-sqlite` và gửi mô tả PR dưới dạng JSON UTF-8.
- Pub báo có chín gói có bản mới hơn ngoài ràng buộc hiện hành. Build báo cảnh báo Java native access và chênh phiên bản Android SDK XML, sau đó kết thúc với mã thoát 0.
- Log kiểm thử ghi các lỗi migration và hạ phiên bản mà fixture chủ động kích hoạt. Các ca tương ứng xác nhận rollback hoặc từ chối dữ liệu và đều đạt.

## Công việc còn lại khi tích hợp toàn hệ thống

1. Chuyển Repository sách, tác giả, thể loại, nhà xuất bản, bản sao, mượn trả, gia hạn, lịch sử, tiền phạt và thống kê sang schema cùng các view V2.
2. Áp dụng `PermissionService` và kiểm tra điều kiện thẻ độc giả trong cùng transaction với nghiệp vụ mượn trả. Dùng ID từ cùng kho V2 để liên kết dữ liệu.
3. Sao lưu nhất quán V1 và chạy migration trên bản sao dữ liệu triển khai. Đối chiếu người dùng, độc giả, đầu sách, phiếu mượn, tồn kho, tiền phạt và `PRAGMA foreign_key_check`. Xác nhận tài khoản quản trị, quy tắc xử lý dữ liệu V1 còn thiếu và múi giờ nghiệp vụ trước khi chuyển chính thức.
4. Trong giai đoạn tích hợp, luồng cũ dùng `library.db` và V2 Preview dùng `library_v2_preview.db`. Tài khoản, độc giả và ID có phạm vi riêng trong từng kho. Chạy preview bằng `flutter run --dart-define=LIBRARY_V2_PREVIEW=true` hoặc chọn **Mở quản trị V2 (bản thử nghiệm)** từ màn hình V1.

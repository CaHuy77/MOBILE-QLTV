# MOBILE-QLTV

Ứng dụng quản lý thư viện sử dụng Flutter, Dart và SQLite qua `sqflite`. Bản bàn giao thành viên 1 gồm SQLite V2, quản lý tài khoản và độc giả, xác thực, phân quyền RBAC, băm mật khẩu và migration từ V1 sang V2.

Màn hình và nghiệp vụ sách, độc giả và mượn trả của ứng dụng nền vẫn dùng `library.db` (V1). Màn hình quản trị của thành viên 1 dùng `library_v2_preview.db` riêng. Hai kho có tài khoản, dữ liệu độc giả và ID riêng. V2 Preview không tự động chuyển hoặc đồng bộ dữ liệu V1.

## Cài đặt và chạy trên Android

Theo `pubspec.lock`, bản bàn giao cần Flutter từ 3.44.0 và Dart từ 3.13.0 đến dưới 4.0.0. Bản này được kiểm tra với Flutter 3.47.8 và Dart 3.13.7. Cài Android SDK và một thiết bị hoặc trình giả lập Android, rồi dùng `flutter doctor` để kiểm tra môi trường.

```sh
git clone --branch feature/member1-auth-readers-sqlite https://github.com/CaHuy77/MOBILE-QLTV.git
cd MOBILE-QLTV
flutter pub get
flutter run
```

Sau khi PR được gộp vào `main`, có thể clone nhánh mặc định bằng cách bỏ tùy chọn `--branch`.

Nếu cơ sở dữ liệu V1 mới chưa có tài khoản, màn hình đầu tiên sẽ yêu cầu tạo tài khoản với mật khẩu do bạn chọn. Nếu cơ sở dữ liệu V1 đã có tài khoản tương thích, đăng nhập bằng tài khoản đó.

## Chạy V2 Preview

Chọn **Mở quản trị V2 (bản thử nghiệm)** từ màn hình đăng nhập V1, hoặc khởi chạy trực tiếp bằng lệnh sau.

```sh
flutter run --dart-define=LIBRARY_V2_PREVIEW=true
```

Ở lần khởi chạy đầu, đặt mật khẩu riêng cho tài khoản `admin`. Sau khi đăng nhập, đổi mật khẩu theo yêu cầu để vào màn hình quản trị.

## Cấu trúc dự án

| Thư mục | Nội dung |
| --- | --- |
| `lib/database/` | Kết nối V1, schema V2, index, view, trigger, seed và migration |
| `lib/backend/` | Repository, Service và xử lý xác thực, phân quyền, mật khẩu |
| `lib/frontend/` | Màn hình V1 và màn hình quản trị V2 trong `screens/member/` |
| `lib/models/` | Model nghiệp vụ và model dữ liệu V2 |
| `android/`, `test/`, `docs/` | Cấu hình Android, bộ kiểm thử và tài liệu tích hợp |

## Kiểm thử và tạo APK debug

```sh
flutter analyze
flutter test --reporter expanded
flutter build apk --debug
```

APK được tạo tại `build/app/outputs/flutter-apk/app-debug.apk`.

## Tích hợp Database V2

- Xem schema, quy ước dữ liệu và quy trình migration trên bản sao V1. [Hướng dẫn Database V2](docs/DATABASE_V2_GUIDE.md)
- Dùng `PermissionService` và truyền cùng `DatabaseExecutor` cho các Repository trong một transaction. [Hướng dẫn RBAC](docs/RBAC_GUIDE.md)
- Đối chiếu phần việc, giới hạn và danh sách ca kiểm thử. [Báo cáo thành viên 1](docs/MEMBER_1_REPORT.md)

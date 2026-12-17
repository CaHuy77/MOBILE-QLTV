import '../../database/database_dates.dart';

class MemberException implements Exception {
  final String message;
  const MemberException(this.message);

  @override
  String toString() => message;
}

class MemberValidation {
  MemberValidation._();

  static String requiredText(String value, String label) {
    final text = value.trim();
    if (text.isEmpty) throw MemberException('Vui lòng nhập $label.');
    return text;
  }

  static String username(String value) {
    final text = value.trim();
    if (!RegExp(r'^[a-zA-Z0-9_.-]{3,40}$').hasMatch(text)) {
      throw const MemberException(
        'Tên đăng nhập phải có 3–40 chữ cái, chữ số hoặc dấu . _ -.',
      );
    }
    return text;
  }

  static String? optionalText(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  static String? email(String? value) {
    final text = optionalText(value);
    if (text != null &&
        !RegExp(r'^[^\s@]+@[^\s@.]+(?:\.[^\s@.]+)+$').hasMatch(text)) {
      throw const MemberException('Email không đúng định dạng.');
    }
    return text;
  }

  static String? phone(String? value, {bool required = false}) {
    final text = optionalText(value);
    if (text == null && required) {
      throw const MemberException('Vui lòng nhập số điện thoại.');
    }
    if (text != null &&
        !RegExp(
          r'^\+?[0-9]{8,15}$',
        ).hasMatch(text.replaceAll(RegExp(r'[ .-]'), ''))) {
      throw const MemberException('Số điện thoại phải có từ 8 đến 15 chữ số.');
    }
    return text;
  }

  static void password(String value) {
    if (value.trim().length < 12 || value.length > 256) {
      throw const MemberException(
        'Mật khẩu phải có 12–256 ký tự, không tính khoảng trắng ở hai đầu khi kiểm tra độ dài tối thiểu.',
      );
    }
  }

  static DateTime? date(String value, String label) {
    final text = optionalText(value);
    if (text == null) return null;
    final date = DatabaseDates.parseDay(text);
    if (text.length != 10 || date == null || date.year < 1) {
      throw MemberException('$label phải là ngày hợp lệ theo dạng YYYY-MM-DD.');
    }
    return date;
  }
}

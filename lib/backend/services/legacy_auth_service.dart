import 'auth_service.dart';
import 'member_validation.dart';

class LegacyAuthService {
  final AuthService _auth;

  LegacyAuthService({AuthService? auth}) : _auth = auth ?? AuthService();

  Future<bool> needsSetup() => _auth.needsSetup();

  Future<void> setup(String username, String password) async {
    final login = MemberValidation.username(username);
    MemberValidation.password(password);
    await _auth.setup(password, username: login);
  }

  Future<bool> login(String username, String password) async {
    try {
      await _auth.login(username, password);
      return true;
    } on MemberException {
      return false;
    }
  }
}

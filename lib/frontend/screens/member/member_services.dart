import '../../../backend/services/auth_service.dart';
import '../../../backend/services/permission_service.dart';
import '../../../backend/services/reader_service.dart';
import '../../../backend/services/role_service.dart';
import '../../../backend/services/user_service.dart';

class MemberServices {
  final AuthService auth;
  late final permissions = PermissionService(auth);
  late final users = UserService(permissions);
  late final roles = RoleService(permissions);
  late final readers = ReaderService(permissions);

  MemberServices({AuthService? auth}) : auth = auth ?? AuthService();
}

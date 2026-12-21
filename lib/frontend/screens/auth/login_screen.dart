import 'package:flutter/material.dart';

import '../member/member_workspace.dart';

/// The account workspace owns setup, sign-in, and the authenticated session.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) => const MemberWorkspace();
}

import 'package:flutter/material.dart';
import 'frontend/core/style.dart';
import 'frontend/screens/auth/login_screen.dart';
import 'frontend/screens/member/member_workspace.dart';

void main() => runApp(const LibraryApp());

class LibraryApp extends StatelessWidget {
  const LibraryApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Quản lý thư viện',
    debugShowCheckedModeBanner: false,
    theme: AppStyle.theme,
    home: const bool.fromEnvironment('LIBRARY_V2_PREVIEW')
        ? const MemberWorkspace()
        : const LoginScreen(),
  );
}

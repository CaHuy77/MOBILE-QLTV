import 'package:flutter/material.dart';
import 'frontend/core/style.dart';
import 'frontend/screens/auth/login_screen.dart';

void main() => runApp(const LibraryApp());

class LibraryApp extends StatelessWidget {
  const LibraryApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Quản lý thư viện',
        debugShowCheckedModeBanner: false,
        theme: AppStyle.theme,
        home: const LoginScreen(),
      );
}

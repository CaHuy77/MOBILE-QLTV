import 'package:flutter/material.dart';
import '../../../backend/services/auth_service.dart';
import '../../core/helpers.dart';
import '../../widgets/headbar.dart';
import '../dashboard/dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _user = TextEditingController();
  final _pass = TextEditingController();

  Future<void> _login() async {
    final ok = await AuthService().login(_user.text, _pass.text);
    if (!mounted) return;
    if (!ok) return showMessage(context, 'Sai tài khoản hoặc mật khẩu');
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => const DashboardScreen()));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const HeadBar('Đăng nhập'),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          TextField(controller: _user,
              decoration: const InputDecoration(labelText: 'Tài khoản')),
          const SizedBox(height: 12),
          TextField(controller: _pass, obscureText: true,
              decoration: const InputDecoration(labelText: 'Mật khẩu')),
          const SizedBox(height: 16),
          FilledButton(onPressed: _login, child: const Text('Đăng nhập')),
        ]),
      );
}

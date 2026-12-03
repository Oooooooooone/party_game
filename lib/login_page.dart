import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  String? error;
  bool loading = false;

  Future<void> login() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await FirebaseAuth.instance.signInAnonymously();
    } catch (e) {
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🎮', style: TextStyle(fontSize: 72)),
              const SizedBox(height: 8),
              neonTitle('와글와글', 56),
              const SizedBox(height: 8),
              const Text('친구들과 실시간 파티 퀴즈', style: TextStyle(fontSize: 18, color: Colors.white70)),
              const SizedBox(height: 48),
              SizedBox(
                width: 260,
                child: FilledButton(
                  onPressed: loading ? null : login,
                  child: Text(loading ? '접속 중...' : '시작하기'),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 16),
                Text(error!, style: const TextStyle(color: neonRed)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

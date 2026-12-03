import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'providers.dart';
import 'theme.dart';

class NicknamePage extends ConsumerStatefulWidget {
  const NicknamePage({super.key});

  @override
  ConsumerState<NicknamePage> createState() => _NicknamePageState();
}

class _NicknamePageState extends ConsumerState<NicknamePage> {
  final controller = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool saving = false;
  String? error;

  String? check(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return '닉네임을 입력하세요';
    if (text.length < 2 || text.length > 10) return '닉네임은 2~10자로 입력하세요';
    return null;
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    final uid = FirebaseAuth.instance.currentUser!.uid;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'nickname': controller.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 8));
      ref.invalidate(nicknameProvider);
    } catch (e) {
      setState(() {
        error = '저장 실패: $e';
        saving = false;
      });
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🙋', style: TextStyle(fontSize: 64)),
                const SizedBox(height: 8),
                neonTitle('닉네임을 정해요', 32),
                const SizedBox(height: 8),
                const Text('게임에서 친구들에게 보이는 이름이에요', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 32),
                TextFormField(
                  controller: controller,
                  maxLength: 10,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  decoration: const InputDecoration(hintText: '닉네임 (2~10자)'),
                  validator: check,
                  onFieldSubmitted: (_) => save(),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: saving ? null : save,
                    child: Text(saving ? '저장 중...' : '저장하고 시작'),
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
      ),
    );
  }
}

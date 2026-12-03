import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'providers.dart';
import 'rooms.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  bool loading = false;

  void showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> create() async {
    setState(() => loading = true);
    try {
      final roomId = await createRoom();
      if (!mounted) return;
      context.go('/room/$roomId');
    } catch (e) {
      showMessage('방 만들기 실패: $e');
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> join() async {
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('방 코드 입력'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          maxLength: 6,
          autofocus: true,
          decoration: const InputDecoration(hintText: '6자리 숫자'),
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')),
          TextButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('입장')),
        ],
      ),
    );
    if (code == null || code.isEmpty) return;
    if (code.length != 6) {
      showMessage('방 코드는 6자리 숫자예요');
      return;
    }

    setState(() => loading = true);
    try {
      final roomId = await joinRoom(code);
      if (!mounted) return;
      if (roomId == null) {
        showMessage('없는 방이에요. 코드를 다시 확인해주세요');
      } else {
        context.go('/room/$roomId');
      }
    } catch (e) {
      showMessage('입장 실패: $e');
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final nickname = ref.watch(nicknameProvider).value ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('와글와글')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('안녕하세요, $nickname님', style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 32),
            SizedBox(
              width: 200,
              child: ElevatedButton(onPressed: loading ? null : create, child: const Text('방 만들기')),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: 200,
              child: OutlinedButton(onPressed: loading ? null : join, child: const Text('방 코드로 입장')),
            ),
            if (loading) ...[
              const SizedBox(height: 24),
              const CircularProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }
}

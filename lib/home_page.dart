import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'providers.dart';
import 'rooms.dart';
import 'theme.dart';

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
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: 8),
          decoration: const InputDecoration(hintText: '000000', counterText: ''),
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

  Widget menuCard(String emoji, String title, String sub, Color color, VoidCallback? onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: glowBox(color, radius: 24),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 40)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
                  const SizedBox(height: 4),
                  Text(sub, style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: color),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nickname = ref.watch(nicknameProvider).value ?? '';
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: neonTitle('와글와글', 44)),
                  const SizedBox(height: 8),
                  Text('👋 $nickname님, 한 판 할까요?', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, color: Colors.white70)),
                  const SizedBox(height: 40),
                  menuCard('🎉', '방 만들기', '방장이 되어 친구들을 불러요', neonPink, loading ? null : create),
                  const SizedBox(height: 16),
                  menuCard('🔑', '방 코드로 입장', '친구에게 받은 6자리 코드', neonCyan, loading ? null : join),
                  if (loading) ...[
                    const SizedBox(height: 24),
                    const Center(child: CircularProgressIndicator()),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

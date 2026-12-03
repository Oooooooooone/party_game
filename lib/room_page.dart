import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class RoomPage extends StatelessWidget {
  final String roomId;
  const RoomPage({super.key, required this.roomId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('대기실'),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/home')),
      ),
      body: Center(
        child: FutureBuilder(
          future: FirebaseFirestore.instance.collection('rooms').doc(roomId).get(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const CircularProgressIndicator();
            final code = snapshot.data!.data()?['code'] ?? '?';
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('방 코드', style: TextStyle(fontSize: 20)),
                const SizedBox(height: 8),
                Text(code, style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, letterSpacing: 8)),
                const SizedBox(height: 8),
                TextButton.icon(
                  icon: const Icon(Icons.copy),
                  label: const Text('코드 복사'),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: code));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('방 코드를 복사했어요')));
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

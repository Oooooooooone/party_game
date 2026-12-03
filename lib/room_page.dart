import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'providers.dart';
import 'rooms.dart';

class RoomPage extends ConsumerWidget {
  final String roomId;
  const RoomPage({super.key, required this.roomId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final room = ref.watch(roomProvider(roomId));
    final players = ref.watch(playersProvider(roomId));
    final myUid = FirebaseAuth.instance.currentUser!.uid;

    ref.listen(roomProvider(roomId), (prev, next) {
      if (next.value?['status'] == 'playing') context.go('/game/$roomId');
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('대기실'),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/home')),
      ),
      body: room.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text('에러: $e')),
        data: (roomData) {
          if (roomData == null) return const Center(child: Text('없는 방이에요'));
          final code = roomData['code'] ?? '?';
          final hostId = roomData['hostId'];

          return players.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, s) => Center(child: Text('에러: $e')),
            data: (list) {
              final me = list.where((p) => p['uid'] == myUid).firstOrNull;
              final myReady = me?['ready'] == true;
              final readyCount = list.where((p) => p['ready'] == true).length;

              return Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Text('방 코드', style: TextStyle(fontSize: 18)),
                    Text(code, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, letterSpacing: 8)),
                    TextButton.icon(
                      icon: const Icon(Icons.copy),
                      label: const Text('코드 복사'),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: code));
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('방 코드를 복사했어요')));
                      },
                    ),
                    const SizedBox(height: 8),
                    gameSelector(roomData, myUid == hostId),
                    const SizedBox(height: 16),
                    Text('참가자 ${list.length}명 (준비 $readyCount명)', style: const TextStyle(fontSize: 18)),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView(
                        children: [
                          for (final p in list)
                            Card(
                              child: ListTile(
                                leading: Icon(p['uid'] == hostId ? Icons.star : Icons.person),
                                title: Text('${p['nickname'] ?? '?'}${p['uid'] == myUid ? ' (나)' : ''}'),
                                subtitle: p['uid'] == hostId ? const Text('방장') : null,
                                trailing: p['ready'] == true
                                    ? const Text('준비 완료', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold))
                                    : const Text('대기 중', style: TextStyle(color: Colors.grey)),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (me != null)
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: () => setReady(roomId, !myReady),
                          child: Text(myReady ? '준비 취소' : '준비'),
                        ),
                      ),
                    if (myUid == hostId) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: readyCount == list.length
                              ? () async {
                                  try {
                                    await startGame(roomId);
                                  } catch (e) {
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('시작 실패: $e')));
                                  }
                                }
                              : null,
                          child: Text(readyCount == list.length ? '게임 시작' : '모두 준비하면 시작할 수 있어요'),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget gameSelector(Map<String, dynamic> room, bool isHost) {
    final gameType = room['gameType'] == 'jamo' ? 'jamo' : 'quiz';
    final category = room['category'] ?? '전체';

    if (!isHost) {
      final text = gameType == 'jamo' ? '단어 퀴즈 ($category)' : '스피드 퀴즈';
      return Text('게임: $text', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold));
    }

    return Column(
      children: [
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'quiz', label: Text('스피드 퀴즈')),
            ButtonSegment(value: 'jamo', label: Text('단어 퀴즈')),
          ],
          selected: {gameType},
          onSelectionChanged: (v) => setGameType(roomId, v.first, category),
        ),
        if (gameType == 'jamo') ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final c in jamoCategories)
                ChoiceChip(
                  label: Text(c),
                  selected: category == c,
                  onSelected: (_) => setGameType(roomId, 'jamo', c),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'providers.dart';
import 'rooms.dart';
import 'theme.dart';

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

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                          decoration: glowBox(neonPink),
                          child: Column(
                            children: [
                              const Text('방 코드', style: TextStyle(color: Colors.white70)),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(code,
                                      style: const TextStyle(
                                          fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: 8, color: neonPink)),
                                  IconButton(
                                    icon: const Icon(Icons.copy, color: neonCyan),
                                    tooltip: '코드 복사',
                                    onPressed: () async {
                                      await Clipboard.setData(ClipboardData(text: code));
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(const SnackBar(content: Text('방 코드를 복사했어요')));
                                    },
                                  ),
                                ],
                              ),
                              const Text('친구에게 코드를 알려주세요', style: TextStyle(color: Colors.white54, fontSize: 13)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        gameSelector(roomData, myUid == hostId),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Text('참가자 ${list.length}명', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            const Spacer(),
                            Text('준비 $readyCount / ${list.length}', style: const TextStyle(color: neonGreen)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: ListView(
                            children: [
                              for (final p in list) playerTile(p, p['uid'] == hostId, p['uid'] == myUid),
                            ],
                          ),
                        ),
                        if (me != null)
                          SizedBox(
                            width: double.infinity,
                            child: myReady
                                ? OutlinedButton(onPressed: () => setReady(roomId, false), child: const Text('준비 취소'))
                                : ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: neonGreen, foregroundColor: Colors.black),
                                    onPressed: () => setReady(roomId, true),
                                    child: const Text('준비!'),
                                  ),
                          ),
                        if (myUid == hostId) ...[
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: readyCount == list.length
                                  ? () async {
                                      try {
                                        await startGame(roomId);
                                      } catch (e) {
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(SnackBar(content: Text('시작 실패: $e')));
                                      }
                                    }
                                  : null,
                              child: Text(readyCount == list.length ? '🚀 게임 시작' : '모두 준비하면 시작할 수 있어요'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget playerTile(Map<String, dynamic> p, bool isHost, bool isMe) {
    final name = (p['nickname'] ?? '?').toString();
    final color = avatarColor(name);
    final ready = p['ready'] == true;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isMe ? neonCyan : Colors.transparent, width: 2),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color,
            child: Text(name.isEmpty ? '?' : name[0],
                style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text('${isHost ? '👑 ' : ''}$name${isMe ? ' (나)' : ''}',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: ready ? neonGreen.withValues(alpha: 0.2) : cardColor2,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(ready ? '준비 완료' : '대기 중',
                style: TextStyle(color: ready ? neonGreen : Colors.white54, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget gameSelector(Map<String, dynamic> room, bool isHost) {
    final gameType = room['gameType'] == 'jamo' ? 'jamo' : 'quiz';
    final category = room['category'] ?? '전체';

    if (!isHost) {
      final text = gameType == 'jamo' ? '단어 퀴즈 ($category)' : '스피드 퀴즈';
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16)),
        child: Text('🎮 게임: $text', textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      );
    }

    return Column(
      children: [
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'quiz', label: Text('⚡ 스피드 퀴즈')),
            ButtonSegment(value: 'jamo', label: Text('🔤 단어 퀴즈')),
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
                  selectedColor: neonCyan,
                  labelStyle: TextStyle(color: category == c ? Colors.black : Colors.white, fontWeight: FontWeight.bold),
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

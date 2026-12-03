import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'jamo.dart';
import 'providers.dart';
import 'rooms.dart';
import 'server_time.dart';
import 'theme.dart';

class GamePage extends ConsumerStatefulWidget {
  final String roomId;
  const GamePage({super.key, required this.roomId});

  @override
  ConsumerState<GamePage> createState() => _GamePageState();
}

class _GamePageState extends ConsumerState<GamePage> {
  Timer? timer;
  bool busy = false;
  int gradedIndex = -1;
  int nextedIndex = -1;
  Map<int, int> myChoices = {};
  Map<int, String> myTexts = {};
  final textController = TextEditingController();
  int textIndex = -1;
  final myUid = FirebaseAuth.instance.currentUser!.uid;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(milliseconds: 250), (_) => tick());
  }

  @override
  void dispose() {
    timer?.cancel();
    textController.dispose();
    super.dispose();
  }

  Future<void> tick() async {
    if (!mounted) return;
    setState(() {});

    final room = ref.read(roomProvider(widget.roomId)).value;
    if (room == null || room['hostId'] != myUid || room['status'] != 'playing') return;
    if (busy) return;

    final index = room['currentIndex'] as int;
    final endAt = room['phaseEndAt'] == null ? null : (room['phaseEndAt'] as Timestamp).toDate();
    final timeUp = endAt != null && serverNow().isAfter(endAt);

    busy = true;
    try {
      if (room['phase'] == 'question' && gradedIndex != index) {
        final players = ref.read(playersProvider(widget.roomId)).value ?? [];
        final answers = ref.read(answersProvider(widget.roomId)).value ?? [];
        final answered = answers.where((a) => a['index'] == index).length;
        if (timeUp || (players.isNotEmpty && answered >= players.length)) {
          gradedIndex = index;
          await gradeQuestion(widget.roomId, room);
        }
      } else if (room['phase'] == 'reveal' && nextedIndex != index && timeUp) {
        nextedIndex = index;
        await nextQuestion(widget.roomId, room);
      }
    } catch (e) {
      debugPrint('진행 에러: $e');
    }
    busy = false;
  }

  Future<void> skip(Map<String, dynamic> room) async {
    final index = room['currentIndex'] as int;
    if (busy || gradedIndex == index) return;
    busy = true;
    gradedIndex = index;
    try {
      await gradeQuestion(widget.roomId, room);
    } catch (e) {
      showError(e);
    }
    busy = false;
  }

  void submitByEnter(int index) {
    Future.delayed(const Duration(milliseconds: 100), () => submitText(index));
  }

  bool answered(int index) => myChoices.containsKey(index) || myTexts.containsKey(index);

  Future<void> choose(int index, int choice) async {
    if (answered(index)) return;
    setState(() => myChoices[index] = choice);
    try {
      await sendAnswer(widget.roomId, index, choice: choice);
    } catch (e) {
      showError(e);
    }
  }

  Future<void> submitText(int index) async {
    final text = textController.text.trim();
    if (text.isEmpty || answered(index)) return;
    setState(() => myTexts[index] = text);
    try {
      await sendAnswer(widget.roomId, index, text: text);
    } catch (e) {
      showError(e);
    }
  }

  Future<void> leaveGame() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('게임에서 나갈까요?'),
        content: const Text('나가면 이번 게임에는 다시 못 들어와요.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('취소')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('나가기')),
        ],
      ),
    );
    if (ok == true && mounted) context.go('/home');
  }

  void showError(Object e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('답 저장 실패: $e')));
  }

  @override
  Widget build(BuildContext context) {
    final room = ref.watch(roomProvider(widget.roomId)).value;
    final players = ref.watch(playersProvider(widget.roomId)).value ?? [];
    ref.watch(answersProvider(widget.roomId));

    ref.listen(roomProvider(widget.roomId), (prev, next) {
      if (next.value?['status'] == 'waiting') context.go('/room/${widget.roomId}');
    });

    if (room == null || room['questionIds'] == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (room['status'] == 'finished') return resultView(players, room['hostId'] == myUid);
    if (room['status'] == 'waiting') {
      return Scaffold(
        body: Center(
          child: ElevatedButton(onPressed: () => context.go('/room/${widget.roomId}'), child: const Text('대기실로')),
        ),
      );
    }

    final index = room['currentIndex'] as int;
    final total = (room['questionIds'] as List).length;
    final qid = room['questionIds'][index] as String;
    final question = ref.watch(questionProvider(qid)).value;
    final reveal = room['phase'] == 'reveal';
    final seconds = (room['phaseSeconds'] ?? choiceSeconds) as int;
    final noTimer = seconds == 0;
    final answers = ref.read(answersProvider(widget.roomId)).value ?? [];
    final answeredCount = answers.where((a) => a['index'] == index).length;
    final isHost = room['hostId'] == myUid;

    if (textIndex != index) {
      textIndex = index;
      textController.clear();
    }

    var left = 0.0;
    if (room['phaseEndAt'] != null) {
      final endAt = (room['phaseEndAt'] as Timestamp).toDate();
      left = endAt.difference(serverNow()).inMilliseconds / 1000;
      if (left < 0) left = 0;
    }

    var correct = false;
    if (question != null) {
      correct = isCorrect(question, {'choice': myChoices[index], 'text': myTexts[index]});
    }

    final timerColor = left <= 3 ? neonRed : neonCyan;

    return Scaffold(
      appBar: AppBar(
        title: Text('문제 ${index + 1} / $total'),
        automaticallyImplyLeading: false,
        actions: [TextButton(onPressed: leaveGame, child: const Text('나가기'))],
      ),
      body: question == null
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!reveal && noTimer) ...[
                        Text('✍️ 제출 $answeredCount / ${players.length}명',
                            textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, color: Colors.white70)),
                        if (isHost)
                          TextButton(onPressed: () => skip(room), child: const Text('넘기기 (정답 공개)')),
                      ] else if (!reveal) ...[
                        Text('${left.ceil()}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.w900,
                              color: timerColor,
                              shadows: [Shadow(color: timerColor, blurRadius: 16)],
                            )),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: left / seconds,
                            minHeight: 10,
                            color: timerColor,
                            backgroundColor: cardColor2,
                          ),
                        ),
                      ] else
                        Text(
                          correct ? '정답! 🎉' : '아쉬워요 😢',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w900,
                            color: correct ? neonGreen : neonRed,
                            shadows: [Shadow(color: correct ? neonGreen : neonRed, blurRadius: 16)],
                          ),
                        ),
                      const SizedBox(height: 24),
                      if (question['type'] == 'jamo')
                        jamoView(question, index, reveal)
                      else
                        choiceView(question, index, reveal, left),
                      if (!reveal && answered(index))
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text('제출 완료! 다른 사람을 기다리는 중...',
                              textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
                        ),
                      if (reveal) ...[
                        const SizedBox(height: 24),
                        scoreList(players),
                      ],
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget choiceView(Map<String, dynamic> question, int index, bool reveal, double left) {
    final canTap = !(reveal || answered(index) || left <= 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          decoration: glowBox(neonCyan),
          child: Text(question['text'] ?? '',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 24),
        for (var i = 0; i < (question['choices'] as List).length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: choiceButton(i, question['choices'][i], myChoices[index], question['answer'], reveal,
                canTap ? () => choose(index, i) : null),
          ),
      ],
    );
  }

  Widget choiceButton(int i, String text, int? mine, int answer, bool reveal, VoidCallback? onTap) {
    var color = choiceColors[i % 4];
    var fill = cardColor;
    var dim = false;
    if (reveal) {
      if (i == answer) {
        color = neonGreen;
        fill = neonGreen.withValues(alpha: 0.25);
      } else if (i == mine) {
        color = neonRed;
        fill = neonRed.withValues(alpha: 0.25);
      } else {
        dim = true;
      }
    } else if (mine != null) {
      if (i == mine) {
        fill = color.withValues(alpha: 0.3);
      } else {
        dim = true;
      }
    }
    final letter = ['A', 'B', 'C', 'D'][i % 4];
    return Opacity(
      opacity: dim ? 0.4 : 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color, width: 2),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
                child: Text(letter, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 18)),
              ),
              const SizedBox(width: 16),
              Expanded(child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
              if (reveal && i == answer) const Icon(Icons.check_circle, color: neonGreen),
              if (reveal && i == mine && i != answer) const Icon(Icons.cancel, color: neonRed),
            ],
          ),
        ),
      ),
    );
  }

  Widget jamoView(Map<String, dynamic> question, int index, bool reveal) {
    final answer = question['answer'].toString();
    final jamo = shuffledJamo(answer, question['answer'] + question['category']);
    final canType = !reveal && !answered(index);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: neonPink.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: neonPink),
            ),
            child: Text('🏷️ ${question['category']}', style: const TextStyle(color: neonPink, fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < jamo.length; i++)
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: cardColor2,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: choiceColors[i % 4].withValues(alpha: 0.7)),
                ),
                child: Text(jamo[i], style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: choiceColors[i % 4])),
              ),
          ],
        ),
        const SizedBox(height: 28),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < answer.length; i++)
              Container(
                width: 60,
                height: 60,
                margin: const EdgeInsets.all(5),
                alignment: Alignment.center,
                decoration: glowBox(neonYellow, radius: 14),
                child: Text(reveal ? answer[i] : '',
                    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: neonYellow)),
              ),
          ],
        ),
        const SizedBox(height: 28),
        if (reveal)
          Text(
            '내 답: ${myTexts[index] ?? '(안 냄)'}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, color: Colors.white70),
          )
        else ...[
          TextField(
            controller: textController,
            enabled: canType,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => submitByEnter(index),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            decoration: const InputDecoration(hintText: '정답 입력'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: canType ? () => submitText(index) : null,
            child: Text(answered(index) ? '제출함: ${myTexts[index]}' : '제출'),
          ),
        ],
      ],
    );
  }

  Widget scoreList(List<Map<String, dynamic>> players) {
    final sorted = [...players]..sort((a, b) => (b['score'] ?? 0).compareTo(a['score'] ?? 0));
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          const Text('현재 점수', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          for (var i = 0; i < sorted.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(width: 28, child: Text('${i + 1}', style: const TextStyle(color: Colors.white54))),
                  Expanded(
                    child: Text('${sorted[i]['nickname']}${sorted[i]['uid'] == myUid ? ' (나)' : ''}',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, color: sorted[i]['uid'] == myUid ? neonCyan : Colors.white)),
                  ),
                  Text('${sorted[i]['score']}점', style: const TextStyle(color: neonYellow, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget resultView(List<Map<String, dynamic>> players, bool isHost) {
    final sorted = [...players]..sort((a, b) => (b['score'] ?? 0).compareTo(a['score'] ?? 0));
    const medals = ['🥇', '🥈', '🥉'];
    const medalColors = [neonYellow, neonCyan, neonPink];
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Text('🏆', style: TextStyle(fontSize: 64)),
                  neonTitle('최종 순위', 36),
                  const SizedBox(height: 24),
                  Expanded(
                    child: ListView(
                      children: [
                        for (var i = 0; i < sorted.length; i++)
                          Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            decoration: i < 3
                                ? glowBox(medalColors[i], radius: 16)
                                : BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16)),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 44,
                                  child: Text(i < 3 ? medals[i] : '${i + 1}',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(fontSize: i < 3 ? 28 : 20, fontWeight: FontWeight.bold)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text('${sorted[i]['nickname']}${sorted[i]['uid'] == myUid ? ' (나)' : ''}',
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                ),
                                Text('${sorted[i]['score']}점',
                                    style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                        color: i < 3 ? medalColors[i] : Colors.white)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () async {
                        if (isHost) await backToRoom(widget.roomId);
                        if (!mounted) return;
                        context.go('/room/${widget.roomId}');
                      },
                      child: const Text('대기실로 돌아가기'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(onPressed: () => context.go('/home'), child: const Text('방 나가기')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

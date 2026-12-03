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

    return Scaffold(
      appBar: AppBar(
        title: Text('문제 ${index + 1} / $total'),
        automaticallyImplyLeading: false,
        actions: [TextButton(onPressed: leaveGame, child: const Text('나가기'))],
      ),
      body: question == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!reveal && noTimer) ...[
                    Text('제출 $answeredCount / ${players.length}명', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18)),
                    if (isHost)
                      TextButton(onPressed: () => skip(room), child: const Text('넘기기 (정답 공개)')),
                  ] else if (!reveal) ...[
                    LinearProgressIndicator(value: left / seconds, minHeight: 8),
                    const SizedBox(height: 8),
                    Text('${left.ceil()}초', textAlign: TextAlign.center, style: const TextStyle(fontSize: 20)),
                  ] else
                    Text(
                      correct ? '정답! 🎉' : '아쉬워요 😢',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                    ),
                  const SizedBox(height: 24),
                  if (question['type'] == 'jamo')
                    jamoView(question, index, reveal)
                  else
                    choiceView(question, index, reveal, left),
                  if (!reveal && answered(index))
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text('제출 완료! 다른 사람을 기다리는 중...', textAlign: TextAlign.center),
                    ),
                  if (reveal) ...[
                    const SizedBox(height: 16),
                    scoreList(players),
                  ],
                ],
              ),
            ),
    );
  }

  Widget choiceView(Map<String, dynamic> question, int index, bool reveal, double left) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(question['text'] ?? '', textAlign: TextAlign.center, style: const TextStyle(fontSize: 24)),
        const SizedBox(height: 32),
        for (var i = 0; i < (question['choices'] as List).length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(
              height: 56,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: choiceColor(i, myChoices[index], question['answer'], reveal),
                  disabledBackgroundColor: choiceColor(i, myChoices[index], question['answer'], reveal),
                  disabledForegroundColor: Colors.black87,
                ),
                onPressed: reveal || answered(index) || left <= 0 ? null : () => choose(index, i),
                child: Text(question['choices'][i], style: const TextStyle(fontSize: 18)),
              ),
            ),
          ),
      ],
    );
  }

  Widget jamoView(Map<String, dynamic> question, int index, bool reveal) {
    final answer = question['answer'].toString();
    final jamo = shuffledJamo(answer, question['answer'] + question['category']);
    final canType = !reveal && !answered(index);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: Chip(label: Text('카테고리: ${question['category']}'))),
        const SizedBox(height: 16),
        Text(
          jamo.join(' '),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, letterSpacing: 4),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < answer.length; i++)
              Container(
                width: 56,
                height: 56,
                margin: const EdgeInsets.all(4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.amber.shade300,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(reveal ? answer[i] : '', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        const SizedBox(height: 24),
        if (reveal)
          Text(
            '내 답: ${myTexts[index] ?? '(안 냄)'}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18),
          )
        else ...[
          TextField(
            controller: textController,
            enabled: canType,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => submitByEnter(index),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22),
            decoration: const InputDecoration(hintText: '정답 입력', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: canType ? () => submitText(index) : null,
              child: Text(answered(index) ? '제출함: ${myTexts[index]}' : '제출', style: const TextStyle(fontSize: 18)),
            ),
          ),
        ],
      ],
    );
  }

  Color? choiceColor(int i, int? mine, int answer, bool reveal) {
    if (reveal) {
      if (i == answer) return Colors.green.shade300;
      if (i == mine) return Colors.red.shade300;
      return null;
    }
    if (i == mine) return Colors.deepPurple.shade100;
    return null;
  }

  Widget scoreList(List<Map<String, dynamic>> players) {
    final sorted = [...players]..sort((a, b) => (b['score'] ?? 0).compareTo(a['score'] ?? 0));
    return Column(
      children: [
        for (final p in sorted)
          Text('${p['nickname']}  ${p['score']}점${p['uid'] == myUid ? ' (나)' : ''}', style: const TextStyle(fontSize: 16)),
      ],
    );
  }

  Widget resultView(List<Map<String, dynamic>> players, bool isHost) {
    final sorted = [...players]..sort((a, b) => (b['score'] ?? 0).compareTo(a['score'] ?? 0));
    return Scaffold(
      appBar: AppBar(title: const Text('결과'), automaticallyImplyLeading: false),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text('🏆 최종 순위', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            Expanded(
              child: ListView(
                children: [
                  for (var i = 0; i < sorted.length; i++)
                    Card(
                      child: ListTile(
                        leading: Text('${i + 1}등', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        title: Text('${sorted[i]['nickname']}${sorted[i]['uid'] == myUid ? ' (나)' : ''}'),
                        trailing: Text('${sorted[i]['score']}점', style: const TextStyle(fontSize: 18)),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              height: 48,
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
              height: 48,
              child: OutlinedButton(onPressed: () => context.go('/home'), child: const Text('방 나가기')),
            ),
          ],
        ),
      ),
    );
  }
}

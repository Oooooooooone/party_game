import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'server_time.dart';

final db = FirebaseFirestore.instance;

Future<String> getMyNickname() async {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  final doc = await db.collection('users').doc(uid).get();
  return doc.data()?['nickname'] ?? '이름없음';
}

Future<String> makeCode() async {
  final random = Random();
  while (true) {
    final code = (100000 + random.nextInt(900000)).toString();
    final result = await db.collection('rooms').where('code', isEqualTo: code).limit(1).get();
    if (result.docs.isEmpty) return code;
  }
}

Future<void> addMe(String roomId) async {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  final nickname = await getMyNickname();
  await db.collection('rooms').doc(roomId).collection('players').doc(uid).set({
    'nickname': nickname,
    'score': 0,
    'ready': false,
  });
}

Future<String> createRoom() async {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  final code = await makeCode();
  final room = await db.collection('rooms').add({
    'code': code,
    'hostId': uid,
    'gameType': 'quiz',
    'category': '동물',
    'status': 'waiting',
    'createdAt': FieldValue.serverTimestamp(),
  });
  await addMe(room.id);
  return room.id;
}

Future<String?> joinRoom(String code) async {
  final result = await db
      .collection('rooms')
      .where('code', isEqualTo: code)
      .where('status', isEqualTo: 'waiting')
      .limit(1)
      .get();
  if (result.docs.isEmpty) return null;
  final roomId = result.docs.first.id;
  await addMe(roomId);
  return roomId;
}

Future<void> setReady(String roomId, bool ready) async {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  await db.collection('rooms').doc(roomId).collection('players').doc(uid).update({'ready': ready});
}

const questionCount = 5;
const choiceSeconds = 10;
const jamoSeconds = 0;
const revealSeconds = 3;

Timestamp? afterSeconds(int seconds) {
  if (seconds == 0) return null;
  return Timestamp.fromDate(serverNow().add(Duration(seconds: seconds)));
}

int secondsFor(Map<String, dynamic>? q) {
  return q?['type'] == 'jamo' ? jamoSeconds : choiceSeconds;
}

const jamoCategories = ['동물', '과일', '역사 인물', '전체'];

Future<void> setGameType(String roomId, String gameType, String category) async {
  await db.collection('rooms').doc(roomId).update({'gameType': gameType, 'category': category});
}

Future<void> startGame(String roomId) async {
  final roomRef = db.collection('rooms').doc(roomId);
  final room = (await roomRef.get()).data()!;
  final type = room['gameType'] == 'jamo' ? 'jamo' : 'choice';
  final category = room['category'] ?? '전체';

  var query = db.collection('questions').where('type', isEqualTo: type);
  if (type == 'jamo' && category != '전체') {
    query = query.where('category', isEqualTo: category);
  }
  final snap = await query.get();
  final docs = snap.docs.toList()..shuffle();
  final picked = docs.take(questionCount).toList();
  if (picked.isEmpty) throw '문제가 없어요';

  final oldAnswers = await roomRef.collection('answers').get();
  final players = await roomRef.collection('players').get();
  final batch = db.batch();
  for (final a in oldAnswers.docs) {
    batch.delete(a.reference);
  }
  for (final p in players.docs) {
    batch.update(p.reference, {'score': 0, 'ready': false});
  }
  final seconds = secondsFor(picked.first.data());
  batch.update(roomRef, {
    'status': 'playing',
    'questionIds': picked.map((d) => d.id).toList(),
    'currentIndex': 0,
    'phase': 'question',
    'phaseSeconds': seconds,
    'phaseEndAt': afterSeconds(seconds),
  });
  await batch.commit();
}

Future<void> backToRoom(String roomId) async {
  await db.collection('rooms').doc(roomId).update({'status': 'waiting'});
}

Future<void> sendAnswer(String roomId, int index, {int? choice, String? text}) async {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  await db.collection('rooms').doc(roomId).collection('answers').doc('${index}_$uid').set({
    'uid': uid,
    'index': index,
    'choice': choice,
    'text': text,
    'answeredAt': FieldValue.serverTimestamp(),
  });
}

bool isCorrect(Map<String, dynamic> q, Map<String, dynamic> a) {
  if (q['type'] == 'jamo') {
    final mine = (a['text'] ?? '').toString().replaceAll(' ', '');
    return mine == q['answer'].toString().replaceAll(' ', '');
  }
  return a['choice'] == q['answer'];
}

Future<void> gradeQuestion(String roomId, Map<String, dynamic> room) async {
  final roomRef = db.collection('rooms').doc(roomId);
  final index = room['currentIndex'];
  final qid = room['questionIds'][index];
  final q = (await db.collection('questions').doc(qid).get()).data()!;
  final endAt = room['phaseEndAt'] == null ? null : (room['phaseEndAt'] as Timestamp).toDate();
  final answers = await roomRef.collection('answers').where('index', isEqualTo: index).get();

  final batch = db.batch();
  for (final a in answers.docs) {
    final data = a.data();
    if (!isCorrect(q, data)) continue;
    var points = 100;
    final at = data['answeredAt'];
    if (at != null && endAt != null) {
      final left = endAt.difference((at as Timestamp).toDate()).inSeconds;
      if (left > 0) points += left * 10;
    }
    batch.update(roomRef.collection('players').doc(data['uid']), {'score': FieldValue.increment(points)});
  }
  batch.update(roomRef, {'phase': 'reveal', 'phaseEndAt': afterSeconds(revealSeconds)});
  await batch.commit();
}

Future<void> nextQuestion(String roomId, Map<String, dynamic> room) async {
  final roomRef = db.collection('rooms').doc(roomId);
  final index = room['currentIndex'] + 1;
  final ids = room['questionIds'] as List;
  if (index >= ids.length) {
    await roomRef.update({'status': 'finished'});
    return;
  }
  final q = (await db.collection('questions').doc(ids[index]).get()).data();
  final seconds = secondsFor(q);
  await roomRef.update({
    'currentIndex': index,
    'phase': 'question',
    'phaseSeconds': seconds,
    'phaseEndAt': afterSeconds(seconds),
  });
}

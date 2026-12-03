import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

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

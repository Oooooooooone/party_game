import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

int serverOffsetMs = 0;

DateTime serverNow() {
  return DateTime.now().add(Duration(milliseconds: serverOffsetMs));
}

Future<void> syncServerTime() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;
  final doc = FirebaseFirestore.instance.collection('serverTime').doc(user.uid);
  try {
    final before = DateTime.now();
    await doc.set({'now': FieldValue.serverTimestamp()}, SetOptions(merge: true));
    final snap = await doc.get(const GetOptions(source: Source.server));
    final after = DateTime.now();
    final server = snap.data()?['now'];
    if (server is! Timestamp) return;
    final middle = before.millisecondsSinceEpoch + (after.millisecondsSinceEpoch - before.millisecondsSinceEpoch) ~/ 2;
    serverOffsetMs = server.millisecondsSinceEpoch - middle;
    debugPrint('서버시간 차이: ${serverOffsetMs}ms');
  } catch (e) {
    debugPrint('서버시간 계산 실패: $e');
  }
}

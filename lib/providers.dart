import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final authProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

final nicknameProvider = FutureProvider<String?>((ref) async {
  final user = ref.watch(authProvider).value;
  if (user == null) return null;
  try {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get()
        .timeout(const Duration(seconds: 8));
    return doc.data()?['nickname'];
  } catch (e) {
    return null;
  }
});

final roomProvider = StreamProvider.family<Map<String, dynamic>?, String>((ref, roomId) {
  return FirebaseFirestore.instance.collection('rooms').doc(roomId).snapshots().map((doc) => doc.data());
});

final playersProvider = StreamProvider.family<List<Map<String, dynamic>>, String>((ref, roomId) {
  return FirebaseFirestore.instance
      .collection('rooms')
      .doc(roomId)
      .collection('players')
      .snapshots()
      .map((snap) => snap.docs.map((doc) => {...doc.data(), 'uid': doc.id}).toList());
});

final answersProvider = StreamProvider.family<List<Map<String, dynamic>>, String>((ref, roomId) {
  return FirebaseFirestore.instance
      .collection('rooms')
      .doc(roomId)
      .collection('answers')
      .snapshots()
      .map((snap) => snap.docs.map((doc) => doc.data()).toList());
});

final questionProvider = FutureProvider.family<Map<String, dynamic>?, String>((ref, id) async {
  final doc = await FirebaseFirestore.instance.collection('questions').doc(id).get();
  return doc.data();
});

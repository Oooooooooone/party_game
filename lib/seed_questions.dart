import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_options.dart';

final questions = [
  {'text': '대한민국의 수도는?', 'choices': ['부산', '서울', '인천', '대구'], 'answer': 1, 'category': '일반상식'},
  {'text': '태양계에서 가장 큰 행성은?', 'choices': ['지구', '화성', '목성', '토성'], 'answer': 2, 'category': '과학'},
  {'text': '물의 화학식은?', 'choices': ['H2O', 'CO2', 'O2', 'NaCl'], 'answer': 0, 'category': '과학'},
  {'text': '한글을 만든 왕은?', 'choices': ['태조', '세종대왕', '정조', '광개토대왕'], 'answer': 1, 'category': '역사'},
  {'text': '윤년이 아닌 해는 1년이 며칠일까?', 'choices': ['360일', '364일', '365일', '366일'], 'answer': 2, 'category': '일반상식'},
  {'text': '축구 경기에서 한 팀은 몇 명이 뛸까?', 'choices': ['9명', '10명', '11명', '12명'], 'answer': 2, 'category': '스포츠'},
  {'text': '세계에서 가장 넓은 바다는?', 'choices': ['대서양', '인도양', '북극해', '태평양'], 'answer': 3, 'category': '지리'},
  {'text': '무지개는 보통 몇 가지 색일까?', 'choices': ['5가지', '6가지', '7가지', '8가지'], 'answer': 2, 'category': '일반상식'},
  {'text': '일본의 수도는?', 'choices': ['오사카', '교토', '도쿄', '삿포로'], 'answer': 2, 'category': '지리'},
  {'text': '보통 피아노의 건반 수는?', 'choices': ['66개', '76개', '88개', '98개'], 'answer': 2, 'category': '일반상식'},
  {'text': '대한민국의 나라꽃은?', 'choices': ['무궁화', '장미', '벚꽃', '진달래'], 'answer': 0, 'category': '일반상식'},
  {'text': '세계에서 가장 높은 산은?', 'choices': ['K2', '에베레스트산', '한라산', '백두산'], 'answer': 1, 'category': '지리'},
  {'text': '1 + 2 × 3 = ?', 'choices': ['9', '7', '6', '5'], 'answer': 1, 'category': '수학'},
  {'text': '어른 몸의 뼈는 약 몇 개일까?', 'choices': ['106개', '156개', '206개', '256개'], 'answer': 2, 'category': '과학'},
  {'text': '올림픽 오륜기의 고리는 몇 개?', 'choices': ['4개', '5개', '6개', '7개'], 'answer': 1, 'category': '스포츠'},
  {'text': '거북선으로 유명한 장군은?', 'choices': ['이순신', '강감찬', '을지문덕', '김유신'], 'answer': 0, 'category': '역사'},
  {'text': '영어 알파벳은 모두 몇 개?', 'choices': ['24개', '25개', '26개', '27개'], 'answer': 2, 'category': '일반상식'},
  {'text': '정육면체의 면은 몇 개?', 'choices': ['4개', '6개', '8개', '12개'], 'answer': 1, 'category': '수학'},
  {'text': '땅 위에서 가장 빠른 동물은?', 'choices': ['사자', '치타', '말', '타조'], 'answer': 1, 'category': '과학'},
  {'text': '플러터(Flutter)를 만든 회사는?', 'choices': ['애플', '마이크로소프트', '구글', '메타'], 'answer': 2, 'category': 'IT'},
];

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  String message;
  try {
    final batch = FirebaseFirestore.instance.batch();
    for (var i = 0; i < questions.length; i++) {
      final id = 'q${(i + 1).toString().padLeft(2, '0')}';
      batch.set(FirebaseFirestore.instance.collection('questions').doc(id), questions[i]);
    }
    await batch.commit();
    message = '문제 ${questions.length}개 넣기 완료!';
  } catch (e) {
    message = '실패: $e';
  }
  debugPrint(message);

  runApp(MaterialApp(
    home: Scaffold(body: Center(child: Text(message, style: const TextStyle(fontSize: 24)))),
  ));
}

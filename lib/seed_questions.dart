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

final jamoQuestions = [
  {'answer': '사슴', 'category': '동물'},
  {'answer': '호랑이', 'category': '동물'},
  {'answer': '코끼리', 'category': '동물'},
  {'answer': '기린', 'category': '동물'},
  {'answer': '펭귄', 'category': '동물'},
  {'answer': '사자', 'category': '동물'},
  {'answer': '토끼', 'category': '동물'},
  {'answer': '강아지', 'category': '동물'},
  {'answer': '고양이', 'category': '동물'},
  {'answer': '원숭이', 'category': '동물'},
  {'answer': '하마', 'category': '동물'},
  {'answer': '악어', 'category': '동물'},
  {'answer': '거북이', 'category': '동물'},
  {'answer': '다람쥐', 'category': '동물'},
  {'answer': '고래', 'category': '동물'},
  {'answer': '돌고래', 'category': '동물'},
  {'answer': '판다', 'category': '동물'},
  {'answer': '여우', 'category': '동물'},
  {'answer': '늑대', 'category': '동물'},
  {'answer': '낙타', 'category': '동물'},
  {'answer': '사과', 'category': '과일'},
  {'answer': '바나나', 'category': '과일'},
  {'answer': '딸기', 'category': '과일'},
  {'answer': '수박', 'category': '과일'},
  {'answer': '복숭아', 'category': '과일'},
  {'answer': '포도', 'category': '과일'},
  {'answer': '참외', 'category': '과일'},
  {'answer': '망고', 'category': '과일'},
  {'answer': '키위', 'category': '과일'},
  {'answer': '레몬', 'category': '과일'},
  {'answer': '체리', 'category': '과일'},
  {'answer': '자두', 'category': '과일'},
  {'answer': '오렌지', 'category': '과일'},
  {'answer': '파인애플', 'category': '과일'},
  {'answer': '블루베리', 'category': '과일'},
  {'answer': '석류', 'category': '과일'},
  {'answer': '앵두', 'category': '과일'},
  {'answer': '멜론', 'category': '과일'},
  {'answer': '무화과', 'category': '과일'},
  {'answer': '코코넛', 'category': '과일'},
  {'answer': '세종대왕', 'category': '역사 인물'},
  {'answer': '이순신', 'category': '역사 인물'},
  {'answer': '광개토대왕', 'category': '역사 인물'},
  {'answer': '장영실', 'category': '역사 인물'},
  {'answer': '신사임당', 'category': '역사 인물'},
  {'answer': '유관순', 'category': '역사 인물'},
  {'answer': '안중근', 'category': '역사 인물'},
  {'answer': '김구', 'category': '역사 인물'},
  {'answer': '정약용', 'category': '역사 인물'},
  {'answer': '이황', 'category': '역사 인물'},
  {'answer': '이이', 'category': '역사 인물'},
  {'answer': '김유신', 'category': '역사 인물'},
  {'answer': '을지문덕', 'category': '역사 인물'},
  {'answer': '강감찬', 'category': '역사 인물'},
  {'answer': '윤봉길', 'category': '역사 인물'},
  {'answer': '허준', 'category': '역사 인물'},
  {'answer': '김정호', 'category': '역사 인물'},
  {'answer': '정조', 'category': '역사 인물'},
  {'answer': '태조', 'category': '역사 인물'},
  {'answer': '계백', 'category': '역사 인물'},
];

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  String message;
  try {
    final batch = FirebaseFirestore.instance.batch();
    for (var i = 0; i < questions.length; i++) {
      final id = 'q${(i + 1).toString().padLeft(2, '0')}';
      batch.set(FirebaseFirestore.instance.collection('questions').doc(id), {...questions[i], 'type': 'choice'});
    }
    for (var i = 0; i < jamoQuestions.length; i++) {
      final id = 'j${(i + 1).toString().padLeft(2, '0')}';
      batch.set(FirebaseFirestore.instance.collection('questions').doc(id), {...jamoQuestions[i], 'type': 'jamo'});
    }
    await batch.commit();
    message = '문제 ${questions.length + jamoQuestions.length}개 넣기 완료!';
  } catch (e) {
    message = '실패: $e';
  }
  debugPrint(message);

  runApp(MaterialApp(
    home: Scaffold(body: Center(child: Text(message, style: const TextStyle(fontSize: 24)))),
  ));
}

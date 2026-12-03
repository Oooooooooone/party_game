# 와글와글 (party_game)

플러터 수업 프로젝트. 여러 명이 방 코드로 모여 실시간으로 미니게임을 하는 앱.
매주 진행 내용을 교수님께 보고서로 제출함. 개발 기간 3주.

## 3주 범위 (확정, 더 추가하지 않음)
- 익명 로그인, 닉네임 입력
- 방 만들기 / 방 코드로 입장
- 대기실 (참가자 목록, 준비)
- 스피드 퀴즈 (서버시간 타이머, 점수, 결과 화면)
- 웹 배포
- 자모 퀴즈 (5주차에 앞당겨서 만듦)
- 플랫폼: 폰 + 웹
- 시간 남으면: 대기실 채팅 → 방장 이탈 처리 → 캐치마인드(간단 버전)

## 자모 퀴즈 (5주차에 추가하기로 함)
- 정답 단어(예: 사슴)를 자음·모음으로 쪼개서 섞어 보여주고 맞히기. 칸 개수 = 글자 수, 카테고리(동물, 과일 등) 힌트
- 문제에 type 필드: 'choice'(4지선다) / 'jamo'(자모 퀴즈). 자모 문제는 answer에 단어 문자열만 저장, 쪼개기·섞기는 앱에서 계산
- 답은 입력칸에 타이핑하고 "제출" 버튼 또는 엔터로 전송. 엔터는 0.1초 기다렸다가 전송 (웹 한글 조합 문제 때문)
- 단어 퀴즈는 시간 제한 없음(phaseEndAt null). 모두 제출하면 정답 공개, 멈추면 방장이 "넘기기". 점수는 정답 100점 (속도 보너스 없음)
- 채점할 때 띄어쓰기 무시. answers 문서에 choice 대신 text 저장
- 스피드 퀴즈와 단어 퀴즈는 따로. 대기실에서 방장이 게임 종류(rooms.gameType: 'quiz'/'jamo')와 단어 퀴즈 카테고리(rooms.category: 동물/과일/역사 인물/전체)를 고름
- 단어 문제 60개: 동물 20, 과일 20, 역사 인물 20 (seed_questions.dart)

## 주차별 계획
- 1주차: 개발 환경 세팅, Firebase 연결, 익명 로그인, 닉네임 입력
- 2주차: 방 만들기, 방 코드로 입장, 대기실
- 3주차: 스피드 퀴즈, 웹 배포, 시연

## 6주차 할 일 (순서대로)
1. Firestore 보안 규칙 (12월 26일쯤 테스트 모드 막힘, 제일 급함)
   - 남의 점수 수정 막기, 답은 내 uid로만 쓰기, serverTime은 내 문서만 쓰기
2. 웹 배포 (Firebase Hosting). 내가 직접 할 일: 터미널에서 firebase login 하고 브라우저에서 구글 로그인
3. 리허설: 배포 주소로 폰 2대 + 노트북 1대. 웹에서 한글 입력 + 엔터 제출도 같이 확인
4. 5주차 진행 보고서 (docs/, 4주차 보고서와 같은 형식)
5. 시간 남으면: 대기실 채팅 → 방장 이탈 처리 → 캐치마인드(간단 버전)

## 기술 스택
- Flutter
- Firebase Auth (익명 로그인)
- Cloud Firestore (실시간 데이터)
- Firebase Realtime Database (접속 끊김 감지, onDisconnect)
- Riverpod (상태 관리), go_router (화면 이동)
- Firebase Hosting (웹 배포)
- Cloud Functions는 유료라서 안 씀. 점수 계산은 방장 기기에서 처리

## Firestore 구조 초안
- rooms/{roomId}: code, hostId, gameType, category, status, questionIds, phase, currentIndex, phaseSeconds, phaseEndAt
- rooms/{roomId}/players/{uid}: nickname, score, online
- rooms/{roomId}/answers/{문제번호_uid}: uid, index, choice 또는 text, answeredAt
- questions/{questionId}: type, text, choices, answer, category
- serverTime/{uid}: now (서버시간 보정용. 앱 시작 때 serverTimestamp 쓰고 다시 읽어서 serverOffsetMs 계산)

## 설계 포인트
- 타이머는 기기 시계 말고 서버시간(serverTimestamp) 기준
- 답변 문서 ID를 문제번호_uid로 해서 중복 답변 방지
- 보안 규칙으로 남의 점수 수정 막기

## 작업 방식
- 나는 컴퓨터를 잘 못함. 쉽게 설명하고 한국어로 답할 것
- 내가 직접 해야 하는 일(로그인, 브라우저에서 설정, 비밀번호 입력 등)은 시작 전에 미리 알려줄 것
- 코드는 주석 없이, 너무 다듬지 않은 학생 스타일로
- 에러 나면 원인부터 짧게 설명하고 고칠 것
- 범위 밖 기능은 먼저 제안하지 말 것
- 커밋 메시지 형식: "N주차: 작업내용"
- 보고서 파일은 docs/ 폴더에 둠

## 주의할 점 (시연 대비)
- 퀴즈 문제는 2주차에 스크립트로 10~20개 미리 넣어두기
- 방장 이탈 처리는 안 만들 수도 있으니, 시연 때 방장은 노트북 웹으로 하기
- 타이머는 serverTime/{uid} 문서로 구한 serverOffsetMs로 보정하고, serverTimestamp가 null일 땐 계산 건너뛰기 (users 문서에 쓰면 닉네임 읽기와 겹쳐서 따로 둠)
- Firestore 테스트 모드는 30일 뒤 막힘. 시연 전에 보안 규칙 꼭 바꾸기
- 시연 2~3일 전에 배포 주소로 폰 2대 + 노트북 1대로 리허설

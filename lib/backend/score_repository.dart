import 'package:flutter/foundation.dart';

// TODO(Firebase): Firebase 패키지를 추가한 뒤 아래 두 줄의 주석을 푼다.
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';

import 'score_models.dart';

/// 점수·랭킹·닉네임을 Firebase(익명 로그인 + Cloud Firestore)에 저장하고 불러오는 창구.
/// 화면은 이 클래스의 함수만 호출하고 Firestore를 직접 다루지 않는다.
///
/// [Firebase 연결 전 버전]
/// 아래 4개 함수의 본문은 비어 있고(TODO), 연결 전에도 앱이 실행되도록 "오프라인"처럼 동작한다.
/// - init             → 항상 offline (닉네임 등록 화면 없이 메인으로)
/// - registerNickname → 항상 등록 실패 안내
/// - submitScore      → 항상 "점수가 기록되지 않았습니다"
/// - watchRanking     → 빈 목록 + "오프라인" 안내
/// 함수 이름·입력·반환 형식은 백엔드 구현 안내 문서와 같으므로, 본문만 채우면 화면은 수정할 필요가 없다.
///
/// Firestore 구조 (백엔드 구현 안내 문서 기준)
/// - users/{uid}                          nickname, createdAt
/// - users/{uid}/records/{자동 ID}        gameCode, score, createdAt  (모든 플레이 기록)
/// - nicknames/{nickname}                 uid                          (닉네임 중복 방지)
/// - games/{gameCode}/highScores/{uid}    nickname, highScore, updatedAt (게임별 랭킹)
class ScoreRepository {
  ScoreRepository._();

  static final ScoreRepository instance = ScoreRepository._();

  /// 백엔드 안내 문서의 시간 제한 (본문을 채울 때 사용)
  static const Duration initTimeout = Duration(seconds: 8);
  static const Duration saveTimeout = Duration(seconds: 10);

  // TODO(Firebase): 아래 두 줄의 주석을 푼다.
  // FirebaseFirestore get _db => FirebaseFirestore.instance;
  // FirebaseAuth get _auth => FirebaseAuth.instance;

  String? _uid;

  /// 로그인된 유저의 uid. 아직 로그인하지 못했으면 null
  /// (init에서 익명 로그인 후 채운다. 내 기록 화면, 랭킹의 "내 줄" 표시에 쓰인다.)
  String? get uid => _uid;

  /// 내 닉네임. 등록 전이거나 확인하지 못했으면 null
  /// (값을 넣으면 게임 화면·내 기록·설정의 닉네임 표시가 자동으로 바뀐다.)
  final ValueNotifier<String?> nickname = ValueNotifier<String?>(null);

  // ------------------------------------------------------------------ init

  /// 앱 시작 때 한 번 호출된다. (SplashScreen) 예외를 던지지 않는다.
  ///
  /// 반환값에 따라 다음 화면이 정해진다.
  /// - [InitStatus.needsNickname] → 닉네임 등록 화면
  /// - [InitStatus.ready]         → 메인 화면 (nickname.value를 채워 둘 것)
  /// - [InitStatus.offline]       → 메인 화면 (게임만 가능, 다음 실행 때 다시 시도)
  Future<InitStatus> init() async {
    // TODO(Firebase): 아래 순서로 채운다. 전체를 initTimeout(8초)으로 묶고, 실패하면 offline.
    // 1. 로그인된 유저가 없으면 익명 로그인
    //      final user = _auth.currentUser ?? (await _auth.signInAnonymously()).user!;
    //      _uid = user.uid;
    // 2. users/{uid}에서 닉네임을 읽는다.
    //      final snap = await _db.collection('users').doc(_uid).get();
    //      final name = snap.data()?['nickname'] as String?;
    // 3. 닉네임이 없으면 needsNickname, 있으면 nickname.value = name 후 ready
    debugPrint('ScoreRepository.init: Firebase 연결 전이라 오프라인으로 진행');
    return InitStatus.offline;
  }

  // -------------------------------------------------------------- nickname

  /// 닉네임 입력값을 미리 검사한다. 문제가 없으면 null, 있으면 화면에 보여줄 메시지.
  /// (Firebase와 관계없는 화면 쪽 검사라 그대로 둔다. 닉네임이 Firestore 문서 ID로 쓰여 / 등을 막는다.)
  static String? nicknameError(String input) {
    final name = input.trim();
    if (name.length < 2 || name.length > 12) {
      return '닉네임은 2~12자로 입력해 주세요';
    }
    if (name.contains('/')) {
      return '닉네임에 / 는 사용할 수 없어요';
    }
    if (name == '.' || name == '..' || (name.startsWith('__') && name.endsWith('__'))) {
      return '사용할 수 없는 닉네임이에요';
    }
    return null;
  }

  /// 닉네임을 등록한다. (NicknameScreen)
  ///
  /// 던질 예외 → 화면에 표시되는 문구
  /// - [NicknameInvalidException]       형식 오류 (아래에서 이미 처리)
  /// - [NicknameTakenException]         "중복된 닉네임입니다. 다른 닉네임을 입력해 주세요"
  /// - [NicknameRegisterFailedException] 인터넷 문제 등
  Future<void> registerNickname(String input) async {
    final name = input.trim();
    final error = nicknameError(name);
    if (error != null) throw NicknameInvalidException(error);

    // TODO(Firebase): 중복 확인과 등록을 하나의 트랜잭션으로 묶는다. (saveTimeout 10초)
    //   final nameRef = _db.collection('nicknames').doc(name);
    //   final userRef = _db.collection('users').doc(_uid);
    //   트랜잭션 안에서:
    //     final snap = await tx.get(nameRef);
    //     if (snap.exists) → NicknameTakenException
    //     tx.set(nameRef, {'uid': _uid});
    //     tx.set(userRef, {'nickname': name, 'createdAt': FieldValue.serverTimestamp()});
    //   성공하면: nickname.value = name;
    //   그 밖의 실패: NicknameRegisterFailedException
    throw const NicknameRegisterFailedException();
  }

  // ----------------------------------------------------------------- score

  /// 게임이 끝났을 때 점수를 등록한다. (ResultScreen이 화면을 열 때 한 번 호출)
  ///
  /// 반환: [ScoreResult] (이번 점수, 신기록 여부, 내 최고 점수, 현재 순위 — 순위를 못 구하면 null)
  /// 던질 예외: [ScoreSaveFailedException] → "점수가 기록되지 않았습니다"
  Future<ScoreResult> submitScore({
    required String gameCode,
    required int score,
  }) async {
    if (_uid == null || nickname.value == null || score < 0) {
      throw const ScoreSaveFailedException();
    }

    // TODO(Firebase): 1~3을 하나의 트랜잭션으로 묶는다. (saveTimeout 10초, 실패하면 ScoreSaveFailedException)
    //   final recordRef = _db.collection('users').doc(_uid).collection('records').doc();
    //   final highRef = _db.collection('games').doc(gameCode).collection('highScores').doc(_uid);
    //   1. tx.set(recordRef, {'gameCode': gameCode, 'score': score, 'createdAt': FieldValue.serverTimestamp()});
    //   2. 현재 최고점 읽기: final current = (await tx.get(highRef)).data()?['highScore'];
    //   3. 신기록이면(current == null || score > current)
    //      tx.set(highRef, {'nickname': nickname.value, 'highScore': score, 'updatedAt': FieldValue.serverTimestamp()});
    //   4. 저장이 끝나면 랭킹을 조회해 내 순위를 구한다. (실패해도 점수는 저장된 상태 → rank: null)
    throw const ScoreSaveFailedException();
  }

  // --------------------------------------------------------------- ranking

  /// 게임별 랭킹을 실시간으로 받는다. (RankingScreen, MyRecordService)
  /// 데이터가 바뀔 때마다 새 [RankingView]를 흘려보낸다.
  ///
  /// [RankingView] 채우는 법
  /// - rows: 점수 내림차순, 같은 점수면 먼저 달성한 순. 순위는 받은 목록을 차례로 보며 계산 (동점 = 같은 순위)
  /// - RankingRow.isMe: 문서 ID == _uid
  /// - isOffline: 서버와 연결되지 않아 마지막 목록을 보여주는 중이면 true (화면에 "오프라인" 안내)
  /// - fromServer: 서버에서 받은 최신 목록이면 true
  Stream<RankingView> watchRanking(String gameCode, {int size = 50}) {
    // TODO(Firebase): 아래 쿼리를 snapshots(includeMetadataChanges: true)로 구독한다.
    //   _db.collection('games').doc(gameCode).collection('highScores')
    //       .orderBy('highScore', descending: true)
    //       .orderBy('updatedAt')
    //       .limit(size)
    //   (highScore 내림차순 + updatedAt 복합 인덱스가 firestore.indexes.json에 필요)
    //   snapshot.metadata.isFromCache가 true이고 서버 응답이 없으면 isOffline: true
    //   순위 계산: if (previous == null || score != previous) rank++;
    return Stream.value(
      const RankingView(rows: [], isOffline: true, fromServer: false),
    );
  }
}

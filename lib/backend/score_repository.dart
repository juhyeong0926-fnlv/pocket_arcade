import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'score_models.dart';

/// 점수·랭킹·닉네임을 Firebase(익명 로그인 + Cloud Firestore)에 저장하고 불러오는 창구.
/// 화면은 이 클래스의 함수만 호출하고 Firestore를 직접 다루지 않는다.
///
/// Firebase 초기화에 실패했거나 인터넷이 없으면 "오프라인"처럼 동작한다.
/// - init             → offline (닉네임 등록 화면 없이 메인으로, 다음 실행 때 다시 시도)
/// - registerNickname → 등록 실패 안내
/// - submitScore      → "점수가 기록되지 않았습니다"
/// - watchRanking     → 마지막으로 받은 목록(없으면 빈 목록) + "오프라인" 안내
///
/// Firestore 구조 (백엔드 구현 안내 문서 기준)
/// - users/{uid}                          nickname, createdAt
/// - users/{uid}/records/{자동 ID}        gameCode, score, createdAt  (모든 플레이 기록)
/// - nicknames/{nickname}                 uid                          (닉네임 중복 방지)
/// - games/{gameCode}/highScores/{uid}    nickname, highScore, updatedAt (게임별 랭킹)
class ScoreRepository {
  ScoreRepository._();

  static final ScoreRepository instance = ScoreRepository._();

  /// 백엔드 안내 문서의 시간 제한
  static const Duration initTimeout = Duration(seconds: 8);
  static const Duration saveTimeout = Duration(seconds: 10);
  static const Duration rankTimeout = Duration(seconds: 5);

  /// 랭킹 구독 후 이 시간 안에 서버 응답이 없으면 "오프라인"으로 표시한다.
  /// (인터넷이 있어도 첫 목록은 기기 캐시에서 먼저 오기 때문에 바로 오프라인으로 보지 않는다.)
  static const Duration offlineDelay = Duration(seconds: 4);

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  /// main.dart에서 Firebase 초기화에 성공했는지 여부
  bool get _firebaseReady => Firebase.apps.isNotEmpty;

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
  /// - [InitStatus.ready]         → 메인 화면 (nickname.value를 채워 둠)
  /// - [InitStatus.offline]       → 메인 화면 (게임만 가능, 다음 실행 때 다시 시도)
  Future<InitStatus> init() async {
    if (!_firebaseReady) return InitStatus.offline;
    try {
      return await _init().timeout(initTimeout);
    } catch (e) {
      debugPrint('ScoreRepository.init 실패: $e');
      return InitStatus.offline;
    }
  }

  Future<InitStatus> _init() async {
    // 1. 로그인된 유저가 없으면 익명 로그인 (앱을 다시 켜도 같은 uid가 유지된다)
    final user = _auth.currentUser ?? (await _auth.signInAnonymously()).user!;
    _uid = user.uid;

    // 2. users/{uid}에서 닉네임을 읽는다.
    final snap = await _db.collection('users').doc(_uid).get();
    final name = snap.data()?['nickname'] as String?;

    if (name != null) {
      nickname.value = name;
      return InitStatus.ready;
    }
    // 기기 캐시만 보고 "문서 없음"이라고 판단하면 안 된다. (오프라인일 수 있음)
    if (snap.metadata.isFromCache) return InitStatus.offline;

    // 3. 서버에도 닉네임이 없으면 처음 실행
    return InitStatus.needsNickname;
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
  /// - [NicknameInvalidException]       형식 오류
  /// - [NicknameTakenException]         "중복된 닉네임입니다. 다른 닉네임을 입력해 주세요"
  /// - [NicknameRegisterFailedException] 인터넷 문제 등
  Future<void> registerNickname(String input) async {
    final name = input.trim();
    final error = nicknameError(name);
    if (error != null) throw NicknameInvalidException(error);

    final uid = _uid;
    if (!_firebaseReady || uid == null) {
      throw const NicknameRegisterFailedException();
    }

    final nameRef = _db.collection('nicknames').doc(name);
    final userRef = _db.collection('users').doc(uid);

    final bool registered;
    try {
      // 중복 확인과 등록을 하나의 트랜잭션으로 묶어, 같은 닉네임을 동시에 등록해도 한 명만 성공한다.
      registered = await _db.runTransaction<bool>(
        (tx) async {
          final snap = await tx.get(nameRef);
          if (snap.exists) return false;
          tx.set(nameRef, {'uid': uid});
          tx.set(userRef, {
            'nickname': name,
            'createdAt': FieldValue.serverTimestamp(),
          });
          return true;
        },
        timeout: saveTimeout,
      ).timeout(saveTimeout);
    } catch (e) {
      debugPrint('ScoreRepository.registerNickname 실패: $e');
      throw const NicknameRegisterFailedException();
    }

    if (!registered) throw const NicknameTakenException();
    nickname.value = name;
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
    final uid = _uid;
    final name = nickname.value;
    if (!_firebaseReady || uid == null || name == null || score < 0) {
      throw const ScoreSaveFailedException();
    }

    final scores = _db.collection('games').doc(gameCode).collection('highScores');
    final highRef = scores.doc(uid);
    final recordRef = _db.collection('users').doc(uid).collection('records').doc();

    final ({bool isNew, int highScore}) saved;
    try {
      // 기록 저장과 최고점 갱신을 하나의 트랜잭션으로 묶어 둘이 어긋나지 않게 한다.
      // (트랜잭션은 읽기를 먼저 모두 한 뒤에 쓴다.)
      saved = await _db.runTransaction<({bool isNew, int highScore})>(
        (tx) async {
          final snap = await tx.get(highRef);
          final current = (snap.data()?['highScore'] as num?)?.toInt();
          final isNew = current == null || score > current;

          tx.set(recordRef, {
            'gameCode': gameCode,
            'score': score,
            'createdAt': FieldValue.serverTimestamp(),
          });
          if (isNew) {
            tx.set(highRef, {
              'nickname': name,
              'highScore': score,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
          return (isNew: isNew, highScore: isNew ? score : current);
        },
        timeout: saveTimeout,
      ).timeout(saveTimeout);
    } catch (e) {
      debugPrint('ScoreRepository.submitScore 실패: $e');
      throw const ScoreSaveFailedException();
    }

    // 여기까지 오면 점수는 저장된 상태. 순위 조회에 실패해도 rank만 비운다.
    final rank = await _rankOf(scores, saved.highScore);
    return ScoreResult(
      score: score,
      isNewRecord: saved.isNew,
      highScore: saved.highScore,
      rank: rank,
    );
  }

  /// 나보다 최고 점수가 높은 서로 다른 점수의 개수 + 1 = 내 순위 (동점은 같은 순위)
  Future<int?> _rankOf(
    CollectionReference<Map<String, dynamic>> scores,
    int highScore,
  ) async {
    try {
      final better = await scores
          .where('highScore', isGreaterThan: highScore)
          .get()
          .timeout(rankTimeout);
      final distinct = better.docs.map((d) => d.data()['highScore']).toSet();
      return distinct.length + 1;
    } catch (e) {
      debugPrint('ScoreRepository 순위 조회 실패: $e');
      return null;
    }
  }

  // --------------------------------------------------------------- ranking

  /// 게임별 랭킹을 실시간으로 받는다. (RankingScreen, MyRecordService)
  /// 데이터가 바뀔 때마다 새 [RankingView]를 흘려보낸다. 오류를 흘려보내지 않는다.
  ///
  /// - rows: 점수 내림차순, 같은 점수면 먼저 달성한 순. 동점은 같은 순위
  /// - isOffline: 서버와 연결되지 않아 마지막 목록을 보여주는 중이면 true (화면에 "오프라인" 안내)
  /// - fromServer: 서버에서 받은 최신 목록이면 true
  Stream<RankingView> watchRanking(String gameCode, {int size = 50}) {
    if (!_firebaseReady) {
      return Stream.value(
        const RankingView(rows: [], isOffline: true, fromServer: false),
      );
    }

    final query = _db
        .collection('games')
        .doc(gameCode)
        .collection('highScores')
        .orderBy('highScore', descending: true)
        .orderBy('updatedAt')
        .limit(size.clamp(1, 100));

    late final StreamController<RankingView> controller;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? sub;
    Timer? offlineTimer;
    var hadServerData = false;
    var lastRows = const <RankingRow>[];

    void emit({required bool isOffline, required bool fromServer}) {
      if (controller.isClosed) return;
      controller.add(RankingView(
        rows: lastRows,
        isOffline: isOffline,
        fromServer: fromServer,
      ));
    }

    controller = StreamController<RankingView>(
      onListen: () {
        // 정해진 시간 안에 서버 목록이 오지 않으면 오프라인으로 표시
        offlineTimer = Timer(offlineDelay, () {
          if (!hadServerData) emit(isOffline: true, fromServer: false);
        });

        sub = query.snapshots(includeMetadataChanges: true).listen(
          (snapshot) {
            lastRows = _toRows(snapshot.docs);
            if (!snapshot.metadata.isFromCache) {
              hadServerData = true;
              offlineTimer?.cancel();
              emit(isOffline: false, fromServer: true);
            } else if (hadServerData) {
              // 서버 목록을 받은 뒤에 연결이 끊김
              emit(isOffline: true, fromServer: false);
            } else {
              // 첫 캐시 목록. 서버 응답을 기다리는 중이라 아직 오프라인으로 보지 않는다.
              emit(isOffline: false, fromServer: false);
            }
          },
          onError: (Object e) {
            debugPrint('ScoreRepository.watchRanking 실패: $e');
            offlineTimer?.cancel();
            emit(isOffline: true, fromServer: false);
          },
        );
      },
      onCancel: () async {
        offlineTimer?.cancel();
        await sub?.cancel();
      },
    );
    return controller.stream;
  }

  List<RankingRow> _toRows(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    final rows = <RankingRow>[];
    var rank = 0;
    int? previous;
    for (final doc in docs) {
      final data = doc.data();
      final score = (data['highScore'] as num?)?.toInt();
      if (score == null) continue;
      if (previous == null || score != previous) rank++;
      previous = score;
      rows.add(RankingRow(
        rank: rank,
        uid: doc.id,
        nickname: data['nickname'] as String? ?? '-',
        score: score,
        isMe: doc.id == _uid,
      ));
    }
    return rows;
  }
}

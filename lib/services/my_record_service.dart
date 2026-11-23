import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../backend/score_repository.dart';
import '../data/game_catalog.dart';
import '../models/game_record.dart';

/// 내 기록 화면에 필요한 게임별 개인 기록(최고 점수, 플레이 횟수, 순위)을 읽어 온다.
///
/// 백엔드 구현 안내 문서에는 "내 기록" 전용 함수가 없어서 UI 쪽에서 추가한 부분이다.
/// 로그인 전이거나 인터넷이 없으면 읽지 못한 값을 비워서(-) 돌려준다.
class MyRecordService {
  MyRecordService._();

  static final MyRecordService instance = MyRecordService._();

  static const Duration _timeout = Duration(seconds: 8);

  /// 모든 게임의 내 기록을 읽는다. 읽지 못한 값은 null/0으로 채우며 예외를 던지지 않는다.
  Future<List<GameRecord>> load() {
    final uid = ScoreRepository.instance.uid;
    return Future.wait(
      GameCatalog.games.map((game) => _loadOne(game.gameCode, uid)),
    );
  }

  Future<GameRecord> _loadOne(String gameCode, String? uid) async {
    int? bestScore;
    int? rank;
    var plays = 0;

    if (uid != null) {
      final db = FirebaseFirestore.instance;

      // 1. 순위·최고 점수: 랭킹(상위 100명)의 내 줄
      try {
        final view = await ScoreRepository.instance
            .watchRanking(gameCode, size: 100)
            .firstWhere((v) => v.fromServer || v.isOffline)
            .timeout(_timeout);
        bestScore = view.me?.score;
        rank = view.me?.rank;
      } catch (e) {
        debugPrint('MyRecordService 랭킹 읽기 실패($gameCode): $e');
      }

      // 2. 순위권 밖이면 최고 점수만: games/{gameCode}/highScores/{uid}
      if (bestScore == null) {
        try {
          final snap = await db
              .collection('games')
              .doc(gameCode)
              .collection('highScores')
              .doc(uid)
              .get()
              .timeout(_timeout);
          bestScore = (snap.data()?['highScore'] as num?)?.toInt();
        } catch (e) {
          debugPrint('MyRecordService 최고 점수 읽기 실패($gameCode): $e');
        }
      }

      // 3. 플레이 횟수: users/{uid}/records 중 이 게임의 기록 수
      try {
        final count = await db
            .collection('users')
            .doc(uid)
            .collection('records')
            .where('gameCode', isEqualTo: gameCode)
            .count()
            .get()
            .timeout(_timeout);
        plays = count.count ?? 0;
      } catch (e) {
        debugPrint('MyRecordService 플레이 횟수 읽기 실패($gameCode): $e');
      }
    }

    return GameRecord(
      gameCode: gameCode,
      bestScore: bestScore,
      plays: plays,
      rank: rank,
    );
  }
}

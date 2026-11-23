// TODO(Firebase): Firebase 패키지를 추가한 뒤 주석을 푼다. (플레이 횟수 세기에 사용)
// import 'package:cloud_firestore/cloud_firestore.dart';

import '../backend/score_repository.dart';
import '../data/game_catalog.dart';
import '../models/game_record.dart';

/// 내 기록 화면에 필요한 게임별 개인 기록(최고 점수, 플레이 횟수, 순위)을 읽어 온다.
///
/// 백엔드 구현 안내 문서에는 "내 기록" 전용 함수가 없어서 UI 쪽에서 추가한 부분이다.
/// [Firebase 연결 전 버전] 모든 값을 비워서(-) 돌려준다.
class MyRecordService {
  MyRecordService._();

  static final MyRecordService instance = MyRecordService._();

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
    const plays = 0;

    // TODO(Firebase): uid가 있으면 아래 값을 채운다. (각각 실패해도 다른 값은 표시되도록 따로 try)
    // 1. 순위·최고 점수: 랭킹의 내 줄
    //      final view = await ScoreRepository.instance.watchRanking(gameCode, size: 100)
    //          .firstWhere((v) => v.fromServer || v.isOffline);
    //      bestScore = view.me?.score;  rank = view.me?.rank;
    // 2. 순위권 밖이면 최고 점수만: games/{gameCode}/highScores/{uid} 문서의 highScore
    // 3. 플레이 횟수: users/{uid}/records 에서 gameCode가 같은 문서 수
    //      .where('gameCode', isEqualTo: gameCode).count().get() → plays (const를 var로 바꾸기)

    return GameRecord(
      gameCode: gameCode,
      bestScore: bestScore,
      plays: plays,
      rank: rank,
    );
  }
}

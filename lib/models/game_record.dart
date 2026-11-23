/// 내 기록 화면에서 게임별로 보여주는 개인 기록.
/// 아직 플레이하지 않았거나 확인하지 못한 값은 null이다.
class GameRecord {
  const GameRecord({
    required this.gameCode,
    required this.bestScore,
    required this.plays,
    required this.rank,
  });

  final String gameCode;

  /// 내 최고 점수 (기록이 없으면 null)
  final int? bestScore;

  /// 플레이 횟수 (records 문서 수)
  final int plays;

  /// 랭킹 순위 (기록이 없거나 순위권 밖이면 null)
  final int? rank;
}

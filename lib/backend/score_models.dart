/// 백엔드(Firestore)와 주고받는 데이터 모양과 예외를 모아 둔 파일.
/// 백엔드 구현 안내 문서의 ScoreResult, RankingRow, RankingView에 해당한다.

/// 앱을 켰을 때 [ScoreRepository.init]의 결과.
enum InitStatus {
  /// 로그인과 닉네임 확인까지 끝남
  ready,

  /// 처음 실행(닉네임이 아직 없음) → 닉네임 등록 화면을 보여줌
  needsNickname,

  /// 인터넷이 없거나 응답이 늦어 확인하지 못함 → 게임만 할 수 있음, 다음 실행 때 다시 시도
  offline,
}

/// 점수 등록([ScoreRepository.submitScore])의 결과.
class ScoreResult {
  const ScoreResult({
    required this.score,
    required this.isNewRecord,
    required this.highScore,
    required this.rank,
  });

  /// 이번에 등록한 점수
  final int score;

  /// 내 최고 점수를 갱신했는지 여부
  final bool isNewRecord;

  /// 등록 후 내 최고 점수
  final int highScore;

  /// 현재 순위. 순위 조회에 실패했거나 순위권 밖이면 null
  final int? rank;
}

/// 랭킹 목록의 한 줄.
class RankingRow {
  const RankingRow({
    required this.rank,
    required this.uid,
    required this.nickname,
    required this.score,
    required this.isMe,
  });

  final int rank;
  final String uid;
  final String nickname;
  final int score;

  /// 내 기록인지 여부 (목록에서 강조 표시)
  final bool isMe;
}

/// 랭킹 화면에 한 번에 전달되는 묶음.
class RankingView {
  const RankingView({
    required this.rows,
    required this.isOffline,
    required this.fromServer,
  });

  final List<RankingRow> rows;

  /// 서버와 연결되지 않아 마지막으로 받은 목록을 보여주는 중인지 여부
  final bool isOffline;

  /// 서버에서 받은 최신 목록인지 여부
  final bool fromServer;

  /// 목록 안에 있는 내 줄. 목록에 없으면 null
  RankingRow? get me {
    for (final row in rows) {
      if (row.isMe) return row;
    }
    return null;
  }
}

/// 화면에 그대로 보여줄 수 있는 메시지를 가진 예외들.
abstract class ScoreException implements Exception {
  const ScoreException(this.message);

  final String message;

  @override
  String toString() => message;
}

class NicknameTakenException extends ScoreException {
  const NicknameTakenException() : super('중복된 닉네임입니다. 다른 닉네임을 입력해 주세요');
}

class NicknameInvalidException extends ScoreException {
  const NicknameInvalidException(super.message);
}

class NicknameRegisterFailedException extends ScoreException {
  const NicknameRegisterFailedException()
      : super('닉네임을 등록하지 못했어요. 인터넷 연결을 확인해 주세요');
}

class ScoreSaveFailedException extends ScoreException {
  const ScoreSaveFailedException() : super('점수가 기록되지 않았습니다');
}

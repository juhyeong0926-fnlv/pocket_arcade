import 'dart:convert';

/// Unity가 게임 종료 때 보내는 점수 메시지 1개.
class UnityScoreMessage {
  const UnityScoreMessage({required this.gameCode, required this.score});

  final String gameCode;
  final int score;
}

/// Unity ↔ Flutter 메시지를 해석하는 곳.
///
/// Unity는 게임이 끝나면 아래 JSON 문자열을 한 번 보낸다. (uid는 Flutter에서 처리)
///   { "gameCode": "SHOOTER", "score": 1500 }
/// score는 0 이상의 정수이며, 형식이 맞지 않는 메시지는 null로 무시한다.
class UnityScoreBridge {
  UnityScoreBridge._();

  static UnityScoreMessage? parse(String message) {
    try {
      final decoded = jsonDecode(message);
      if (decoded is! Map) return null;

      final gameCode = decoded['gameCode'];
      final score = decoded['score'];
      if (gameCode is! String || gameCode.isEmpty) return null;
      if (score is! int || score < 0) return null;

      return UnityScoreMessage(gameCode: gameCode, score: score);
    } catch (_) {
      return null;
    }
  }
}

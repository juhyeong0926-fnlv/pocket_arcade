import 'package:flutter_test/flutter_test.dart';

// 프로젝트 이름(package:...)과 상관없이 동작하도록 상대 경로로 불러온다.
// ignore: avoid_relative_lib_imports
import '../lib/backend/unity_score_bridge.dart';

// Flutter가 처음 만들어 주는 카운터 테스트(MyApp)는 이 앱에 맞지 않아 이 파일로 바꾼다.
void main() {
  test('Unity 점수 메시지를 해석한다', () {
    final msg = UnityScoreBridge.parse('{"gameCode":"IDLE","score":1500}');
    expect(msg?.gameCode, 'IDLE');
    expect(msg?.score, 1500);
  });

  test('형식이 틀린 메시지는 무시한다', () {
    expect(UnityScoreBridge.parse('scene_loaded'), isNull);
    expect(UnityScoreBridge.parse('{"gameCode":"IDLE","score":-1}'), isNull);
  });
}

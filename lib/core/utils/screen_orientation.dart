import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../models/game_orientation.dart';

/// 화면 방향과 상단·하단 시스템 바를 바꾸는 곳.
///
/// - 앱 화면(게임 목록, 랭킹, 내 기록, 설정): 항상 세로 [useAppOrientation]
/// - 게임 실행 화면: 게임별로 정한 방향 [useGameOrientation]
///
/// 안드로이드 기준. (MainActivity의 android:configChanges에 orientation|screenSize가 있어서
/// 방향이 바뀌어도 화면(Activity)이 새로 만들어지지 않는다. Unity는 Activity가 새로 만들어지면 앱 전체를 종료하므로 꼭 필요하다.)
class ScreenOrientation {
  ScreenOrientation._();

  static const _channel = MethodChannel('pocket_arcade/orientation');
  static int _revision = 0;

  static Future<void> _setUnityGameActive(bool active) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('setUnityGameActive', {'active': active});
    } on MissingPluginException {
      debugPrint('Android orientation guard is missing. Fully rebuild the app.');
    }
  }

  /// 앱 화면 방향: 세로 고정 + 상태바·내비게이션바 표시
  static Future<void> useAppOrientation() async {
    final revision = ++_revision;
    // Block Unity's delayed requests before asking Android for portrait.
    await _setUnityGameActive(false);
    if (revision != _revision) return;
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    if (revision != _revision) return;
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  /// 게임 화면 방향: 게임에 정해 둔 방향 + 시스템 바를 숨긴 전체 화면
  /// (숨긴 바는 화면 끝을 쓸어내리면 잠깐 나타난다.)
  static Future<void> useGameOrientation(GameOrientation orientation) async {
    final revision = ++_revision;
    await _setUnityGameActive(true);
    if (revision != _revision) return;
    await SystemChrome.setPreferredOrientations(_toDevice(orientation));
    if (revision != _revision) return;
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  static List<DeviceOrientation> _toDevice(GameOrientation orientation) {
    switch (orientation) {
      case GameOrientation.portrait:
        return const [DeviceOrientation.portraitUp];
      case GameOrientation.landscape:
        return const [
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ];
    }
  }
}

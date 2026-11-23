import 'package:flutter/material.dart';
import 'package:flutter_embed_unity/flutter_embed_unity.dart';

import '../models/game_info.dart';

/// android/unityLibrary에 들어 있는 Unity 게임을 화면에 보여주는 위젯 (flutter_embed_unity 사용).
///
/// - Unity는 앱 안에 하나만 있고, 한 번에 한 화면에만 그려진다.
/// - 처음 표시될 때 Unity가 켜지며(몇 초 걸릴 수 있음) Unity 프로젝트의 첫 번째 씬이 열린다.
/// - 이 위젯이 화면에서 사라지면 Unity는 자동으로 일시정지되고, 다시 표시되면 이어서 진행된다.
///   (Unity는 앱을 끄기 전까지 종료되지 않으므로 게임을 다시 열면 이전 상태에서 이어진다.)
/// - Unity가 보낸 메시지(SendToFlutter.Send)는 [onMessage]로 전달된다.
class UnityGameView extends StatefulWidget {
  const UnityGameView({super.key, required this.game, required this.onMessage});

  final GameInfo game;
  final ValueChanged<String> onMessage;

  /// 게임 화면을 열 때 Unity의 [loaderObject](GameLoader.cs)에 gameCode를 보내 그 게임 씬을 열게 할지 여부.
  /// - 최종 통합: 하나의 Unity에 4개 게임 씬 + 첫 씬 Bootstrap → 카드마다 자기 게임 씬이 열림
  /// - 각자 테스트: Unity에 GameLoader.cs가 없거나 그 씬이 빌드에 없으면 Unity가 무시하므로 첫 씬(자기 게임)이 그대로 열림
  static const bool useSceneLoader = true;

  /// 씬을 바꿔 주는 Unity 쪽 오브젝트 이름과 함수 이름 (Unity 담당과 맞출 값)
  static const String loaderObject = 'GameLoader';
  static const String loaderMethod = 'LoadGame';

  /// 뒤로가기 키를 받는 Unity 쪽 오브젝트 이름과 함수 이름
  /// (Unity의 Common/Scripts/FlutterBackButton.cs가 이 이름으로 자동 생성된다)
  static const String backButtonObject = 'FlutterBackButton';
  static const String backButtonMethod = 'OnBackPressed';

  /// 휴대폰 뒤로가기가 눌렸다고 Unity에 알린다.
  /// Flutter 앱 안에서는 뒤로가기 키를 Flutter가 먼저 받아서 Unity의 Escape 입력이 생기지 않으므로 직접 전달한다.
  static void sendBackPressed() {
    sendToUnity(backButtonObject, backButtonMethod, '');
  }

  /// Unity 게임 안의 "나가기" 버튼을 눌렀을 때 Unity가 보내는 메시지
  /// (Unity의 Common/Scripts/FlutterExitButton.cs가 보낸다)
  static const String exitGameMessage = 'exit_game';

  /// Unity가 처음 켜져 첫 씬을 다 불러왔을 때 보내는 메시지 (Unity의 Common/Scripts/GameLoader.cs가 보낸다)
  static const String sceneLoadedMessage = 'scene_loaded';

  @override
  State<UnityGameView> createState() => _UnityGameViewState();
}

class _UnityGameViewState extends State<UnityGameView> {
  @override
  void initState() {
    super.initState();
    // Unity가 이미 켜져 있는 경우(두 번째로 게임을 열 때)에는 바로 전달된다.
    // 처음 켜질 때는 씬이 아직 없어 전달되지 않으므로, 아래 scene_loaded 메시지를 받은 뒤 다시 보낸다.
    _requestGameScene();
  }

  void _requestGameScene() {
    if (!UnityGameView.useSceneLoader) return;
    sendToUnity(
      UnityGameView.loaderObject,
      UnityGameView.loaderMethod,
      widget.game.gameCode,
    );
  }

  void _handleMessage(String message) {
    if (message == UnityGameView.sceneLoadedMessage) _requestGameScene();
    widget.onMessage(message);
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: EmbedUnity(onMessageFromUnity: _handleMessage),
    );
  }
}

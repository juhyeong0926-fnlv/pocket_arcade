import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../backend/unity_score_bridge.dart';
import '../../core/utils/screen_orientation.dart';
import '../../models/game_info.dart';
import '../../models/game_orientation.dart';
import '../../services/unity_score_file_reader.dart';
import '../../widgets/unity_game_view.dart';
import '../../widgets/unity_view_placeholder.dart';
import 'result_screen.dart';

/// 게임 실행 화면. 전체 화면을 Unity 뷰가 차지한다.
/// - unityLibrary에 들어 있는 게임([GameInfo.inUnityBuild])은 실제 Unity 화면, 아직 없는 게임은 임시 화면을 보여준다.
/// - 화면이 열리면 게임별 방향([GameInfo.orientation])으로 바꾸고, 나갈 때 앱 화면 방향(세로)으로 되돌린다.
/// 일시정지·음량·진동은 Unity 게임 안에서 처리하므로 Flutter 쪽에는 버튼을 두지 않는다.
/// - 휴대폰 뒤로가기:
///   · [GameInfo.unityHandlesBack]가 true인 게임 → Unity로 전달해 게임이 처리 (게임 안의 옵션 창 등)
///     이때 게임을 나가려면 화면 위쪽의 "나가기" 버튼을 누른다.
///   · 그 밖의 게임 → "게임을 나갈까요?" 확인창
/// - 점수 파일을 쓰는 게임([GameInfo.scoreFile])은 나갈 때 그 파일의 점수로 결과 화면에 간다.
/// - 게임 안의 "나가기" 버튼을 누르면 Unity가 exit_game 메시지를 보내고, 위쪽 "나가기" 버튼과 같은 흐름을 탄다.
/// - Unity가 게임 종료 때 보내는 점수 메시지를 받으면([_onUnityMessage]) 결과 화면으로 이동하고,
///   결과 화면이 그 점수를 등록한다.
class GamePlayScreen extends StatefulWidget {
  const GamePlayScreen({super.key, required this.game});

  final GameInfo game;

  @override
  State<GamePlayScreen> createState() => _GamePlayScreenState();
}

class _GamePlayScreenState extends State<GamePlayScreen> {
  /// 결과 화면으로 이미 넘어갔는지 (메시지가 두 번 와도 한 번만 이동)
  bool _finished = false;

  /// Unity가 켜진 뒤 방향을 한 번 더 맞추는 타이머 (아래 initState 설명)
  Timer? _reapplyTimer;

  @override
  void initState() {
    super.initState();
    // 게임 화면이 열리면 이 게임의 방향(세로/가로)으로 바꾼다.
    ScreenOrientation.useGameOrientation(widget.game.orientation);

    // Unity는 처음 켜질 때 Unity 프로젝트의 Player Settings(Default Orientation)대로 방향을 바꿀 수 있다.
    // 그래서 Unity가 켜질 시간이 지난 뒤 이 게임의 방향을 한 번 더 적용한다.
    // (Unity 쪽 Default Orientation을 Auto Rotation으로 두면 이 과정 없이도 Flutter 설정을 따른다.)
    if (widget.game.inUnityBuild) {
      _reapplyTimer = Timer(const Duration(seconds: 3), () {
        if (mounted && !_finished) {
          ScreenOrientation.useGameOrientation(widget.game.orientation);
        }
      });
    }
  }

  @override
  void dispose() {
    _reapplyTimer?.cancel();
    // 어떤 방법으로 나가더라도 앱 화면은 다시 세로가 되도록 한 번 더 되돌린다.
    ScreenOrientation.useAppOrientation();
    super.dispose();
  }

  /// 뒤로가기 키를 눌렀을 때
  void _onBackPressed() {
    if (_finished) return;
    if (widget.game.inUnityBuild && widget.game.unityHandlesBack) {
      // 앱이 가로채지 않고 Unity 게임에 넘겨준다. (Unity의 Escape 입력과 같은 동작)
      UnityGameView.sendBackPressed();
    } else {
      _confirmExit();
    }
  }

  /// "게임을 나갈까요?" 확인창. 나가기를 고르면 게임을 끝낸다.
  Future<void> _confirmExit() async {
    final scoreFile = widget.game.scoreFile;
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('게임을 나갈까요?'),
        content: Text(
          scoreFile != null
              ? '지금까지의 ${widget.game.scoreLabel}이 점수로 기록돼요.'
              : '나가면 진행 중인 점수는 기록되지 않아요.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('계속하기'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('나가기'),
          ),
        ],
      ),
    );
    if (leave != true || !mounted || _finished) return;

    if (scoreFile == null) {
      // 화면이 닫히는 애니메이션 전에 먼저 세로로 되돌린다.
      ScreenOrientation.useAppOrientation();
      Navigator.of(context).pop();
      return;
    }

    // Unity가 저장한 점수 파일(예: GoldProduction.json)을 읽어 결과 화면으로 간다.
    _finished = true;
    final score = await UnityScoreFileReader.read(scoreFile);
    if (!mounted) return;
    if (score == null) {
      ScreenOrientation.useAppOrientation();
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('점수 파일을 찾지 못해 기록하지 않았어요')),
      );
      return;
    }
    _goToResult(score);
  }

  /// 결과 화면으로 이동 (결과 화면은 세로)
  void _goToResult(int score) {
    _finished = true;
    ScreenOrientation.useAppOrientation();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(game: widget.game, score: score),
      ),
    );
  }

  /// Unity가 보내는 메시지를 받는 곳. 형식: { "gameCode": "SHOOTER", "score": 1500 }
  /// 형식이 맞지 않거나 다른 게임의 gameCode면 무시한다.
  ///
  /// Unity 쪽에서는 게임이 끝날 때 SendToFlutter.Send("{\"gameCode\":\"IDLE\",\"score\":1500}") 처럼 보낸다.
  void _onUnityMessage(String message) {
    if (_finished) return;

    // Unity가 첫 씬을 다 불러왔다는 메시지면 방향을 다시 맞춘다. (위 initState 설명)
    if (message == UnityGameView.sceneLoadedMessage) {
      ScreenOrientation.useGameOrientation(widget.game.orientation);
      return;
    }

    // Unity 게임 안의 "나가기"(슬라임 키우기 옵션 창의 나가기 등)를 눌렀으면
    // Flutter 화면 위쪽 "나가기" 버튼과 똑같이 확인창 → 점수 파일 읽기 → 결과 화면.
    if (message == UnityGameView.exitGameMessage) {
      _confirmExit();
      return;
    }

    final parsed = UnityScoreBridge.parse(message);
    if (parsed == null || parsed.gameCode != widget.game.gameCode) return;

    _goToResult(parsed.score);
  }

  /// 게임 화면 영역.
  ///
  /// Unity가 실행 중에 화면 방향이 바뀌면(세로 → 가로) Unity 화면이 깨질 수 있다.
  /// (일부만 그려지고 나머지가 검게/노랗게 남는 문제. Unity 쪽에도 같은 종류의 알려진 문제가 있다.)
  /// 그래서 화면이 게임 방향으로 다 돌아간 뒤에 Unity 화면을 만든다. 그 전에는 검은 로딩 화면.
  /// 나갈 때 세로로 바뀌기 시작하면 다시 로딩 화면이 되어 Unity가 세로 크기로 바뀌지 않게 한다.
  Widget _buildGameView(BuildContext context) {
    if (!widget.game.inUnityBuild) {
      return UnityViewPlaceholder(game: widget.game);
    }

    final wantLandscape = widget.game.orientation == GameOrientation.landscape;
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    if (wantLandscape != isLandscape || _finished) {
      return const ColoredBox(
        color: Colors.black,
        child: Center(child: CircularProgressIndicator(color: Colors.white70)),
      );
    }
    return UnityGameView(game: widget.game, onMessage: _onUnityMessage);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBackPressed();
      },
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(child: _buildGameView(context)),
            // 뒤로가기를 Unity에 넘겨주는 게임은 이 버튼으로 게임을 나간다.
            if (widget.game.inUnityBuild && widget.game.unityHandlesBack)
              SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _ExitButton(onPressed: _confirmExit),
                  ),
                ),
              ),
            // 개발 중 Unity 점수 메시지를 흉내 내어 결과 화면을 확인하는 임시 버튼 (릴리스 빌드에서는 숨김).
            // 실제 Unity 게임이 열리는 경우(inUnityBuild)와 점수 파일을 쓰는 게임은 실제 점수로 결과가 나오므로
            // 표시하지 않는다. (임의 점수가 실제 플레이로는 갱신할 수 없는 최고 점수로 남는 것을 막기 위함)
            if (kDebugMode && !widget.game.inUnityBuild && widget.game.scoreFile == null)
              SafeArea(
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: FilledButton(
                      onPressed: () => _onUnityMessage(
                        jsonEncode({
                          'gameCode': widget.game.gameCode,
                          // 개발용: 매번 다른 점수(0~29999)를 보낸다.
                          'score': Random().nextInt(30000),
                        }),
                      ),
                      child: const Text('(개발용) 게임 종료'),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 게임 화면 위쪽의 작은 "나가기" 버튼 (게임 화면을 가리지 않도록 반투명)
class _ExitButton extends StatelessWidget {
  const _ExitButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.35),
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onPressed,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.close_rounded, size: 18, color: Colors.white),
              SizedBox(width: 4),
              Text(
                '나가기',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

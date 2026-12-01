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
  static _GamePlayScreenState? _orientationOwner;

  Future<void> _applyGameOrientation() async {
    if (_finished || _closing || !identical(_orientationOwner, this)) return;
    await ScreenOrientation.useGameOrientation(widget.game.orientation);
  }

  Future<void> _restoreAppOrientation() async {
    // A disposed/replaced route must not turn a newer game back to portrait.
    if (!identical(_orientationOwner, this)) return;
    _orientationOwner = null;
    await ScreenOrientation.useAppOrientation();
  }

  Future<void> _onUnitySceneReady() async {
    _reapplyTimer?.cancel();
    await _applyGameOrientation();
  }

  /// 결과 화면으로 이미 넘어갔는지 (메시지가 두 번 와도 한 번만 이동)
  bool _finished = false;
  bool _closing = false;

  /// Unity가 켜진 뒤 방향을 한 번 더 맞추는 타이머 (아래 initState 설명)
  Timer? _reapplyTimer;

  // 방향 전환은 처음에만 기다린다. Unity가 화면을 다시 돌려도 뷰를 제거하지 않는다.
  bool _unityViewReady = false;

  @override
  void initState() {
    super.initState();
    // 게임 화면이 열리면 이 게임의 방향(세로/가로)으로 바꾼다.
    _orientationOwner = this;
    _applyGameOrientation();

    // Unity는 처음 켜질 때 Unity 프로젝트의 Player Settings(Default Orientation)대로 방향을 바꿀 수 있다.
    // 초기화가 지연되어도 실행 요청을 보낼 수 있도록 3초 뒤 뷰 생성을 허용한다.
    // 실제 씬 로딩 완료 시점에는 _onUnitySceneReady에서 방향을 다시 적용한다.
    if (widget.game.inUnityBuild) {
      _reapplyTimer = Timer(const Duration(seconds: 3), () {
        if (mounted && !_finished && !_closing) {
          _applyGameOrientation();
          // 방향 전환이 지연되거나 적용되지 않아도 Unity 실행 요청을 전달한다.
          if (!_unityViewReady) {
            setState(() => _unityViewReady = true);
          }
        }
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_unityViewReady || !widget.game.inUnityBuild) return;

    final wantLandscape = widget.game.orientation == GameOrientation.landscape;
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    if (wantLandscape == isLandscape) _unityViewReady = true;
  }

  @override
  void dispose() {
    _reapplyTimer?.cancel();
    unawaited(_restoreAppOrientation());
    super.dispose();
  }

  /// 뒤로가기 키를 눌렀을 때
  void _onBackPressed() {
    if (_finished || _closing) return;
    if (widget.game.inUnityBuild && widget.game.unityHandlesBack) {
      // 앱이 가로채지 않고 Unity 게임에 넘겨준다. (Unity의 Escape 입력과 같은 동작)
      UnityGameView.sendBackPressed();
    } else {
      _confirmExit();
    }
  }

  /// "게임을 나갈까요?" 확인창. 나가기를 고르면 게임을 끝낸다.
  Future<void> _confirmExit() async {
    if (_finished || _closing) return;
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
    if (leave != true || !mounted || _finished || _closing) return;

    if (scoreFile == null) {
      await _returnToGames();
      return;
    }

    // Unity가 저장한 점수 파일(예: GoldProduction.json)을 읽어 결과 화면으로 간다.
    await _stopUnityGame();
    if (!mounted || _finished) return;
    final score = await UnityScoreFileReader.read(scoreFile);
    if (!mounted) return;
    if (score == null) {
      _finished = true;
      await _restoreAppOrientation();
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('점수 파일을 찾지 못해 기록하지 않았어요')),
      );
      return;
    }
    await _goToResult(score);
  }

  Future<void> _stopUnityGame() async {
    _closing = true;
    _reapplyTimer?.cancel();
    if (widget.game.inUnityBuild) {
      await UnityGameView.stopGame(widget.game.gameCode);
    }
  }

  Future<void> _returnToGames() async {
    await _stopUnityGame();
    if (!mounted || _finished) return;
    _finished = true;
    await _restoreAppOrientation();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  /// 게임 씬 정리를 마친 뒤 결과 화면으로 이동한다.
  Future<void> _goToResult(int score) async {
    if (_finished) return;
    await _stopUnityGame();
    if (!mounted || _finished) return;
    _finished = true;
    await _restoreAppOrientation();
    if (!mounted) return;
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
    if (_finished || _closing) return;

    // 엔진 최초 준비 신호. 각 게임의 준비 신호는 _onUnitySceneReady로 받는다.
    if (message == UnityGameView.sceneLoadedMessage) {
      _applyGameOrientation();
      return;
    }

    if (message == 'return_to_games') {
      unawaited(_returnToGames());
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

    unawaited(_goToResult(parsed.score));
  }

  /// 게임 화면 영역.
  ///
  /// 처음에는 게임 방향으로 바뀌기를 기다리되, 최대 3초 후에는 Unity 화면을 만든다.
  /// 방향이 일치하지 않는 상태에서 무한 대기하면 Unity에 LoadGame 요청도 전달되지 않는다.
  /// 생성한 뷰는 방향이 바뀌어도 유지하고, 결과 화면으로 나갈 때만 숨긴다.
  Widget _buildGameView(BuildContext context) {
    if (!widget.game.inUnityBuild) {
      return UnityViewPlaceholder(game: widget.game);
    }

    if (!_unityViewReady || _finished) {
      return const ColoredBox(
        color: Colors.black,
        child: Center(child: CircularProgressIndicator(color: Colors.white70)),
      );
    }
    return UnityGameView(
      game: widget.game,
      onMessage: _onUnityMessage,
      onSceneReady: _onUnitySceneReady,
    );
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

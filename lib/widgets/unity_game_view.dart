import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_embed_unity/flutter_embed_unity.dart';

import '../models/game_info.dart';
import 'android_unity_surface.dart';

/// Keeps the Unity engine reusable while each game scene has its own lifecycle.
class UnityGameView extends StatefulWidget {
  const UnityGameView({
    super.key,
    required this.game,
    required this.onMessage,
    required this.onSceneReady,
  });

  final GameInfo game;
  final ValueChanged<String> onMessage;
  final Future<void> Function() onSceneReady;

  static const bool useSceneLoader = true;
  static const String loaderObject = 'GameLoader';
  static const String loaderMethod = 'LoadGame';
  static const String backButtonObject = 'FlutterBackButton';
  static const String backButtonMethod = 'OnBackPressed';
  static const String exitGameMessage = 'exit_game';
  static const String sceneLoadedMessage = 'scene_loaded';

  static _UnityGameViewState? _activeState;
  static int _nextSession = 0;

  static void sendBackPressed() {
    sendToUnity(backButtonObject, backButtonMethod, '');
  }

  /// Wait for scene cleanup before the Flutter game route is removed.
  static Future<void> stopGame(String gameCode) async {
    final state = _activeState;
    if (state == null || state.widget.game.gameCode != gameCode) return;
    await state.stopGame();
  }

  @override
  State<UnityGameView> createState() => _UnityGameViewState();
}

class _UnityGameViewState extends State<UnityGameView> {
  static const _presentationChannel = MethodChannel('pocket_arcade/unity_presentation');
  late final String _sessionId;
  int? _nativeViewId;
  bool _mountNativeView = false;
  bool _nativeViewCreated = false;
  bool _checkingNativeFrame = false;
  Timer? _requestTimer;
  Timer? _stopTimer;
  Timer? _presentationTimer;
  Completer<void>? _stopped;
  Future<void>? _stopFuture;
  bool _sceneReady = !UnityGameView.useSceneLoader;
  bool _stopping = false;
  bool _preparingScene = false;
  bool _gameStarted = false;
  bool _uncoveredFrameRendered = false;
  int _requests = 0;

  String get _request => jsonEncode({
    'gameCode': widget.game.gameCode,
    'sessionId': _sessionId,
  });

  @override
  void initState() {
    super.initState();
    _sessionId = '${DateTime.now().microsecondsSinceEpoch}_${++UnityGameView._nextSession}';
    UnityGameView._activeState = this;
    unawaited(_mountAfterRouteTransition());
  }

  bool get _routeIsVisible {
    if (!_isCurrentSession ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return false;
    }
    final route = ModalRoute.of(context);
    return route == null ||
        (route.isCurrent &&
            (route.animation == null ||
                route.animation!.status == AnimationStatus.completed));
  }

  Future<void> _mountAfterRouteTransition() async {
    // Paint the opaque loading route before native attachment can block Android's
    // UI thread. Otherwise the last game-list/transition frame remains on screen.
    while (_isCurrentSession) {
      await WidgetsBinding.instance.endOfFrame;
      if (!_routeIsVisible) continue;
      setState(() => _mountNativeView = true);
      if (defaultTargetPlatform != TargetPlatform.android) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _onNativeViewCreated());
      }
      return;
    }
  }

  void _onNativeViewCreated([int? id]) {
    if (!_isCurrentSession || _nativeViewCreated) return;
    _nativeViewCreated = true;
    _nativeViewId = id;
    // Android's native factory already resumes Unity after it has attached it.
    if (defaultTargetPlatform != TargetPlatform.android) resumeUnity();
    _requestGameScene();
    _requestTimer = Timer.periodic(const Duration(milliseconds: 250), (timer) {
      if (!_isCurrentSession || _sceneReady || _requests >= 32) {
        timer.cancel();
        return;
      }
      _requestGameScene();
    });
  }

  void _requestGameScene() {
    if (!UnityGameView.useSceneLoader || _stopping || _sceneReady) return;
    _requests++;
    sendToUnity(UnityGameView.loaderObject, UnityGameView.loaderMethod, _request);
  }

  void _handleMessage(String message) {
    if (message == 'game_stopped:$_sessionId') {
      if (_stopped != null && !_stopped!.isCompleted) _stopped!.complete();
      return;
    }
    if (_stopping) return;
    if (message == 'game_ready:$_sessionId') {
      _requestTimer?.cancel();
      if (!mounted || _sceneReady || _preparingScene) return;
      unawaited(_showReadyScene());
      return;
    }
    if (message == 'game_started:$_sessionId') {
      _gameStarted = true;
      _presentationTimer?.cancel();
      return;
    }
    if (message.startsWith('game_ready:') ||
        message.startsWith('game_stopped:') ||
        message.startsWith('game_started:')) {
      return;
    }
    if (message == 'game_error:$_sessionId') {
      _requestTimer?.cancel();
      debugPrint('Unity could not load ${widget.game.gameCode}. Check the Unity scene list.');
      return;
    }
    if (message == UnityGameView.sceneLoadedMessage) _requestGameScene();
    widget.onMessage(message);
  }

  bool get _isCurrentSession =>
      mounted && !_stopping && identical(UnityGameView._activeState, this);

  bool get _canPresent {
    if (!_isCurrentSession || !_sceneReady || !_uncoveredFrameRendered) {
      return false;
    }
    return _routeIsVisible;
  }

  Future<void> _showReadyScene() async {
    _preparingScene = true;
    try {
      // Finish requesting the game's orientation before exposing the native view.
      await widget.onSceneReady();
      if (!_isCurrentSession) return;
      setState(() => _sceneReady = true);
      if (widget.game.gameCode != 'SHOOTER') return;

      // Remove the loading cover in a Flutter frame before allowing gameplay.
      // Also wait for the route's opening animation and a foreground app.
      while (_isCurrentSession) {
        await WidgetsBinding.instance.endOfFrame;
        if (!_isCurrentSession) return;
        if (!_canPresent) continue;
        unawaited(_startPresentedGame());
        if (_gameStarted) return;
        _presentationTimer = Timer.periodic(
          const Duration(milliseconds: 250),
          (timer) {
            if (!_isCurrentSession || _gameStarted) {
              timer.cancel();
              return;
            }
            unawaited(_startPresentedGame());
          },
        );
        return;
      }
    } finally {
      _preparingScene = false;
    }
  }

  Future<void> _startPresentedGame() async {
    if (!_canPresent || _gameStarted || _checkingNativeFrame) return;
    _checkingNativeFrame = true;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final id = _nativeViewId;
        if (id == null) return;
        final ready = await _presentationChannel.invokeMethod<bool>(
          'isUnityFrameReady',
          {'viewId': id},
        );
        if (!_canPresent || _gameStarted || ready != true) return;
      }
      sendToUnity(UnityGameView.loaderObject, 'StartPresentedGame', _request);
    } on MissingPluginException {
      _presentationTimer?.cancel();
      debugPrint('Unity presentation bridge is missing. Fully rebuild the Android app.');
    } on PlatformException catch (error) {
      debugPrint('Unity native frame is not ready: ${error.code}');
    } finally {
      _checkingNativeFrame = false;
    }
  }

  Future<void> stopGame() {
    final pending = _stopFuture;
    if (pending != null) return pending;
    _stopping = true;
    _requestTimer?.cancel();
    _presentationTimer?.cancel();
    if (mounted) setState(() => _sceneReady = false);
    if (!_nativeViewCreated) return _stopFuture = Future<void>.value();
    _stopped = Completer<void>();
    resumeUnity();
    final request = _request;
    void requestExit() {
      sendToUnity(UnityGameView.loaderObject, 'ExitGame', request);
    }
    requestExit();
    _stopTimer = Timer.periodic(const Duration(milliseconds: 200), (_) => requestExit());
    return _stopFuture = _waitForStop();
  }

  Future<void> _waitForStop() async {
    try {
      await _stopped!.future.timeout(const Duration(seconds: 2));
    } on TimeoutException {
      debugPrint('Unity scene cleanup acknowledgement timed out for ${widget.game.gameCode}.');
    } finally {
      _stopTimer?.cancel();
      // A late timeout from an old route must not pause a newer game.
      if (UnityGameView._activeState == null ||
          identical(UnityGameView._activeState, this)) {
        pauseUnity();
      }
    }
  }

  @override
  void dispose() {
    _requestTimer?.cancel();
    _presentationTimer?.cancel();
    // Normal exits have already awaited cleanup; this also covers unexpected pops.
    if (_stopFuture == null) {
      _stopping = true;
      _stopped = Completer<void>();
      if (_nativeViewCreated) {
        sendToUnity(UnityGameView.loaderObject, 'ExitGame', _request);
        if (identical(UnityGameView._activeState, this)) pauseUnity();
      }
    }
    if (identical(UnityGameView._activeState, this)) {
      UnityGameView._activeState = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_sceneReady && !_uncoveredFrameRendered) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_isCurrentSession && _sceneReady) _uncoveredFrameRendered = true;
      });
    }
    if (!_mountNativeView) {
      return const ColoredBox(
        color: Colors.black,
        child: Center(child: CircularProgressIndicator(color: Colors.white70)),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        if (defaultTargetPlatform == TargetPlatform.android)
          AndroidUnitySurface(
            onMessage: _handleMessage,
            onCreated: _onNativeViewCreated,
          )
        else
          EmbedUnity(onMessageFromUnity: _handleMessage),
        // Keep Unity mounted, but never show the previous game's cached frame.
        if (!_sceneReady)
          const ColoredBox(
            color: Colors.black,
            child: Center(child: CircularProgressIndicator(color: Colors.white70)),
          ),
      ],
    );
  }
}

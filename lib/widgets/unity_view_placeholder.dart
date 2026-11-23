import 'package:flutter/material.dart';

import '../models/game_info.dart';

/// 아직 unityLibrary에 들어 있지 않은 게임([GameInfo.inUnityBuild]가 false)의 게임 화면 자리.
/// 게임이 Unity 프로젝트에 추가되면 game_catalog.dart에서 inUnityBuild를 true로 바꾸면
/// 이 화면 대신 실제 Unity 화면(UnityGameView)이 나온다.
class UnityViewPlaceholder extends StatelessWidget {
  const UnityViewPlaceholder({super.key, required this.game});

  final GameInfo game;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: game.color,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(game.icon, size: 96, color: game.onColor.withValues(alpha: 0.8)),
            const SizedBox(height: 16),
            Text(
              game.title,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: game.onColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '게임 준비 중이에요',
              style: TextStyle(
                fontSize: 15,
                color: game.onColor.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

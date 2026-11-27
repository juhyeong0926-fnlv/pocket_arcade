import 'package:flutter/material.dart';

import '../models/game_info.dart';
import '../models/game_orientation.dart';
import '../models/unity_score_file.dart';

/// 게임 선택 화면에 표시되는 게임 목록. 화면을 꾸미는 정보라서 앱 안에 고정해 둔다.
/// 점수와 랭킹은 Firestore에 저장되며, 각 게임의 [GameInfo.gameCode]로 구분한다.
///
/// 주의: gameCode는 Unity가 보내는 값, Firestore의 games/{gameCode}와 정확히 같아야 한다.
/// 아래 값(RHYTHM, SHOOTER, IDLE, PLATFORMER)은 임시이므로 Unity 담당과 맞춰 확정한다.
///
/// [현재] 게임 연결은 따로 진행하므로 4개 게임 모두 inUnityBuild: false (카드를 누르면 "게임 준비 중" 화면).
/// 게임을 연결할 때 true로 바꾼다. 아래는 연결한 뒤의 설명이다.
///
/// [팀원 테스트 방식] 각자 자기 Unity 게임 브랜치를 android/unityLibrary로 내보내고(팀원 실습 가이드),
/// 그 게임의 첫 씬이 Unity 화면에 열린다. 그래서 4개 게임 모두 inUnityBuild: true로 두고,
/// 테스트할 때는 "자기 게임의 카드"를 누른다. (다른 카드를 눌러도 내보낸 게임이 열리지만
/// 화면 방향·뒤로가기·점수 설정은 누른 카드의 값이 적용된다.)
///
/// 자기 게임에 맞게 바꿀 값: orientation(세로/가로), unityHandlesBack(뒤로가기를 게임에서 쓰는지),
/// scoreFile(점수를 파일로 저장하는 경우만). 점수를 메시지로 보내는 게임은 scoreFile을 쓰지 않는다.
class GameCatalog {
  GameCatalog._();

  static const List<GameInfo> games = [
    GameInfo(
      gameCode: 'RHYTHM',
      title: '리듬 게임',
      scoreLabel: '점수',
      color: Color(0xFFFFA500),
      onColor: Colors.white,
      icon: Icons.music_note_rounded,
      orientation: GameOrientation.portrait, // 세로 화면 (게임에 맞게 변경)
      inUnityBuild: false,
    ),
    GameInfo(
      gameCode: 'SHOOTER',
      title: '아케이드 슈팅',
      scoreLabel: '최고 점수',
      color: Color(0xFF1C63B0),
      onColor: Colors.white,
      icon: Icons.rocket_launch_rounded,
      orientation: GameOrientation.portrait, // 세로 화면 (게임에 맞게 변경)
      inUnityBuild: false,
    ),
    GameInfo(
      gameCode: 'IDLE',
      title: '슬라임 키우기',
      scoreLabel: '총 골드 생산량',
      color: Color(0xFF98E49A),
      onColor: Color(0xFF1E6B3A),
      icon: Icons.bubble_chart_rounded,
      orientation: GameOrientation.landscape, // 가로 화면
      inUnityBuild: false,
      unityHandlesBack: true, // 뒤로가기 = 게임 안의 옵션 창 열기/닫기
      // 점수 = Unity가 저장하는 GoldProduction.json의 총 골드 생산량
      scoreFile: UnityScoreFile(
        fileName: 'GoldProduction.json',
        key: 'totalGoldProduced',
      ),
    ),
    GameInfo(
      gameCode: 'PLATFORMER',
      title: '플랫포머',
      scoreLabel: '최고 점수',
      color: Color(0xFFFF5F96),
      onColor: Colors.white,
      icon: Icons.directions_run_rounded,
      orientation: GameOrientation.landscape, // 세로 화면 (게임에 맞게 변경)
      inUnityBuild: false,
    ),
  ];

  static GameInfo byCode(String gameCode) =>
      games.firstWhere((game) => game.gameCode == gameCode);
}

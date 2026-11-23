import 'package:flutter/material.dart';

import 'game_orientation.dart';
import 'unity_score_file.dart';

/// 게임 선택 화면에 표시되는 게임 1개의 정보.
/// [gameCode]는 Unity가 보내는 gameCode, Firestore의 games/{gameCode}와 같은 값이다.
class GameInfo {
  const GameInfo({
    required this.gameCode,
    required this.title,
    required this.scoreLabel,
    required this.color,
    required this.onColor,
    required this.icon,
    this.orientation = GameOrientation.portrait,
    this.inUnityBuild = false,
    this.unityHandlesBack = false,
    this.scoreFile,
  });

  /// Unity·Firestore와 공유하는 게임 코드 (예: SHOOTER)
  final String gameCode;
  final String title;

  /// 랭킹 점수의 이름 (예: 점수, 총 생산 재화)
  final String scoreLabel;

  /// 카드 배경색
  final Color color;

  /// 카드 위 글자/아이콘 색
  final Color onColor;

  /// 이미지 에셋이 준비되기 전까지 카드에 크게 보여줄 아이콘
  final IconData icon;

  /// 게임 실행 화면의 방향 (세로/가로). 정하지 않으면 세로.
  final GameOrientation orientation;

  /// 이 게임이 android/unityLibrary(Unity 내보내기 결과)에 들어 있는지 여부.
  /// true면 게임 화면에 실제 Unity 화면을, false면 "준비 중" 임시 화면을 보여준다.
  final bool inUnityBuild;

  /// 휴대폰 뒤로가기 키를 Unity 게임에 넘겨줄지 여부.
  /// true면 뒤로가기를 Unity로 보내(게임 안의 메뉴 열기·닫기 등) 게임이 처리하고,
  /// 게임을 나갈 때는 화면 위쪽의 "나가기" 버튼을 쓴다.
  /// false면 뒤로가기를 누를 때 "게임을 나갈까요?" 확인창이 뜬다.
  final bool unityHandlesBack;

  /// Unity 게임이 점수를 파일로 저장하는 경우 그 파일 정보. (null이면 Unity가 점수 메시지를 보냄)
  /// 값이 있으면 게임을 나갈 때 이 파일의 점수를 읽어 결과 화면에 표시·등록한다.
  final UnityScoreFile? scoreFile;
}

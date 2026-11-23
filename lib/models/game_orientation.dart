/// 게임 화면의 방향.
/// 게임마다 [GameInfo.orientation]에 하나를 정해 두면, 게임 실행 화면이 그 방향으로 바뀐다.
enum GameOrientation {
  /// 세로 화면 (게임을 정하지 않으면 기본값)
  portrait,

  /// 가로 화면 (왼쪽·오른쪽으로 눕힌 방향 모두 허용)
  landscape,
}

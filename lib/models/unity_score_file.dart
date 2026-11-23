/// Unity 게임이 기기에 저장하는 점수 파일 정보.
///
/// 예) 슬라임 키우기: Unity의 Application.persistentDataPath/GoldProduction.json
///     내용 {"totalGoldProduced": 1234}  → fileName: 'GoldProduction.json', key: 'totalGoldProduced'
///
/// Unity는 앱 안에서 실행되므로 이 파일은 우리 앱의 저장 폴더에 만들어지고, Flutter에서 그대로 읽을 수 있다.
class UnityScoreFile {
  const UnityScoreFile({required this.fileName, required this.key});

  /// persistentDataPath 안의 파일 이름
  final String fileName;

  /// JSON 안에서 점수가 들어 있는 항목 이름
  final String key;
}

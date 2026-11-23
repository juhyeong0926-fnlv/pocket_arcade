import 'package:flutter/material.dart';

// TODO(Firebase): flutterfire configure 실행 후 아래 두 줄의 주석을 푼다.
// import 'package:firebase_core/firebase_core.dart';
// import 'firebase_options.dart';

import 'app.dart';
import 'core/utils/screen_orientation.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // TODO(Firebase): Firebase 초기화. 실패해도 앱은 켜지고 점수·랭킹은 "오프라인"으로 동작하게 한다.
  // try {
  //   await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // } catch (e) {
  //   debugPrint('Firebase 초기화 실패: $e');
  // }

  // 게임 목록·랭킹 등 앱 화면은 세로로 고정한다.
  // 게임 화면에서만 게임별 방향(GameInfo.orientation)으로 바뀌었다가, 나오면 다시 세로가 된다.
  await ScreenOrientation.useAppOrientation();

  runApp(const MiniGameHubApp());
}

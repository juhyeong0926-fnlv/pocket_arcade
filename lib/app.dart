import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'screens/splash_screen.dart';

/// 앱의 루트 위젯. 테마와 첫 화면(SplashScreen)만 지정한다.
/// 로고 화면이 끝나면 SplashScreen이 스스로 MainShell로 넘어간다.
class MiniGameHubApp extends StatelessWidget {
  const MiniGameHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pocket Arcade',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const SplashScreen(),
    );
  }
}

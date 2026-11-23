import 'package:flutter/material.dart';

import '../widgets/app_bottom_nav.dart';
import '../widgets/exit_app_dialog.dart';
import 'games/games_screen.dart';
import 'ranking/ranking_screen.dart';
import 'record/my_record_screen.dart';
import 'settings/settings_screen.dart';

/// 앱의 뼈대. 하단 탭 바와 탭별 화면을 관리한다.
/// - 앱을 켜면 첫 번째 탭(게임 선택)이 먼저 보인다.
/// - IndexedStack을 써서 탭을 옮겨도 각 화면의 상태(선택한 랭킹 게임, 스크롤 위치)가 유지된다.
/// - 내 기록 탭(3번째)이 선택될 때마다 Firestore에서 최신 기록을 다시 읽는다.
/// - 이 화면에서 시스템 뒤로가기를 누르면 바로 꺼지지 않고 "앱을 종료할까요?" 확인창을 띄운다.
///   (게임 실행 화면·결과 화면은 이 화면 위에 쌓이는 별도 화면이라 영향을 받지 않는다.)
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  /// 내 기록 탭의 순서 (AppBottomNav의 순서와 같아야 한다.)
  static const int _recordTabIndex = 2;

  int _index = 0;
  final GlobalKey<MyRecordScreenState> _recordKey =
      GlobalKey<MyRecordScreenState>();

  late final List<Widget> _pages = <Widget>[
    const GamesScreen(),
    const RankingScreen(),
    MyRecordScreen(key: _recordKey),
    const SettingsScreen(),
  ];

  void _onTabSelected(int index) {
    setState(() => _index = index);
    if (index == _recordTabIndex) {
      _recordKey.currentState?.reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) confirmExitApp(context);
      },
      child: Scaffold(
        body: IndexedStack(index: _index, children: _pages),
        bottomNavigationBar: AppBottomNav(
          currentIndex: _index,
          onTap: _onTabSelected,
        ),
      ),
    );
  }
}

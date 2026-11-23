import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// "앱을 종료할까요?" 확인창을 띄우고, "종료"를 고르면 앱을 끈다.
/// 설정 탭의 "앱 종료"와 메인 화면의 뒤로가기가 이 함수를 같이 쓴다.
///
/// SystemNavigator.pop()은 안드로이드에서 앱을 닫는다.
/// (iOS는 앱이 스스로 종료하는 것을 지원하지 않아 아무 일도 일어나지 않는다.)
Future<void> confirmExitApp(BuildContext context) async {
  final exit = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('앱을 종료할까요?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('종료'),
        ),
      ],
    ),
  );

  if (exit == true) {
    await SystemNavigator.pop();
  }
}

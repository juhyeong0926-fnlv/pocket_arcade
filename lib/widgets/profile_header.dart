import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// 게임 화면·내 기록 화면 상단의 하늘/언덕 배경 + 프로필 아바타.
/// 이미지 에셋 없이 그라데이션과 CustomPaint로만 그려서 바로 실행된다.
/// 아바타를 실제 이미지로 바꾸려면 [_Avatar]의 Icon 부분을 Image.asset 등으로 교체.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, this.height = 190});

  /// 상태바 영역을 제외한 헤더 높이
  final double height;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;

    return SizedBox(
      height: height + topInset,
      width: double.infinity,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.skyTop, AppColors.skyBottom],
                ),
              ),
            ),
          ),
          Positioned(
            left: 72,
            top: topInset + 36,
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.sun,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.sun.withValues(alpha: 0.5),
                    blurRadius: 28,
                    spreadRadius: 6,
                  ),
                ],
              ),
            ),
          ),
          Positioned.fill(child: CustomPaint(painter: _HillPainter())),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: const _Avatar(),
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110,
      height: 110,
      padding: const EdgeInsets.all(5),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
      ),
      child: const DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Color(0xFF5ED88A),
        ),
        child: Center(
          child: Icon(
            Icons.person_rounded,
            size: 68,
            color: Color(0xFF3B2A1E),
          ),
        ),
      ),
    );
  }
}

class _HillPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final back = Path()
      ..moveTo(0, h * 0.72)
      ..quadraticBezierTo(w * 0.5, h * 0.48, w, h * 0.72)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(back, Paint()..color = AppColors.hill);

    // 아래쪽을 배경색으로 덮어 본문 영역과 자연스럽게 이어지게 한다.
    final front = Path()
      ..moveTo(0, h * 0.9)
      ..quadraticBezierTo(w * 0.5, h * 0.78, w, h * 0.9)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(front, Paint()..color = AppColors.background);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

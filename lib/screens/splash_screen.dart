import 'package:flutter/material.dart';

import '../backend/score_models.dart';
import '../backend/score_repository.dart';
import '../core/theme/app_colors.dart';
import 'main_shell.dart';
import 'nickname/nickname_screen.dart';

/// 앱을 켜면 가장 먼저 보이는 로고 화면.
/// POCKET ARCADE 로고가 서서히 나타나는 동안 익명 로그인과 닉네임 확인(init)을 함께 진행하고,
/// 결과에 따라 다음 화면으로 넘어간다.
/// - 처음 실행이라 닉네임이 없으면 → 닉네임 등록 화면
/// - 닉네임이 있거나, 인터넷이 없어 확인하지 못했으면 → 메인 화면
///
/// 로고는 이미지 없이 아이콘과 글자로 그린 임시 로고다.
/// 로고 이미지가 준비되면 [_Logo]의 아이콘 부분만 Image.asset으로 바꾸면 된다.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  /// 로고를 최소한 보여주는 시간 (나타나는 시간 포함)
  static const Duration showDuration = Duration(milliseconds: 2200);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _controller.forward();
    _start();
  }

  Future<void> _start() async {
    // 로그인·닉네임 확인은 로고를 보여주는 동안 같이 진행한다. (init은 예외를 던지지 않는다.)
    final statusFuture = ScoreRepository.instance.init();
    await Future<void>.delayed(SplashScreen.showDuration);
    final status = await statusFuture;
    if (!mounted) return;
    _goNext(status);
  }

  void _goNext(InitStatus status) {
    final Widget next = switch (status) {
      InitStatus.needsNickname => const NicknameScreen(),
      _ => const MainShell(),
    };

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (context, animation, secondaryAnimation) => next,
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.navy, AppColors.primary],
          ),
        ),
        child: Center(
          child: FadeTransition(
            opacity: _fade,
            child: ScaleTransition(scale: _scale, child: const _Logo()),
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 104,
          height: 104,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 24,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(
            Icons.extension_rounded,
            size: 64,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 28),
        const Text(
          'POCKET',
          style: TextStyle(
            fontSize: 38,
            height: 1.1,
            fontWeight: FontWeight.w900,
            letterSpacing: 8,
            color: Colors.white,
          ),
        ),
        const Text(
          'ARCADE',
          style: TextStyle(
            fontSize: 38,
            height: 1.1,
            fontWeight: FontWeight.w900,
            letterSpacing: 8,
            color: AppColors.gold,
          ),
        ),
        const SizedBox(height: 40),
        const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: Colors.white70,
          ),
        ),
      ],
    );
  }
}

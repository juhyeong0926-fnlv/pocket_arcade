import 'package:flutter/material.dart';

import '../../backend/score_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/exit_app_dialog.dart';

/// 네 번째 탭: 설정 화면. 내 닉네임 확인, 앱 정보, 앱 종료를 제공한다.
/// - 닉네임은 첫 실행 때 등록하며 등록 후에는 바꿀 수 없다. (DB 규칙: 기존 닉네임 변경·삭제 금지)
/// - 음량·진동·일시정지는 Unity 게임 안에서 조절하므로 이 화면에는 없다.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        children: [
          const Text(
            '설정',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 20),
          const _SectionTitle('계정'),
          _SectionCard(
            children: [
              ValueListenableBuilder<String?>(
                valueListenable: ScoreRepository.instance.nickname,
                builder: (context, name, _) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.badge_rounded, color: AppColors.navy),
                  title: const Text(
                    '닉네임',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  subtitle: Text(
                    name ?? '아직 등록되지 않았어요 (인터넷 연결 후 앱을 다시 켜 주세요)',
                  ),
                ),
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.info_outline_rounded, color: AppColors.navy),
                title: Text(
                  '닉네임은 등록 후 바꿀 수 없어요',
                  style: TextStyle(fontSize: 14, color: AppColors.mutedBlue),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const _SectionTitle('정보'),
          const _SectionCard(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.info_rounded, color: AppColors.navy),
                title: Text(
                  '앱 버전',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                trailing: Text('0.1.0'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const _SectionTitle('앱'),
          _SectionCard(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.power_settings_new_rounded,
                  color: Color(0xFFD64545),
                ),
                title: const Text(
                  '앱 종료',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFD64545),
                  ),
                ),
                onTap: () => confirmExitApp(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: AppColors.mutedBlue,
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(children: children),
    );
  }
}

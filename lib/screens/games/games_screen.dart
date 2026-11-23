import 'package:flutter/material.dart';

import '../../backend/score_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../data/game_catalog.dart';
import '../../widgets/game_card.dart';
import '../../widgets/profile_header.dart';
import 'game_play_screen.dart';

/// 첫 번째 탭: 게임 선택 화면.
/// 위쪽에 프로필 헤더와 내 닉네임, 아래에 게임 카드 2열 그리드. 카드를 탭하면 게임 실행 화면으로 이동한다.
class GamesScreen extends StatelessWidget {
  const GamesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const games = GameCatalog.games;

    return Column(
      children: [
        const ProfileHeader(),
        // 프로필 사진 아래 내 닉네임 (등록되면 바로 바뀜)
        ValueListenableBuilder<String?>(
          valueListenable: ScoreRepository.instance.nickname,
          builder: (context, name, _) => Text(
            name ?? '닉네임 미등록',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppColors.navy,
            ),
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 18,
              crossAxisSpacing: 18,
              childAspectRatio: 0.95,
            ),
            itemCount: games.length,
            itemBuilder: (context, index) {
              final game = games[index];
              return GameCard(
                game: game,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => GamePlayScreen(game: game),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

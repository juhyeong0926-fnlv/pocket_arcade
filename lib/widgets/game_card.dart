import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../models/game_info.dart';

/// 게임 선택 화면의 정사각형 게임 카드.
/// 흰 테두리 + 아래쪽 그림자로 입체감을 주고, 탭하면 [onTap]이 호출된다.
class GameCard extends StatelessWidget {
  const GameCard({super.key, required this.game, required this.onTap});

  final GameInfo game;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(color: AppColors.cardShadow, offset: Offset(0, 6)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Material(
          color: game.color,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                Positioned(
                  right: -14,
                  bottom: -14,
                  child: Icon(
                    game.icon,
                    size: 110,
                    color: game.onColor.withValues(alpha: 0.35),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Text(
                      game.title,
                      style: TextStyle(
                        fontSize: 22,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        color: game.onColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

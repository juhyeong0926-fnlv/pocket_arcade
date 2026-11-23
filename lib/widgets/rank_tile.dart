import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/format.dart';
import '../backend/score_models.dart';

/// 랭킹 목록의 한 줄 (순위 · 아바타 · 닉네임 · 점수).
/// [RankingRow.isMe]가 true면 파란 테두리로 강조한다.
class RankTile extends StatelessWidget {
  const RankTile({super.key, required this.entry});

  final RankingRow entry;

  @override
  Widget build(BuildContext context) {
    final isMe = entry.isMe;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isMe ? const Color(0xFFE3EEFF) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isMe ? AppColors.primary : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '${entry.rank}',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
          ),
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.cardShadow,
            child: Text(
              String.fromCharCode(entry.nickname.runes.first),
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              entry.nickname,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.navy,
              ),
            ),
          ),
          Text(
            formatScore(entry.score),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

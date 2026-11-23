import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/format.dart';
import '../backend/score_models.dart';

/// 랭킹 화면 상단의 1~3위 시상대. [entries]는 1위부터 순서대로 3개 이상이어야 한다.
/// (같은 점수가 있으면 같은 순위 숫자가 두 번 표시될 수 있다.)
/// 화면에는 2위 - 1위 - 3위 순서로 배치된다.
class Podium extends StatelessWidget {
  const Podium({super.key, required this.entries});

  final List<RankingRow> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.length < 3) return const SizedBox.shrink();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _Place(entry: entries[1], pillarHeight: 70, color: AppColors.silver),
        _Place(entry: entries[0], pillarHeight: 100, color: AppColors.gold),
        _Place(entry: entries[2], pillarHeight: 52, color: AppColors.bronze),
      ],
    );
  }
}

class _Place extends StatelessWidget {
  const _Place({
    required this.entry,
    required this.pillarHeight,
    required this.color,
  });

  final RankingRow entry;
  final double pillarHeight;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: color,
              child: CircleAvatar(
                radius: 22,
                backgroundColor: Colors.white,
                child: Text(
                  String.fromCharCode(entry.nickname.runes.first),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              entry.nickname,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
            Text(
              formatScore(entry.score),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              height: pillarHeight,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Text(
                '${entry.rank}',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

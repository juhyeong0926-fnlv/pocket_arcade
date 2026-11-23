import 'package:flutter/material.dart';

import '../../backend/score_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/format.dart';
import '../../data/game_catalog.dart';
import '../../models/game_record.dart';
import '../../services/my_record_service.dart';
import '../../widgets/profile_header.dart';

/// 세 번째 탭: 내 기록 화면.
/// 프로필 헤더 아래에 요약 카드 3개(총 플레이, 최고 순위, 플레이한 게임)와
/// 게임별 최고 점수·플레이 횟수·순위 카드를 보여준다. 값은 Firestore에서 읽어 온다.
///
/// 탭 화면이 계속 살아 있기 때문에, 이 탭이 선택될 때마다 [reload]를 불러 최신 기록을 다시 읽는다.
/// (아래로 당겨서 새로고침도 가능)
class MyRecordScreen extends StatefulWidget {
  const MyRecordScreen({super.key});

  @override
  State<MyRecordScreen> createState() => MyRecordScreenState();
}

class MyRecordScreenState extends State<MyRecordScreen> {
  Future<List<GameRecord>>? _future;

  /// 내 기록을 다시 읽는다. (MainShell이 이 탭이 선택될 때 호출)
  void reload() {
    setState(() {
      _future = MyRecordService.instance.load();
    });
  }

  Future<void> _refresh() async {
    reload();
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const ProfileHeader(height: 170),
        Expanded(
          child: FutureBuilder<List<GameRecord>>(
            future: _future,
            builder: (context, snapshot) {
              if (_future == null ||
                  snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              final records = snapshot.data ?? const <GameRecord>[];
              return RefreshIndicator(
                onRefresh: _refresh,
                child: _RecordList(records: records),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _RecordList extends StatelessWidget {
  const _RecordList({required this.records});

  final List<GameRecord> records;

  @override
  Widget build(BuildContext context) {
    final totalPlays = records.fold<int>(0, (sum, r) => sum + r.plays);
    final playedGames = records.where((r) => r.plays > 0).length;
    final ranks = records.map((r) => r.rank).whereType<int>().toList();
    final bestRank =
        ranks.isEmpty ? null : ranks.reduce((a, b) => a < b ? a : b);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      children: [
        ValueListenableBuilder<String?>(
          valueListenable: ScoreRepository.instance.nickname,
          builder: (context, name, _) => Center(
            child: Text(
              name ?? '닉네임 미등록',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: AppColors.navy,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _StatCard(label: '총 플레이', value: '$totalPlays회'),
            const SizedBox(width: 10),
            _StatCard(
              label: '최고 순위',
              value: bestRank == null ? '-' : '$bestRank위',
            ),
            const SizedBox(width: 10),
            _StatCard(label: '플레이한 게임', value: '$playedGames개'),
          ],
        ),
        const SizedBox(height: 24),
        const Text(
          '게임별 기록',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 10),
        for (final record in records) ...[
          _RecordCard(record: record),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedBlue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.record});

  final GameRecord record;

  @override
  Widget build(BuildContext context) {
    final game = GameCatalog.byCode(record.gameCode);
    final rankText = record.rank == null ? '-' : '${record.rank}위';
    final scoreText =
        record.bestScore == null ? '-' : formatScore(record.bestScore!);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: game.color,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(game.icon, color: game.onColor, size: 30),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  game.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '플레이 ${record.plays}회 · 랭킹 $rankText',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.mutedBlue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                game.scoreLabel,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.mutedBlue,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                scoreText,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

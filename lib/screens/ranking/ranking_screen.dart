import 'package:flutter/material.dart';

import '../../backend/score_models.dart';
import '../../backend/score_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../data/game_catalog.dart';
import '../../widgets/podium.dart';
import '../../widgets/rank_tile.dart';

/// 두 번째 탭: 게임별 랭킹 화면.
/// 위쪽 칩으로 게임을 고르면 Firestore에서 그 게임의 랭킹을 실시간으로 받아 보여준다.
/// - 1~3위는 시상대, 4위 이하는 목록 (3명보다 적으면 모두 목록)
/// - 내 순위는 화면 하단에 고정 (내가 목록 안에 있을 때)
/// - 인터넷이 끊기면 마지막으로 받은 목록과 "오프라인" 안내를 보여준다.
class RankingScreen extends StatefulWidget {
  const RankingScreen({super.key});

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  String _gameCode = GameCatalog.games.first.gameCode;
  late Stream<RankingView> _stream;

  @override
  void initState() {
    super.initState();
    _stream = ScoreRepository.instance.watchRanking(_gameCode);
  }

  void _selectGame(String gameCode) {
    if (gameCode == _gameCode) return;
    setState(() {
      _gameCode = gameCode;
      _stream = ScoreRepository.instance.watchRanking(gameCode);
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedGame = GameCatalog.byCode(_gameCode);

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Text(
              '랭킹',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: AppColors.navy,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              '기준: ${selectedGame.scoreLabel}',
              style: const TextStyle(
                color: AppColors.mutedBlue,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: GameCatalog.games.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final game = GameCatalog.games[index];
                final selected = game.gameCode == _gameCode;
                return ChoiceChip(
                  label: Text(game.title),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: game.color,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected ? game.onColor : AppColors.navy,
                  ),
                  side: BorderSide.none,
                  onSelected: (_) => _selectGame(game.gameCode),
                );
              },
            ),
          ),
          Expanded(
            child: StreamBuilder<RankingView>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError && !snapshot.hasData) {
                  return const _Message(
                    icon: Icons.error_outline_rounded,
                    text: '랭킹을 불러오지 못했어요',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return _RankingBody(view: snapshot.requireData);
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// 랭킹 목록 본문 (오프라인 안내 + 시상대 + 목록 + 내 순위)
class _RankingBody extends StatelessWidget {
  const _RankingBody({required this.view});

  final RankingView view;

  @override
  Widget build(BuildContext context) {
    final rows = view.rows;
    final showPodium = rows.length >= 3;
    final listRows = showPodium ? rows.skip(3).toList() : rows;
    final me = view.me;

    return Column(
      children: [
        if (view.isOffline) const _OfflineBanner(),
        Expanded(
          child: rows.isEmpty
              ? const _Message(
                  icon: Icons.emoji_events_outlined,
                  text: '아직 기록이 없어요.\n첫 번째 주인공이 되어 보세요!',
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  children: [
                    if (showPodium) ...[
                      Podium(entries: rows),
                      const SizedBox(height: 16),
                    ],
                    for (final row in listRows) ...[
                      RankTile(entry: row),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
        ),
        if (me != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
            decoration: const BoxDecoration(
              color: AppColors.background,
              border: Border(top: BorderSide(color: AppColors.cardShadow)),
            ),
            child: RankTile(entry: me),
          ),
      ],
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1D6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        children: [
          Icon(Icons.cloud_off_rounded, size: 18, color: Color(0xFF9A6B00)),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              '오프라인이에요. 마지막으로 받은 순위를 보여주고 있어요.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF9A6B00),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: AppColors.mutedBlue),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              height: 1.5,
              fontWeight: FontWeight.w700,
              color: AppColors.mutedBlue,
            ),
          ),
        ],
      ),
    );
  }
}

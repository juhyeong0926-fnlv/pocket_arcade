import 'package:flutter/material.dart';

import '../../backend/score_models.dart';
import '../../backend/score_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/format.dart';
import '../../models/game_info.dart';
import 'game_play_screen.dart';

/// 게임이 끝난 뒤 보여주는 결과 화면.
/// 화면이 열리면 바로 점수를 Firestore에 등록([ScoreRepository.submitScore])하고,
/// 등록하는 동안 로딩, 끝나면 신기록 여부·내 최고 점수·현재 순위를 보여준다.
/// 10초 안에 끝나지 않거나 실패하면 "점수가 기록되지 않았습니다"를 보여준다.
class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.game, required this.score});

  final GameInfo game;
  final int score;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late final Future<ScoreResult> _future;

  @override
  void initState() {
    super.initState();
    // 화면이 다시 그려져도 점수가 두 번 등록되지 않도록 한 번만 호출해 보관한다.
    _future = ScoreRepository.instance.submitScore(
      gameCode: widget.game.gameCode,
      score: widget.score,
    );
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;

    return Scaffold(
      backgroundColor: game.color,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Text(
                '게임 결과',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: game.onColor.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                game.title,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: game.onColor,
                ),
              ),
              const SizedBox(height: 28),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: FutureBuilder<ScoreResult>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return _buildSaving();
                    }
                    if (snapshot.hasError) {
                      return _buildFailed(snapshot.error);
                    }
                    return _buildSaved(snapshot.requireData);
                  },
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.navy,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => GamePlayScreen(game: game),
                    ),
                  ),
                  child: const Text('다시 하기'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: game.onColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () =>
                      Navigator.of(context).popUntil((route) => route.isFirst),
                  child: const Text('게임 목록으로'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 점수를 저장하는 중
  Widget _buildSaving() {
    return Column(
      children: [
        const SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(strokeWidth: 3),
        ),
        const SizedBox(height: 14),
        const Text(
          '점수를 저장하는 중...',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.mutedBlue,
          ),
        ),
        const SizedBox(height: 12),
        _scoreText(),
      ],
    );
  }

  /// 저장에 실패함 (닉네임 미등록, 오프라인, 10초 초과 등)
  Widget _buildFailed(Object? error) {
    final message = error is ScoreException
        ? error.message
        : const ScoreSaveFailedException().message;

    return Column(
      children: [
        const Icon(Icons.cloud_off_rounded, size: 34, color: AppColors.mutedBlue),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 12),
        _scoreText(),
      ],
    );
  }

  /// 저장에 성공함
  Widget _buildSaved(ScoreResult result) {
    return Column(
      children: [
        if (result.isNewRecord)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.gold,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              '신기록!',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
          ),
        _scoreText(),
        const SizedBox(height: 8),
        Text(
          '내 최고 기록  ${formatScore(result.highScore)}',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          result.rank != null ? '현재 순위  ${result.rank}위' : '순위를 불러오지 못했어요',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }

  /// "점수 이름 + 이번 점수" 큰 글씨
  Widget _scoreText() {
    return Column(
      children: [
        Text(
          widget.game.scoreLabel,
          style: const TextStyle(
            fontSize: 15,
            color: AppColors.mutedBlue,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          formatScore(widget.score),
          style: const TextStyle(
            fontSize: 48,
            fontWeight: FontWeight.w900,
            color: AppColors.navy,
          ),
        ),
      ],
    );
  }
}

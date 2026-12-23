import 'package:flutter/material.dart';
import '../engine/bookworm_engine.dart';
import '../models/tile.dart';
import '../theme/app_theme.dart';

Future<bool> showScrambleConfirmDialog(
  BuildContext context, {
  required int level,
}) async {
  final fires = level >= 4 ? 2 : 1;
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.shuffle_rounded, color: AppColors.fire),
          SizedBox(width: 8),
          Text(
            'Scramble Board?',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ],
      ),
      content: Text(
        'Replaces all letters on the board while keeping your bonus tiles — '
        'but ignites $fires new burning ${fires == 1 ? 'tile' : 'tiles'}.',
        style: const TextStyle(
          fontSize: 14,
          height: 1.4,
          color: AppColors.textSecondary,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.fire,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text('Scramble'),
        ),
      ],
    ),
  );
  return result ?? false;
}

Future<bool> showNewGameConfirmDialog(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'Start New Game?',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      ),
      content: const Text(
        'Your current board will be reset. All-time high scores and stats are kept.',
        style: TextStyle(
          fontSize: 14,
          height: 1.4,
          color: AppColors.textSecondary,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Keep Playing'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text('New Game'),
        ),
      ],
    ),
  );
  return result ?? false;
}

Future<void> showGameOverDialog(
  BuildContext context, {
  required BookwormEngine engine,
  required VoidCallback onPlayAgain,
}) async {
  final isNewHigh =
      engine.score > 0 && engine.score >= engine.stats.highScore;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppColors.fireSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.local_fire_department_rounded,
              color: AppColors.fire,
              size: 32,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Library Burned Down!',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'A burning tile reached the bottom row.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          if (isNewHigh)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.goldSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'NEW HIGH SCORE!',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.goldDark,
                ),
              ),
            ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _StatRow('Final Score', '${engine.score}', bold: true),
                const Divider(height: 14, color: AppColors.border),
                _StatRow('Level Reached', '${engine.level}'),
                const SizedBox(height: 6),
                _StatRow('Words Spelled', '${engine.wordsMade}'),
                if (engine.sessionBestWord.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _StatRow(
                    'Best Word',
                    '${engine.sessionBestWord} (+${engine.sessionBestWordScore})',
                  ),
                ],
                if (engine.sessionLongestWord.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _StatRow('Longest Word', engine.sessionLongestWord),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                onPlayAgain();
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Play Again',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

void showStatsAndRulesSheet(BuildContext context, BookwormEngine engine) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.9,
      expand: false,
      builder: (_, scrollController) => ListView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Stats & Tile Guide',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          // All-Time Stats Grid
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ALL-TIME RECORDS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                _StatRow('High Score', '${engine.stats.highScore}', bold: true),
                const SizedBox(height: 6),
                _StatRow('Highest Level', 'Level ${engine.stats.highestLevel}'),
                const SizedBox(height: 6),
                _StatRow(
                  'Best Word',
                  engine.stats.bestWord.isEmpty
                      ? '—'
                      : '${engine.stats.bestWord} (+${engine.stats.bestWordScore})',
                ),
                const SizedBox(height: 6),
                _StatRow(
                  'Longest Word',
                  engine.stats.longestWord.isEmpty
                      ? '—'
                      : engine.stats.longestWord,
                ),
                const SizedBox(height: 6),
                _StatRow('Total Words', '${engine.stats.totalWordsSubmitted}'),
              ],
            ),
          ),
          if (engine.recentWords.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'RECENT WORDS THIS GAME',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: engine.recentWords.take(12).map((entry) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: entry.wasBonusWord
                        ? AppColors.goldSoft
                        : AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${entry.word}  +${entry.points}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: entry.wasBonusWord
                          ? AppColors.goldDark
                          : AppColors.textPrimary,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 18),
          const Text(
            'SPECIAL TILES & MULTIPLIERS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          const _LegendTileRow(
            kind: TileKind.green,
            title: 'Emerald Tile (1.5×)',
            subtitle: 'Spawned by 5-letter words. Stacks with other gems!',
          ),
          const _LegendTileRow(
            kind: TileKind.gold,
            title: 'Gold Tile (2×)',
            subtitle: 'Spawned by 6-letter words. Doubles your word score.',
          ),
          const _LegendTileRow(
            kind: TileKind.sapphire,
            title: 'Sapphire Tile (2.5×)',
            subtitle: 'Spawned by 7-letter words.',
          ),
          const _LegendTileRow(
            kind: TileKind.diamond,
            title: 'Diamond Tile (3×)',
            subtitle: 'Spawned by 8+ letter words. Massive multiplier!',
          ),
          const _LegendTileRow(
            kind: TileKind.burning,
            title: 'Burning Tile',
            subtitle:
                'Burns down 1 tile each turn. Use it in a word for bonus points — if it burns out the bottom row, game over!',
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Tips: Tap or drag across adjacent tiles. Tap an earlier tile to backtrack, double-tap the last tile to submit fast, and spell the Bonus Word for 3× points + cooling 1 fire tile.',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                fontWeight: FontWeight.w500,
                color: AppColors.primaryDark,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _StatRow(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: bold ? 16 : 14,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
            color: AppColors.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _LegendTileRow extends StatelessWidget {
  final TileKind kind;
  final String title;
  final String subtitle;

  const _LegendTileRow({
    required this.kind,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final style = TileVisualStyle.resolve(
      kind: kind,
      isSelected: false,
      isDangerBottom: false,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: style.fill,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: style.border, width: 1.5),
            ),
            child: kind == TileKind.burning
                ? const Icon(
                    Icons.local_fire_department_rounded,
                    size: 20,
                    color: AppColors.fire,
                  )
                : Text(
                    kind.badgeLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: style.letterColor,
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

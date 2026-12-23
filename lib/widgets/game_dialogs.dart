import 'package:flutter/material.dart';
import '../engine/bookworm_engine.dart';
import '../models/language.dart';
import '../models/tile.dart';
import '../theme/app_theme.dart';

Future<bool> showScrambleConfirmDialog(
  BuildContext context, {
  required int level,
  required AppStrings strings,
}) async {
  final fires = level >= 4 ? 2 : 1;
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          const Icon(Icons.shuffle_rounded, color: AppColors.fire),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              strings.scrambleDialogTitle,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: Text(
        strings.scrambleDialogBody(fires),
        style: const TextStyle(
          fontSize: 14,
          height: 1.4,
          color: AppColors.textSecondary,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.fire,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(strings.scrambleConfirm),
        ),
      ],
    ),
  );
  return result ?? false;
}

Future<bool> showNewGameConfirmDialog(
  BuildContext context, {
  required AppStrings strings,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        strings.newGameDialogTitle,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      ),
      content: Text(
        strings.newGameDialogBody,
        style: const TextStyle(
          fontSize: 14,
          height: 1.4,
          color: AppColors.textSecondary,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(strings.keepPlaying),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(strings.newGameConfirm),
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
  final s = engine.strings;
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
          Text(
            s.gameOverTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            s.gameOverSubtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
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
              child: Text(
                s.newHighScoreBadge,
                style: const TextStyle(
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
                _StatRow(s.finalScore, '${engine.score}', bold: true),
                const Divider(height: 14, color: AppColors.border),
                _StatRow(s.levelReached, '${engine.level}'),
                const SizedBox(height: 6),
                _StatRow(s.wordsSpelled, '${engine.wordsMade}'),
                if (engine.sessionBestWord.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _StatRow(
                    s.bestWord,
                    '${engine.sessionBestWord} (+${engine.sessionBestWordScore})',
                  ),
                ],
                if (engine.sessionLongestWord.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _StatRow(s.longestWord, engine.sessionLongestWord),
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
              child: Text(
                s.playAgain,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

void showStatsAndRulesSheet(
  BuildContext context,
  BookwormEngine engine, {
  required VoidCallback onToggleLanguage,
}) {
  final s = engine.strings;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.45,
      maxChildSize: 0.92,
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
          Row(
            children: [
              Expanded(
                child: Text(
                  s.statsSheetTitle,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  onToggleLanguage();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.35),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                ),
                icon: const Icon(Icons.translate_rounded, size: 16),
                label: Text(
                  engine.language.toggled.nativeName,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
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
                Text(
                  s.allTimeRecords,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                _StatRow(s.highScore, '${engine.stats.highScore}', bold: true),
                const SizedBox(height: 6),
                _StatRow(
                  s.highestLevel,
                  s.levelValue(engine.stats.highestLevel),
                ),
                const SizedBox(height: 6),
                _StatRow(
                  s.bestWord,
                  engine.stats.bestWord.isEmpty
                      ? '—'
                      : '${engine.stats.bestWord} (+${engine.stats.bestWordScore})',
                ),
                const SizedBox(height: 6),
                _StatRow(
                  s.longestWord,
                  engine.stats.longestWord.isEmpty
                      ? '—'
                      : engine.stats.longestWord,
                ),
                const SizedBox(height: 6),
                _StatRow(s.totalWords, '${engine.stats.totalWordsSubmitted}'),
              ],
            ),
          ),
          if (engine.recentWords.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              s.recentWordsTitle,
              style: const TextStyle(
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
          Text(
            s.specialTilesTitle,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          _LegendTileRow(
            kind: TileKind.green,
            title: s.emeraldTitle,
            subtitle: s.emeraldSubtitle,
          ),
          _LegendTileRow(
            kind: TileKind.gold,
            title: s.goldTitle,
            subtitle: s.goldSubtitle,
          ),
          _LegendTileRow(
            kind: TileKind.sapphire,
            title: s.sapphireTitle,
            subtitle: s.sapphireSubtitle,
          ),
          _LegendTileRow(
            kind: TileKind.diamond,
            title: s.diamondTitle,
            subtitle: s.diamondSubtitle,
          ),
          _LegendTileRow(
            kind: TileKind.burning,
            title: s.burningTitle,
            subtitle: s.burningSubtitle,
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              s.tipsText,
              style: const TextStyle(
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
        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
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

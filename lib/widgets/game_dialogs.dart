import 'package:flutter/material.dart';
import '../engine/bookworm_engine.dart';
import '../models/language.dart';
import '../models/tile.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';

String _formatNumber(int value) {
  final str = value.toString();
  final buf = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    final posFromRight = str.length - i;
    if (i > 0 && posFromRight % 3 == 0) buf.write(',');
    buf.write(str[i]);
  }
  return buf.toString();
}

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

Future<void> showLevelUpDialog(
  BuildContext context, {
  required WordSubmissionResult result,
  required int currentScore,
  required AppStrings strings,
}) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      contentPadding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.emoji_events_rounded,
              color: AppColors.primary,
              size: 32,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            strings.levelUpTitle(result.newLevel),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            strings.levelUpSubtitle(result.previousLevel),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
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
                // Longest word highlight
                _HighlightCardRow(
                  icon: Icons.straighten_rounded,
                  iconColor: AppColors.sapphire,
                  iconBg: AppColors.sapphireSoft,
                  label: strings.levelLongestWordLabel,
                  word: result.levelLongestWord.isEmpty
                      ? '—'
                      : result.levelLongestWord,
                  badge: result.levelLongestWord.isEmpty
                      ? null
                      : strings.letterCountLabel(
                          result.levelLongestWord.length,
                        ),
                  badgeBg: AppColors.sapphireSoft,
                  badgeFg: AppColors.sapphireDark,
                ),
                const Divider(height: 18, color: AppColors.border),
                // Highest-scoring word highlight
                _HighlightCardRow(
                  icon: Icons.star_rounded,
                  iconColor: AppColors.goldDark,
                  iconBg: AppColors.goldSoft,
                  label: strings.levelHighestWordLabel,
                  word: result.levelBestWord.isEmpty
                      ? '—'
                      : result.levelBestWord,
                  badge: result.levelBestWordScore > 0
                      ? '+${_formatNumber(result.levelBestWordScore)}'
                      : null,
                  badgeBg: AppColors.successSoft,
                  badgeFg: AppColors.successDark,
                ),
                const Divider(height: 18, color: AppColors.border),
                _StatRow(
                  strings.currentScoreLabel,
                  _formatNumber(currentScore),
                  bold: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                strings.continuePlaying,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _HighlightCardRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String word;
  final String? badge;
  final Color badgeBg;
  final Color badgeFg;

  const _HighlightCardRow({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.word,
    required this.badge,
    required this.badgeBg,
    required this.badgeFg,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: iconColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                word,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        if (badge != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              badge!,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: badgeFg,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ],
    );
  }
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
                _StatRow(s.finalScore, _formatNumber(engine.score), bold: true),
                const Divider(height: 14, color: AppColors.border),
                _StatRow(s.levelReached, '${engine.level}'),
                const SizedBox(height: 6),
                _StatRow(s.wordsSpelled, '${engine.wordsMade}'),
                if (engine.sessionBestWord.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _StatRow(
                    s.bestWord,
                    '${engine.sessionBestWord} (+${_formatNumber(engine.sessionBestWordScore)})',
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
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _StatsAndRulesSheetBody(
      engine: engine,
      onToggleLanguage: () {
        Navigator.of(ctx).pop();
        onToggleLanguage();
      },
    ),
  );
}

class _StatsAndRulesSheetBody extends StatefulWidget {
  final BookwormEngine engine;
  final VoidCallback onToggleLanguage;

  const _StatsAndRulesSheetBody({
    required this.engine,
    required this.onToggleLanguage,
  });

  @override
  State<_StatsAndRulesSheetBody> createState() =>
      _StatsAndRulesSheetBodyState();
}

class _StatsAndRulesSheetBodyState extends State<_StatsAndRulesSheetBody> {
  int _mainTab = 0; // 0 = Hall of Fame, 1 = Tile Guide
  int _boardTab = 0; // 0 = High Scores, 1 = Longest Words, 2 = Best Words

  @override
  Widget build(BuildContext context) {
    final engine = widget.engine;
    final s = engine.strings;

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.48,
      maxChildSize: 0.94,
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
          const SizedBox(height: 14),
          // Header + language switch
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
                onPressed: widget.onToggleLanguage,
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
          // Main segmented tab: Hall of Fame | Tile Guide
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _SegmentTab(
                  label: s.tabHallOfFame,
                  icon: Icons.emoji_events_rounded,
                  selected: _mainTab == 0,
                  onTap: () => setState(() => _mainTab = 0),
                ),
                _SegmentTab(
                  label: s.tabTileGuide,
                  icon: Icons.auto_awesome_rounded,
                  selected: _mainTab == 1,
                  onTap: () => setState(() => _mainTab = 1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_mainTab == 0) ...[
            // Quick summary KPI strip
            Row(
              children: [
                _MiniKpiCard(
                  label: s.highScore,
                  value: _formatNumber(engine.stats.highScore),
                ),
                const SizedBox(width: 8),
                _MiniKpiCard(
                  label: s.highestLevel,
                  value: '${engine.stats.highestLevel}',
                ),
                const SizedBox(width: 8),
                _MiniKpiCard(
                  label: s.totalWords,
                  value: _formatNumber(engine.stats.totalWordsSubmitted),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Sub-tabs: High Scores | Longest Words | Best Words
            Row(
              children: [
                _SubPillTab(
                  label: s.subtabHighScores,
                  selected: _boardTab == 0,
                  onTap: () => setState(() => _boardTab = 0),
                ),
                const SizedBox(width: 6),
                _SubPillTab(
                  label: s.subtabLongestWords,
                  selected: _boardTab == 1,
                  onTap: () => setState(() => _boardTab = 1),
                ),
                const SizedBox(width: 6),
                _SubPillTab(
                  label: s.subtabBestWords,
                  selected: _boardTab == 2,
                  onTap: () => setState(() => _boardTab = 2),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_boardTab == 0)
              _HighScoresTable(engine: engine, strings: s)
            else if (_boardTab == 1)
              _WordLeaderboardTable(
                entries: engine.stats.topLongestWords,
                strings: s,
                emphasizeLength: true,
              )
            else
              _WordLeaderboardTable(
                entries: engine.stats.topScoringWords,
                strings: s,
                emphasizeLength: false,
              ),
            if (engine.recentWords.isNotEmpty) ...[
              const SizedBox(height: 18),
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
          ] else ...[
            Text(
              s.specialTilesTitle,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 10),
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
            const SizedBox(height: 12),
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
        ],
      ),
    );
  }
}

class _HighScoresTable extends StatelessWidget {
  final BookwormEngine engine;
  final AppStrings strings;

  const _HighScoresTable({
    required this.engine,
    required this.strings,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <_DisplayScoreRow>[
      for (final e in engine.stats.topScores)
        _DisplayScoreRow(entry: e, isLive: false),
    ];

    // Show the active in-progress run live in the table so the player sees their rank!
    if (!engine.isGameOver && engine.score > 0) {
      rows.add(
        _DisplayScoreRow(
          entry: HighScoreEntry(
            score: engine.score,
            level: engine.level,
            wordsMade: engine.wordsMade,
            dateIso: '',
          ),
          isLive: true,
        ),
      );
      rows.sort((a, b) => b.entry.score.compareTo(a.entry.score));
    }

    final display = rows.take(PlayerStats.maxTableEntries).toList();

    if (display.isEmpty) {
      return _EmptyLeaderboardCard(message: strings.emptyHighScores);
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: List.generate(display.length, (index) {
          final item = display[index];
          final entry = item.entry;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: item.isLive
                  ? AppColors.primarySoft.withValues(alpha: 0.7)
                  : null,
              border: index == display.length - 1
                  ? null
                  : const Border(bottom: BorderSide(color: AppColors.border)),
              borderRadius: BorderRadius.vertical(
                top: index == 0 ? const Radius.circular(15) : Radius.zero,
                bottom: index == display.length - 1
                    ? const Radius.circular(15)
                    : Radius.zero,
              ),
            ),
            child: Row(
              children: [
                _RankBadge(rank: index + 1),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            _formatNumber(entry.score),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          if (item.isLive) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                strings.currentGameBadge,
                                style: const TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 1),
                      Text(
                        entry.dateIso.isNotEmpty
                            ? '${strings.wordsCountShort(entry.wordsMade)} • ${entry.dateIso}'
                            : strings.wordsCountShort(entry.wordsMade),
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    strings.levelBadge(entry.level),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _DisplayScoreRow {
  final HighScoreEntry entry;
  final bool isLive;

  const _DisplayScoreRow({required this.entry, required this.isLive});
}

class _WordLeaderboardTable extends StatelessWidget {
  final List<WordRecordEntry> entries;
  final AppStrings strings;
  final bool emphasizeLength;

  const _WordLeaderboardTable({
    required this.entries,
    required this.strings,
    required this.emphasizeLength,
  });

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return _EmptyLeaderboardCard(message: strings.emptyWordsTable);
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: List.generate(entries.length, (index) {
          final entry = entries[index];
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              border: index == entries.length - 1
                  ? null
                  : const Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                _RankBadge(rank: index + 1),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.word,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        emphasizeLength
                            ? '+${_formatNumber(entry.points)}'
                            : strings.letterCountLabel(entry.length),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: emphasizeLength
                        ? AppColors.sapphireSoft
                        : AppColors.successSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    emphasizeLength
                        ? strings.letterCountLabel(entry.length)
                        : '+${_formatNumber(entry.points)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: emphasizeLength
                          ? AppColors.sapphireDark
                          : AppColors.successDark,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _RankBadge extends StatelessWidget {
  final int rank;

  const _RankBadge({required this.rank});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    if (rank == 1) {
      bg = AppColors.goldSoft;
      fg = AppColors.goldDark;
    } else if (rank == 2) {
      bg = const Color(0xFFE2E8F0);
      fg = const Color(0xFF334155);
    } else if (rank == 3) {
      bg = const Color(0xFFFFEDD5);
      fg = const Color(0xFF9A3412);
    } else {
      bg = AppColors.surface;
      fg = AppColors.textSecondary;
    }

    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$rank',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: fg,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _EmptyLeaderboardCard extends StatelessWidget {
  final String message;

  const _EmptyLeaderboardCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 13,
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? AppColors.primary : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color:
                        selected ? AppColors.textPrimary : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubPillTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SubPillTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniKpiCard extends StatelessWidget {
  final String label;
  final String value;

  const _MiniKpiCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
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

import 'package:flutter/material.dart';
import '../models/language.dart';
import '../models/tile.dart';
import '../theme/app_theme.dart';

class WordPreviewBar extends StatelessWidget {
  final String currentWord;
  final bool isValid;
  final ScoreBreakdown breakdown;
  final AppStrings strings;
  final String? feedbackMessage;
  final Color? feedbackColor;
  final VoidCallback? onTapSubmit;

  const WordPreviewBar({
    super.key,
    required this.currentWord,
    required this.isValid,
    required this.breakdown,
    required this.strings,
    this.feedbackMessage,
    this.feedbackColor,
    this.onTapSubmit,
  });

  String _formatMultiplier(double m) {
    if (m == m.roundToDouble()) return '${m.toInt()}×';
    return '${m.toStringAsFixed(1)}×';
  }

  Color _rewardColor(TileKind kind) {
    switch (kind) {
      case TileKind.green:
        return AppColors.success;
      case TileKind.gold:
        return AppColors.goldDark;
      case TileKind.sapphire:
        return AppColors.sapphire;
      case TileKind.diamond:
        return AppColors.diamond;
      case TileKind.normal:
      case TileKind.burning:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasWord = currentWord.isNotEmpty;

    return GestureDetector(
      onTap: isValid ? onTapSubmit : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: !hasWord
              ? AppColors.surface
              : isValid
                  ? AppColors.successSoft.withValues(alpha: 0.75)
                  : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: !hasWord
                ? AppColors.border
                : isValid
                    ? AppColors.success
                    : AppColors.primary.withValues(alpha: 0.35),
            width: isValid ? 1.6 : 1,
          ),
        ),
        child: hasWord
            ? Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          Text(
                            currentWord,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.6,
                              color: isValid
                                  ? AppColors.successDark
                                  : AppColors.textPrimary,
                            ),
                          ),
                          if (breakdown.bonusMultiplier > 1.0) ...[
                            const SizedBox(width: 8),
                            _TagChip(
                              label: _formatMultiplier(breakdown.bonusMultiplier),
                              bg: AppColors.goldSoft,
                              fg: AppColors.goldDark,
                            ),
                          ],
                          if (breakdown.isBonusWord) ...[
                            const SizedBox(width: 6),
                            _TagChip(
                              label: strings.bonusChip,
                              bg: AppColors.gold,
                              fg: Colors.white,
                            ),
                          ],
                          if (isValid && breakdown.spawnedBonusTile != null) ...[
                            const SizedBox(width: 6),
                            _TagChip(
                              label:
                                  '+${strings.tileDisplayName(breakdown.spawnedBonusTile!)}',
                              bg: _rewardColor(breakdown.spawnedBonusTile!)
                                  .withValues(alpha: 0.14),
                              fg: _rewardColor(breakdown.spawnedBonusTile!),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (isValid)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.success,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '+${breakdown.totalPoints}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    )
                  else
                    Text(
                      currentWord.length < 3
                          ? strings.tooShortHint
                          : strings.notAWordHint,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                ],
              )
            : Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: feedbackMessage != null
                      ? Text(
                          feedbackMessage!,
                          key: ValueKey(feedbackMessage),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: feedbackColor ?? AppColors.successDark,
                          ),
                        )
                      : Text(
                          strings.idlePrompt,
                          key: ValueKey('idle_hint_${strings.language.code}'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                ),
              ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;

  const _TagChip({
    required this.label,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }
}

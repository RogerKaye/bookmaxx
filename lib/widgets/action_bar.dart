import 'package:flutter/material.dart';
import '../models/language.dart';
import '../theme/app_theme.dart';

class ActionBar extends StatelessWidget {
  final bool hasSelection;
  final bool isValidWord;
  final int previewPoints;
  final int hintsRemaining;
  final int hintStage;
  final AppStrings strings;
  final VoidCallback onScramble;
  final VoidCallback onHint;
  final VoidCallback onSubmit;
  final VoidCallback onClear;

  const ActionBar({
    super.key,
    required this.hasSelection,
    required this.isValidWord,
    required this.previewPoints,
    required this.hintsRemaining,
    required this.hintStage,
    required this.strings,
    required this.onScramble,
    required this.onHint,
    required this.onSubmit,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final isStage1 = hintStage == 1;
    final isStage2 = hintStage >= 2;
    final hasHints = hintsRemaining > 0;

    return Row(
      children: [
        // Compact Scramble button
        SizedBox(
          height: 52,
          width: 60,
          child: OutlinedButton(
            onPressed: onScramble,
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.textPrimary,
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.shuffle_rounded, size: 17, color: AppColors.fire),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    strings.scramble,
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 7),
        // Two-stage earnable Hint button
        SizedBox(
          height: 52,
          width: 60,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: OutlinedButton(
                  onPressed: onHint,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: isStage1
                        ? AppColors.goldSoft
                        : (isStage2
                            ? AppColors.goldSoft.withValues(alpha: 0.55)
                            : AppColors.surface),
                    foregroundColor: isStage1 || hasHints
                        ? AppColors.textPrimary
                        : AppColors.textMuted,
                    side: BorderSide(
                      color: isStage1
                          ? AppColors.gold
                          : AppColors.border,
                      width: isStage1 ? 1.5 : 1,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isStage1 || isStage2
                            ? Icons.lightbulb_rounded
                            : Icons.lightbulb_outline_rounded,
                        size: 18,
                        color: isStage1 || hasHints
                            ? AppColors.goldDark
                            : AppColors.textMuted,
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          isStage1 ? strings.hintReveal : strings.hint,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                            color: isStage1
                                ? AppColors.goldDark
                                : (hasHints
                                    ? AppColors.textPrimary
                                    : AppColors.textMuted),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Charge count badge
              Positioned(
                right: -4,
                top: -4,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: hasHints ? AppColors.gold : AppColors.textMuted,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.background, width: 1.5),
                  ),
                  child: Text(
                    '$hintsRemaining',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.0,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // Primary Submit button
        Expanded(
          child: SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: isValidWord ? onSubmit : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.success,
                disabledBackgroundColor: AppColors.surfaceSubtle,
                foregroundColor: Colors.white,
                disabledForegroundColor: AppColors.textMuted,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                elevation: isValidWord ? 2 : 0,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isValidWord
                          ? Icons.check_circle_rounded
                          : Icons.spellcheck_rounded,
                      size: 18,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      isValidWord
                          ? strings.submitPoints(previewPoints)
                          : strings.submitWord,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Compact Clear selection button
        SizedBox(
          height: 52,
          width: 52,
          child: OutlinedButton(
            onPressed: hasSelection ? onClear : null,
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.textPrimary,
              disabledForegroundColor: AppColors.textMuted,
              side: BorderSide(
                color: hasSelection ? AppColors.border : AppColors.surfaceSubtle,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.close_rounded, size: 18),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    strings.clear,
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

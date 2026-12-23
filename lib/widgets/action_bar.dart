import 'package:flutter/material.dart';
import '../models/language.dart';
import '../theme/app_theme.dart';

class ActionBar extends StatelessWidget {
  final bool hasSelection;
  final bool isValidWord;
  final int previewPoints;
  final AppStrings strings;
  final VoidCallback onScramble;
  final VoidCallback onSubmit;
  final VoidCallback onClear;

  const ActionBar({
    super.key,
    required this.hasSelection,
    required this.isValidWord,
    required this.previewPoints,
    required this.strings,
    required this.onScramble,
    required this.onSubmit,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Compact Scramble button
        SizedBox(
          height: 52,
          width: 68,
          child: OutlinedButton(
            onPressed: onScramble,
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.textPrimary,
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.shuffle_rounded, size: 18, color: AppColors.fire),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    strings.scramble,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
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
                padding: const EdgeInsets.symmetric(horizontal: 12),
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
                      size: 19,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isValidWord
                          ? strings.submitPoints(previewPoints)
                          : strings.submitWord,
                      style: const TextStyle(
                        fontSize: 15,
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
        const SizedBox(width: 10),
        // Compact Clear selection button
        SizedBox(
          height: 52,
          width: 58,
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
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.close_rounded, size: 19),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    strings.clear,
                    style: const TextStyle(
                      fontSize: 10,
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

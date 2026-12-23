import 'package:flutter/material.dart';
import '../models/language.dart';
import '../theme/app_theme.dart';

class BonusWordBar extends StatelessWidget {
  final String bonusWord;
  final String currentWord;
  final AppStrings strings;

  const BonusWordBar({
    super.key,
    required this.bonusWord,
    required this.currentWord,
    required this.strings,
  });

  @override
  Widget build(BuildContext context) {
    final isFullMatch = currentWord == bonusWord && bonusWord.isNotEmpty;
    final prefixMatches =
        currentWord.isNotEmpty && bonusWord.startsWith(currentWord);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isFullMatch ? AppColors.goldSoft : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isFullMatch ? AppColors.gold : AppColors.border,
          width: isFullMatch ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.auto_awesome_rounded,
            size: 16,
            color: isFullMatch ? AppColors.goldDark : AppColors.gold,
          ),
          const SizedBox(width: 6),
          Text(
            strings.bonusLabel,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(bonusWord.length, (index) {
                  final ch = bonusWord[index];
                  final matched = prefixMatches && index < currentWord.length;
                  return Container(
                    width: 22,
                    height: 24,
                    margin: const EdgeInsets.only(right: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: matched
                          ? (isFullMatch ? AppColors.success : AppColors.gold)
                          : AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      ch,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: matched ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: isFullMatch ? AppColors.success : AppColors.goldSoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              isFullMatch ? strings.bonusMatchBadge : strings.bonusRewardBadge,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: isFullMatch ? Colors.white : AppColors.goldDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

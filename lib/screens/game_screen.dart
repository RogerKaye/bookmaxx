import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../engine/bookworm_engine.dart';
import '../models/language.dart';
import '../theme/app_theme.dart';
import '../widgets/action_bar.dart';
import '../widgets/bonus_word_bar.dart';
import '../widgets/game_board.dart';
import '../widgets/game_dialogs.dart';
import '../widgets/hud_header.dart';
import '../widgets/word_preview_bar.dart';

class GameScreen extends StatefulWidget {
  final BookwormEngine engine;

  const GameScreen({super.key, required this.engine});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  String? _feedbackMessage;
  Color? _feedbackColor;
  Timer? _feedbackTimer;

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    super.dispose();
  }

  void _showFeedback(String message, Color color) {
    _feedbackTimer?.cancel();
    setState(() {
      _feedbackMessage = message;
      _feedbackColor = color;
    });
    _feedbackTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _feedbackMessage = null;
        });
      }
    });
  }

  void _handleSubmit() {
    final result = widget.engine.submitCurrentWord();
    if (result == null) return;

    final s = widget.engine.strings;

    if (result.matchedBonusWord ||
        result.breakdown.spawnedBonusTile != null ||
        result.leveledUp) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.mediumImpact();
    }

    final parts = <String>[
      '${result.word} +${result.breakdown.totalPoints}',
    ];
    if (result.matchedBonusWord) {
      parts.add(s.feedbackBonusWord);
    } else if (result.breakdown.spawnedBonusTile != null) {
      parts.add(s.feedbackBonusTile(result.breakdown.spawnedBonusTile!));
    }
    if (result.burningCleared > 0) {
      parts.add(s.feedbackFireCooled);
    }
    if (result.leveledUp) {
      parts.add(s.feedbackLevelUp(result.newLevel));
    }
    if (result.hintEarned) {
      parts.add(s.feedbackHintEarned);
    }

    final color = result.matchedBonusWord
        ? AppColors.goldDark
        : result.leveledUp
            ? AppColors.primary
            : AppColors.successDark;
    _showFeedback(parts.join(' • '), color);

    if (result.triggeredGameOver && mounted) {
      Future.delayed(const Duration(milliseconds: 350), () {
        if (!mounted) return;
        showGameOverDialog(
          context,
          engine: widget.engine,
          onPlayAgain: () => widget.engine.startNewGame(
            recordPreviousAsPlayed: false,
          ),
        );
      });
    } else if (result.leveledUp && mounted) {
      Future.delayed(const Duration(milliseconds: 280), () {
        if (!mounted) return;
        showLevelUpDialog(
          context,
          result: result,
          currentScore: widget.engine.score,
          strings: widget.engine.strings,
        );
      });
    }
  }

  Future<void> _handleToggleLanguage() async {
    HapticFeedback.selectionClick();
    final nextLang = widget.engine.language.toggled;
    try {
      await widget.engine.setLanguage(nextLang);
      if (!mounted) return;
      _showFeedback(
        widget.engine.strings.feedbackSwitchedLanguage(nextLang),
        AppColors.primary,
      );
    } catch (e) {
      if (!mounted) return;
      _showFeedback('Switch failed: $e', AppColors.fireDark);
    }
  }

  void _handleHint() {
    final s = widget.engine.strings;
    final res = widget.engine.requestHint();
    switch (res) {
      case HintActionResult.stage1Shown:
        HapticFeedback.selectionClick();
        _showFeedback(s.feedbackHintStage1, AppColors.goldDark);
      case HintActionResult.stage2Revealed:
      case HintActionResult.alreadyRevealed:
        HapticFeedback.lightImpact();
        _showFeedback(s.feedbackHintStage2, AppColors.goldDark);
      case HintActionResult.noHintsLeft:
        HapticFeedback.lightImpact();
        _showFeedback(s.feedbackNoHintsLeft, AppColors.textSecondary);
      case HintActionResult.noWordsFound:
        HapticFeedback.lightImpact();
        _showFeedback(s.feedbackNoWordsFound, AppColors.fireDark);
    }
  }

  Future<void> _handleScramble() async {
    final s = widget.engine.strings;
    final confirmed = await showScrambleConfirmDialog(
      context,
      level: widget.engine.level,
      strings: s,
    );
    if (!confirmed || !mounted) return;

    HapticFeedback.mediumImpact();
    final firesAdded = widget.engine.scrambleBoard();
    _showFeedback(s.feedbackScrambled(firesAdded), AppColors.fireDark);
  }

  Future<void> _handleNewGame() async {
    final s = widget.engine.strings;
    if (widget.engine.wordsMade == 0) {
      widget.engine.startNewGame(recordPreviousAsPlayed: false);
      return;
    }
    final confirmed = await showNewGameConfirmDialog(context, strings: s);
    if (!confirmed || !mounted) return;
    widget.engine.startNewGame();
    _showFeedback(s.feedbackFreshBoard, AppColors.primary);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: widget.engine,
          builder: (context, _) {
            final engine = widget.engine;
            final s = engine.strings;
            final breakdown = engine.currentScoreBreakdown;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  child: Column(
                    children: [
                      HudHeader(
                        score: engine.score,
                        highScore: engine.stats.highScore,
                        level: engine.level,
                        levelProgress: engine.levelProgress,
                        hasDangerFire: engine.hasDangerBurningTile,
                        strings: s,
                        isSwitchingLanguage: engine.isSwitchingLanguage,
                        onToggleLanguage: _handleToggleLanguage,
                        onOpenStats: () => showStatsAndRulesSheet(
                          context,
                          engine,
                          onToggleLanguage: _handleToggleLanguage,
                        ),
                        onRequestNewGame: _handleNewGame,
                      ),
                      const SizedBox(height: 8),
                      BonusWordBar(
                        bonusWord: engine.bonusWord,
                        currentWord: engine.currentWord,
                        strings: s,
                      ),
                      const SizedBox(height: 8),
                      WordPreviewBar(
                        currentWord: engine.currentWord,
                        isValid: engine.isCurrentWordValid,
                        breakdown: breakdown,
                        strings: s,
                        feedbackMessage: _feedbackMessage,
                        feedbackColor: _feedbackColor,
                        onTapSubmit: _handleSubmit,
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: GameBoard(
                          engine: engine,
                          onSubmitWord: _handleSubmit,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ActionBar(
                        hasSelection: engine.selected.isNotEmpty,
                        isValidWord: engine.isCurrentWordValid,
                        previewPoints: breakdown.totalPoints,
                        hintsRemaining: engine.hintsRemaining,
                        hintStage: engine.hintStage,
                        strings: s,
                        onScramble: _handleScramble,
                        onHint: _handleHint,
                        onSubmit: _handleSubmit,
                        onClear: () {
                          HapticFeedback.lightImpact();
                          engine.clearSelection();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

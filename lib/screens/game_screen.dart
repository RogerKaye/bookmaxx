import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../engine/bookworm_engine.dart';
import '../models/tile.dart';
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
      parts.add('BONUS WORD!');
    } else if (result.breakdown.spawnedBonusTile != null) {
      parts.add('${result.breakdown.spawnedBonusTile!.displayName} tile!');
    }
    if (result.burningCleared > 0) {
      parts.add('Fire cooled!');
    }
    if (result.leveledUp) {
      parts.add('Level ${result.newLevel}!');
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
    }
  }

  Future<void> _handleScramble() async {
    final confirmed = await showScrambleConfirmDialog(
      context,
      level: widget.engine.level,
    );
    if (!confirmed || !mounted) return;

    HapticFeedback.mediumImpact();
    final firesAdded = widget.engine.scrambleBoard();
    _showFeedback(
      'Board scrambled • $firesAdded fire ${firesAdded == 1 ? 'tile' : 'tiles'} ignited',
      AppColors.fireDark,
    );
  }

  Future<void> _handleNewGame() async {
    if (widget.engine.wordsMade == 0) {
      widget.engine.startNewGame(recordPreviousAsPlayed: false);
      return;
    }
    final confirmed = await showNewGameConfirmDialog(context);
    if (!confirmed || !mounted) return;
    widget.engine.startNewGame();
    _showFeedback('Fresh board ready!', AppColors.primary);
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
                        onOpenStats: () =>
                            showStatsAndRulesSheet(context, engine),
                        onRequestNewGame: _handleNewGame,
                      ),
                      const SizedBox(height: 8),
                      BonusWordBar(
                        bonusWord: engine.bonusWord,
                        currentWord: engine.currentWord,
                      ),
                      const SizedBox(height: 8),
                      WordPreviewBar(
                        currentWord: engine.currentWord,
                        isValid: engine.isCurrentWordValid,
                        breakdown: breakdown,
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
                        onScramble: _handleScramble,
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

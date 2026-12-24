import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../engine/bookworm_engine.dart';
import '../models/tile.dart';
import '../theme/app_theme.dart';
import 'tile_effects.dart';

class GameBoard extends StatefulWidget {
  final BookwormEngine engine;
  final VoidCallback onSubmitWord;

  const GameBoard({
    super.key,
    required this.engine,
    required this.onSubmitWord,
  });

  @override
  State<GameBoard> createState() => _GameBoardState();
}

class _GameBoardState extends State<GameBoard>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _fxController;

  int _lastSeenBurnSeq = 0;
  final List<ConsumedTileEvent> _activeConsumeEffects = [];

  GridPos? _pendingTapOnSelected;
  GridPos? _lastVisitedPos;
  bool _didDragAcrossTiles = false;
  DateTime? _lastTapTime;
  GridPos? _lastTappedPos;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..repeat(reverse: true);

    // Smooth continuous clock for burning sparks & diamond sparkles
    _fxController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();

    _lastSeenBurnSeq = widget.engine.burnConsumeSeq;
    widget.engine.addListener(_onEngineChanged);
  }

  @override
  void didUpdateWidget(covariant GameBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.engine != widget.engine) {
      oldWidget.engine.removeListener(_onEngineChanged);
      _lastSeenBurnSeq = widget.engine.burnConsumeSeq;
      widget.engine.addListener(_onEngineChanged);
    }
  }

  void _onEngineChanged() {
    final seq = widget.engine.burnConsumeSeq;
    if (seq != _lastSeenBurnSeq) {
      _lastSeenBurnSeq = seq;
      final consumed = widget.engine.lastConsumedTiles;
      if (consumed.isNotEmpty && mounted) {
        setState(() {
          _activeConsumeEffects.addAll(consumed);
        });
      }
    }
  }

  @override
  void dispose() {
    widget.engine.removeListener(_onEngineChanged);
    _pulseController.dispose();
    _fxController.dispose();
    super.dispose();
  }

  /// Computes layout metrics for the 7-column (7/8 staggered) grid.
  _BoardMetrics _computeMetrics(Size available) {
    const cols = BookwormEngine.numCols;
    const maxRows = 8;
    const gapRatio = 0.095;

    final maxTileW = available.width / (cols + (cols - 1) * gapRatio);
    final maxTileH = available.height / (maxRows + (maxRows - 1) * gapRatio);
    final tileSize = min(maxTileW, maxTileH).clamp(28.0, 68.0);
    final gap = tileSize * gapRatio;

    final boardW = cols * tileSize + (cols - 1) * gap;
    final boardH = maxRows * tileSize + (maxRows - 1) * gap;
    final originX = (available.width - boardW) / 2;
    final originY = (available.height - boardH) / 2;

    return _BoardMetrics(
      tileSize: tileSize,
      gap: gap,
      boardW: boardW,
      boardH: boardH,
      originX: originX,
      originY: originY,
    );
  }

  Offset _tileTopLeft(GridPos pos, _BoardMetrics m) {
    final step = m.tileSize + m.gap;
    final x = m.originX + pos.col * step;
    final staggerOffset = pos.col.isEven ? step * 0.5 : 0.0;
    final y = m.originY + pos.row * step + staggerOffset;
    return Offset(x, y);
  }

  Offset _tileCenter(GridPos pos, _BoardMetrics m) {
    final tl = _tileTopLeft(pos, m);
    return Offset(tl.dx + m.tileSize / 2, tl.dy + m.tileSize / 2);
  }

  GridPos? _hitTest(Offset localPos, _BoardMetrics m, {required bool isDrag}) {
    final hitRadius = isDrag ? m.tileSize * 0.43 : m.tileSize * 0.52;
    final hitRadiusSq = hitRadius * hitRadius;

    GridPos? best;
    var bestDistSq = double.infinity;

    for (var col = 0; col < BookwormEngine.numCols; col++) {
      final rows = BookwormEngine.rowsInCol(col);
      for (var row = 0; row < rows; row++) {
        final pos = GridPos(col, row);
        final center = _tileCenter(pos, m);
        final dx = localPos.dx - center.dx;
        final dy = localPos.dy - center.dy;
        final distSq = dx * dx + dy * dy;
        if (distSq <= hitRadiusSq && distSq < bestDistSq) {
          bestDistSq = distSq;
          best = pos;
        }
      }
    }
    return best;
  }

  void _handlePointerDown(PointerDownEvent event, _BoardMetrics m) {
    if (widget.engine.isGameOver) return;
    final pos = _hitTest(event.localPosition, m, isDrag: false);
    _pendingTapOnSelected = null;
    _lastVisitedPos = pos;
    _didDragAcrossTiles = false;

    if (pos == null) return;

    final selected = widget.engine.selected;
    if (selected.contains(pos)) {
      _pendingTapOnSelected = pos;
    } else {
      final changed = widget.engine.tapTile(pos);
      if (changed) {
        HapticFeedback.selectionClick();
      }
    }
  }

  void _handlePointerMove(PointerMoveEvent event, _BoardMetrics m) {
    if (widget.engine.isGameOver) return;
    final pos = _hitTest(event.localPosition, m, isDrag: true);
    if (pos == null || pos == _lastVisitedPos) return;

    _lastVisitedPos = pos;
    _didDragAcrossTiles = true;
    _pendingTapOnSelected = null;

    final changed = widget.engine.dragEnterTile(pos);
    if (changed) {
      HapticFeedback.selectionClick();
    }
  }

  void _handlePointerUp(PointerUpEvent event, _BoardMetrics m) {
    if (widget.engine.isGameOver) return;
    final pending = _pendingTapOnSelected;
    _pendingTapOnSelected = null;
    _lastVisitedPos = null;

    if (!_didDragAcrossTiles && pending != null) {
      final now = DateTime.now();
      final selected = widget.engine.selected;

      final isQuickRepeatOnLast = selected.isNotEmpty &&
          selected.last == pending &&
          _lastTappedPos == pending &&
          _lastTapTime != null &&
          now.difference(_lastTapTime!).inMilliseconds < 380;

      if (isQuickRepeatOnLast && widget.engine.isCurrentWordValid) {
        _lastTapTime = null;
        _lastTappedPos = null;
        widget.onSubmitWord();
        return;
      }

      _lastTapTime = now;
      _lastTappedPos = pending;
      final changed = widget.engine.tapTile(pending);
      if (changed) {
        HapticFeedback.selectionClick();
      }
    } else if (!_didDragAcrossTiles) {
      final pos = _hitTest(event.localPosition, m, isDrag: false);
      if (pos != null) {
        _lastTapTime = DateTime.now();
        _lastTappedPos = pos;
      }
    }
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    _pendingTapOnSelected = null;
    _lastVisitedPos = null;
    _didDragAcrossTiles = false;
  }

  @override
  Widget build(BuildContext context) {
    final engine = widget.engine;
    if (!engine.hasBoard) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final metrics = _computeMetrics(constraints.biggest);
        final selected = engine.selected;
        final selectedIndexByPos = <GridPos, int>{
          for (var i = 0; i < selected.length; i++) selected[i]: i,
        };
        final selectedCenters =
            selected.map((p) => _tileCenter(p, metrics)).toList();

        final hintPositions = engine.visibleHintPositions;
        final hintIndexByPos = <GridPos, int>{
          for (var i = 0; i < hintPositions.length; i++) hintPositions[i]: i,
        };
        final hintCenters =
            hintPositions.map((p) => _tileCenter(p, metrics)).toList();

        final tileWidgets = <Widget>[];
        for (var col = 0; col < BookwormEngine.numCols; col++) {
          final rows = BookwormEngine.rowsInCol(col);
          for (var row = 0; row < rows; row++) {
            final pos = GridPos(col, row);
            final tile = engine.columns[col][row];
            final topLeft = _tileTopLeft(pos, metrics);
            final selIndex = selectedIndexByPos[pos];
            final isSelected = selIndex != null;
            final hintIdx = hintIndexByPos[pos];
            final isDangerBottom = tile.kind == TileKind.burning &&
                row == rows - 1 &&
                !tile.justSpawned;

            tileWidgets.add(
              AnimatedPositioned(
                key: ValueKey<int>(tile.id),
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                left: topLeft.dx,
                top: topLeft.dy,
                width: metrics.tileSize,
                height: metrics.tileSize,
                child: _TileView(
                  tile: tile,
                  tileSize: metrics.tileSize,
                  isSelected: isSelected,
                  selectionStep: selIndex != null ? selIndex + 1 : null,
                  hintStep: hintIdx != null ? hintIdx + 1 : null,
                  isDangerBottom: isDangerBottom,
                  pulse: _pulseController,
                  fx: _fxController,
                ),
              ),
            );
          }
        }

        // Fire-consume burst overlays right at each consumed tile's slot
        final consumeOverlays = _activeConsumeEffects.map((event) {
          final tl = _tileTopLeft(event.pos, metrics);
          return Positioned(
            key: ValueKey<String>('consume_${event.eventId}'),
            left: tl.dx,
            top: tl.dy,
            width: metrics.tileSize,
            height: metrics.tileSize,
            child: ConsumedTileOverlay(
              event: event,
              tileSize: metrics.tileSize,
              onComplete: () {
                if (!mounted) return;
                setState(() {
                  _activeConsumeEffects.removeWhere(
                    (e) => e.eventId == event.eventId,
                  );
                });
              },
            ),
          );
        }).toList();

        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _handlePointerDown(e, metrics),
          onPointerMove: (e) => _handlePointerMove(e, metrics),
          onPointerUp: (e) => _handlePointerUp(e, metrics),
          onPointerCancel: _handlePointerCancel,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Subtle board backdrop card
              Positioned(
                left: metrics.originX - 8,
                top: metrics.originY - 8,
                width: metrics.boardW + 16,
                height: metrics.boardH + 16,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                ),
              ),
              // Golden hint path guide under tiles (Stage 2 full reveal)
              if (hintCenters.length >= 2)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _HintPathPainter(
                        points: hintCenters,
                        strokeWidth: max(4.5, metrics.tileSize * 0.12),
                      ),
                    ),
                  ),
                ),
              // Connector line under tiles
              if (selectedCenters.length >= 2)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _SelectionPathPainter(
                        points: selectedCenters,
                        strokeWidth: max(5.0, metrics.tileSize * 0.14),
                        isValid: engine.isCurrentWordValid,
                      ),
                    ),
                  ),
                ),
              ...tileWidgets,
              ...consumeOverlays,
            ],
          ),
        );
      },
    );
  }
}

class _BoardMetrics {
  final double tileSize;
  final double gap;
  final double boardW;
  final double boardH;
  final double originX;
  final double originY;

  const _BoardMetrics({
    required this.tileSize,
    required this.gap,
    required this.boardW,
    required this.boardH,
    required this.originX,
    required this.originY,
  });
}

class _TileView extends StatelessWidget {
  final BoardTile tile;
  final double tileSize;
  final bool isSelected;
  final int? selectionStep;
  final int? hintStep;
  final bool isDangerBottom;
  final Animation<double> pulse;
  final Animation<double> fx;

  const _TileView({
    required this.tile,
    required this.tileSize,
    required this.isSelected,
    required this.selectionStep,
    required this.hintStep,
    required this.isDangerBottom,
    required this.pulse,
    required this.fx,
  });

  @override
  Widget build(BuildContext context) {
    final style = TileVisualStyle.resolve(
      kind: tile.kind,
      isSelected: isSelected,
      isDangerBottom: isDangerBottom,
    );

    final radius = tileSize * 0.24;
    final letterSize =
        tile.letter.length > 1 ? tileSize * 0.38 : tileSize * 0.45;
    final pointSize = max(9.0, tileSize * 0.19);
    final badgeFontSize = max(7.5, tileSize * 0.165);

    Widget buildBody(double pulseVal, double fxVal) {
      final isHinted = hintStep != null && !isSelected;
      final glowAlpha = isDangerBottom
          ? 0.28 + pulseVal * 0.35
          : (tile.kind == TileKind.burning ? 0.14 + pulseVal * 0.16 : 0.0);

      return AnimatedScale(
        scale: isSelected ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Container(
          decoration: BoxDecoration(
            color: style.fill,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: isHinted ? AppColors.gold : style.border,
              width: isHinted
                  ? 2.2
                  : (isSelected || tile.kind != TileKind.normal ? 1.6 : 1.1),
            ),
            boxShadow: [
              // Crisp tactile bottom lip
              BoxShadow(
                color: style.bottomLip.withValues(alpha: isSelected ? 0.45 : 0.7),
                offset: Offset(0, isSelected ? 1.5 : 3),
                blurRadius: 0,
              ),
              if (glowAlpha > 0)
                BoxShadow(
                  color: AppColors.fire.withValues(alpha: glowAlpha),
                  blurRadius: isDangerBottom ? 12 : 7,
                  spreadRadius: isDangerBottom ? 1.5 : 0.5,
                ),
              if (isHinted)
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: 0.32 + pulseVal * 0.32),
                  blurRadius: 10,
                  spreadRadius: 1.2,
                ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Main letter
              Center(
                child: Padding(
                  padding: EdgeInsets.only(bottom: tileSize * 0.04),
                  child: Text(
                    tile.letter,
                    style: TextStyle(
                      fontSize: letterSize,
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                      letterSpacing: tile.letter.length > 1 ? -0.5 : 0,
                      color: style.letterColor,
                    ),
                  ),
                ),
              ),
              // Top-left bonus multiplier badge or fire icon
              if (tile.kind.isBonus)
                Positioned(
                  left: tileSize * 0.08,
                  top: tileSize * 0.07,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: max(3.0, tileSize * 0.07),
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: style.badgeBg,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      tile.kind.badgeLabel,
                      style: TextStyle(
                        fontSize: badgeFontSize,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                        color: style.badgeFg,
                      ),
                    ),
                  ),
                )
              else if (tile.kind == TileKind.burning)
                Positioned(
                  left: tileSize * 0.07,
                  top: tileSize * 0.06,
                  child: Icon(
                    Icons.local_fire_department_rounded,
                    size: max(11.0, tileSize * 0.25),
                    color: isSelected || isDangerBottom
                        ? const Color(0xFFFFEDD5)
                        : AppColors.fire,
                  ),
                ),
              // Bottom-right letter point value
              Positioned(
                right: tileSize * 0.11,
                bottom: tileSize * 0.07,
                child: Text(
                  '${tile.points}',
                  style: TextStyle(
                    fontSize: pointSize,
                    fontWeight: FontWeight.w700,
                    height: 1.0,
                    color: style.pointsColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              // Subtle top-right order indicator when selected, or golden hint step badge
              if (isSelected && selectionStep != null)
                Positioned(
                  right: tileSize * 0.09,
                  top: tileSize * 0.07,
                  child: Text(
                    '$selectionStep',
                    style: TextStyle(
                      fontSize: max(8.0, tileSize * 0.17),
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                      color: style.pointsColor,
                    ),
                  ),
                )
              else if (hintStep != null)
                Positioned(
                  right: tileSize * 0.06,
                  top: tileSize * 0.05,
                  child: Container(
                    width: max(14.0, tileSize * 0.28),
                    height: max(14.0, tileSize * 0.28),
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.gold,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$hintStep',
                      style: TextStyle(
                        fontSize: max(8.5, tileSize * 0.17),
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              // Tasteful prismatic sheen + star glints on Diamond tiles
              if (tile.kind == TileKind.diamond)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: DiamondSparklePainter(
                        progress: fxVal,
                        seed: tile.id,
                        cornerRadius: radius,
                      ),
                    ),
                  ),
                ),
              // Rising ember sparks on Burning tiles
              if (tile.kind == TileKind.burning)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: BurningSparksPainter(
                        progress: fxVal,
                        seed: tile.id,
                        isDanger: isDangerBottom,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    if (tile.kind == TileKind.burning) {
      return AnimatedBuilder(
        animation: Listenable.merge([pulse, fx]),
        builder: (_, __) => buildBody(pulse.value, fx.value),
      );
    }
    if (tile.kind == TileKind.diamond) {
      return AnimatedBuilder(
        animation: hintStep != null ? Listenable.merge([pulse, fx]) : fx,
        builder: (_, __) => buildBody(pulse.value, fx.value),
      );
    }
    if (hintStep != null && !isSelected) {
      return AnimatedBuilder(
        animation: pulse,
        builder: (_, __) => buildBody(pulse.value, 0.0),
      );
    }
    return buildBody(0.0, 0.0);
  }
}

class _SelectionPathPainter extends CustomPainter {
  final List<Offset> points;
  final double strokeWidth;
  final bool isValid;

  _SelectionPathPainter({
    required this.points,
    required this.strokeWidth,
    required this.isValid,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    final color = isValid
        ? AppColors.success.withValues(alpha: 0.45)
        : AppColors.primary.withValues(alpha: 0.35);

    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SelectionPathPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.isValid != isValid ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class _HintPathPainter extends CustomPainter {
  final List<Offset> points;
  final double strokeWidth;

  _HintPathPainter({
    required this.points,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    final paint = Paint()
      ..color = AppColors.gold.withValues(alpha: 0.42)
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _HintPathPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

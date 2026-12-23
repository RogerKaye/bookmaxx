import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../engine/bookworm_engine.dart';
import '../models/tile.dart';
import '../theme/app_theme.dart';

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
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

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
  }

  @override
  void dispose() {
    _pulseController.dispose();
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
    // Tighter circular hit zone during drag prevents accidental corner clips
    // when swiping diagonally between hexagonal neighbors.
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
      // Wait for pointerUp to decide if it's a backtrack tap, double-tap submit,
      // or the start of a drag extending from the last tile.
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

      // Double-tapping the final tile of a valid word submits immediately!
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

        // Build all 52 tiles as AnimatedPositioned widgets keyed by tile.id
        // so tiles smoothly cascade downward when words are cleared.
        final tileWidgets = <Widget>[];
        for (var col = 0; col < BookwormEngine.numCols; col++) {
          final rows = BookwormEngine.rowsInCol(col);
          for (var row = 0; row < rows; row++) {
            final pos = GridPos(col, row);
            final tile = engine.columns[col][row];
            final topLeft = _tileTopLeft(pos, metrics);
            final selIndex = selectedIndexByPos[pos];
            final isSelected = selIndex != null;
            final isDangerBottom =
                tile.kind == TileKind.burning && row == rows - 1 && !tile.justSpawned;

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
                  isDangerBottom: isDangerBottom,
                  pulse: _pulseController,
                ),
              ),
            );
          }
        }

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
  final bool isDangerBottom;
  final Animation<double> pulse;

  const _TileView({
    required this.tile,
    required this.tileSize,
    required this.isSelected,
    required this.selectionStep,
    required this.isDangerBottom,
    required this.pulse,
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

    Widget buildBody(double pulseVal) {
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
              color: style.border,
              width: isSelected || tile.kind != TileKind.normal ? 1.6 : 1.1,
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
            ],
          ),
          child: Stack(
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
              // Subtle top-right order indicator when selected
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
                ),
            ],
          ),
        ),
      );
    }

    if (tile.kind == TileKind.burning) {
      return AnimatedBuilder(
        animation: pulse,
        builder: (_, __) => buildBody(pulse.value),
      );
    }
    return buildBody(0.0);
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

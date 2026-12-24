import 'dart:math';
import 'package:flutter/material.dart';
import '../models/tile.dart';
import '../theme/app_theme.dart';

/// Subtle animated ember sparks rising off a burning tile.
class BurningSparksPainter extends CustomPainter {
  final double progress; // 0..1 continuous loop
  final int seed;
  final bool isDanger;

  const BurningSparksPainter({
    required this.progress,
    required this.seed,
    required this.isDanger,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final sparkCount = isDanger ? 9 : 6;
    final rng = Random(seed * 31 + 17);

    for (var i = 0; i < sparkCount; i++) {
      final basePhase = rng.nextDouble();
      final speed = 1.0 + rng.nextDouble() * 0.6;
      final t = (progress * speed + basePhase) % 1.0;

      // Fade in quickly, fade out smoothly as spark rises
      final alpha = t < 0.15
          ? (t / 0.15)
          : (1.0 - ((t - 0.15) / 0.85)).clamp(0.0, 1.0);
      if (alpha <= 0.02) continue;

      final startX = size.width * (0.14 + rng.nextDouble() * 0.72);
      final swayAmp = size.width * (0.04 + rng.nextDouble() * 0.05);
      final swayFreq = 2.0 * pi * (1.0 + rng.nextDouble());
      final x = startX + sin(t * swayFreq + i) * swayAmp;

      final startY = size.height * (0.18 + rng.nextDouble() * 0.45);
      final rise = size.height * (isDanger ? 0.58 : 0.44);
      final y = startY - t * rise;

      final radius = (size.width * (isDanger ? 0.044 : 0.036)) *
          (0.65 + 0.35 * (1.0 - t));

      // Color shifts from bright gold -> warm orange -> fiery red
      final Color coreColor;
      if (t < 0.35) {
        coreColor = Color.lerp(
          const Color(0xFFFEF08A),
          const Color(0xFFFB923C),
          t / 0.35,
        )!;
      } else {
        coreColor = Color.lerp(
          const Color(0xFFFB923C),
          const Color(0xFFEF4444),
          (t - 0.35) / 0.65,
        )!;
      }

      // Soft warm glow
      final glowPaint = Paint()
        ..color = coreColor.withValues(alpha: alpha * 0.42)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
      canvas.drawCircle(Offset(x, y), radius * 1.9, glowPaint);

      // Crisp bright spark core
      final corePaint = Paint()..color = coreColor.withValues(alpha: alpha * 0.95);
      canvas.drawCircle(Offset(x, y), radius, corePaint);
    }
  }

  @override
  bool shouldRepaint(covariant BurningSparksPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isDanger != isDanger ||
        oldDelegate.seed != seed;
  }
}

/// Tasteful prismatic sheen + delicate twinkling 4-point star glints for Diamond tiles.
class DiamondSparklePainter extends CustomPainter {
  final double progress; // 0..1 continuous loop (~3.2s cycle)
  final int seed;
  final double cornerRadius;

  const DiamondSparklePainter({
    required this.progress,
    required this.seed,
    required this.cornerRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rng = Random(seed * 73 + 11);
    final phaseOffset = rng.nextDouble();
    final p = (progress + phaseOffset) % 1.0;

    // 1. Subtle periodic diagonal sheen sweep across the clipped tile face
    if (p < 0.34) {
      final sweepT = Curves.easeInOut.transform(p / 0.34);
      final rrect = RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(cornerRadius),
      );
      canvas.save();
      canvas.clipRRect(rrect);

      final diag = size.width * 2.2;
      final cx = -size.width * 0.6 + sweepT * diag;
      final bandW = size.width * 0.34;

      final sheenRect = Rect.fromLTWH(cx - bandW, -size.height * 0.4, bandW * 2, size.height * 1.8);
      final sheenPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.0),
            const Color(0xFFE0F2FE).withValues(alpha: 0.32),
            Colors.white.withValues(alpha: 0.52),
            const Color(0xFFDDD6FE).withValues(alpha: 0.25),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.32, 0.5, 0.68, 1.0],
        ).createShader(sheenRect);

      canvas.translate(cx, size.height * 0.5);
      canvas.rotate(-0.48);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: bandW,
          height: size.height * 2.0,
        ),
        sheenPaint,
      );
      canvas.restore();
    }

    // 2. Three delicate twinkling 4-point star glints at tastefully spaced spots
    const spots = [
      Offset(0.82, 0.20),
      Offset(0.20, 0.78),
      Offset(0.68, 0.76),
    ];
    const phases = [0.06, 0.42, 0.74];
    const sizes = [0.135, 0.105, 0.095];

    for (var i = 0; i < spots.length; i++) {
      final local = (p - phases[i] + 1.0) % 1.0;
      // Twinkle lasts 26% of the cycle so it feels airy and refined
      if (local > 0.26) continue;
      final twinkle = sin((local / 0.26) * pi); // 0 -> 1 -> 0
      final scale = Curves.easeOut.transform(twinkle);
      final center = Offset(
        size.width * spots[i].dx,
        size.height * spots[i].dy,
      );
      final arm = size.width * sizes[i] * scale;
      if (arm < 1.0) continue;

      final angle = (local / 0.26) * 0.35;
      _drawFourPointStar(canvas, center, arm, angle, twinkle);
    }
  }

  void _drawFourPointStar(
    Canvas canvas,
    Offset center,
    double arm,
    double rotation,
    double intensity,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    // Soft prismatic halo
    final haloPaint = Paint()
      ..color = const Color(0xFF8B5CF6).withValues(alpha: intensity * 0.32)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2);
    canvas.drawCircle(Offset.zero, arm * 0.55, haloPaint);

    // Crisp 4-point diamond star
    final inner = arm * 0.22;
    final path = Path()
      ..moveTo(0, -arm)
      ..quadraticBezierTo(inner * 0.4, -inner * 0.4, arm, 0)
      ..quadraticBezierTo(inner * 0.4, inner * 0.4, 0, arm)
      ..quadraticBezierTo(-inner * 0.4, inner * 0.4, -arm, 0)
      ..quadraticBezierTo(-inner * 0.4, -inner * 0.4, 0, -arm)
      ..close();

    final starPaint = Paint()
      ..color = Colors.white.withValues(alpha: (intensity * 0.95).clamp(0.0, 1.0));
    canvas.drawPath(path, starPaint);

    // Tiny bright center dot
    final dotPaint = Paint()
      ..color = const Color(0xFFE0F2FE).withValues(alpha: intensity * 0.9);
    canvas.drawCircle(Offset.zero, arm * 0.16, dotPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant DiamondSparklePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.seed != seed;
  }
}

/// One-shot "consume" animation played when a burning tile burns through
/// and destroys the tile directly below it.
class ConsumedTileOverlay extends StatefulWidget {
  final ConsumedTileEvent event;
  final double tileSize;
  final VoidCallback onComplete;

  const ConsumedTileOverlay({
    super.key,
    required this.event,
    required this.tileSize,
    required this.onComplete,
  });

  @override
  State<ConsumedTileOverlay> createState() => _ConsumedTileOverlayState();
}

class _ConsumedTileOverlayState extends State<ConsumedTileOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    )
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onComplete();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tileSize = widget.tileSize;
    final radius = tileSize * 0.24;
    final letterSize = widget.event.letter.length > 1
        ? tileSize * 0.36
        : tileSize * 0.44;

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;

          // Tile ghost chars, shrinks, and dissolves during first 55% of animation
          final tilePhase = (t / 0.55).clamp(0.0, 1.0);
          final tileOpacity = (1.0 - Curves.easeIn.transform(tilePhase))
              .clamp(0.0, 1.0);
          final tileScale = 1.0 - 0.26 * Curves.easeInCubic.transform(tilePhase);

          final charFill = Color.lerp(
            const Color(0xFFFFEDD5),
            const Color(0xFFDC2626),
            Curves.easeOut.transform(tilePhase),
          )!;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              // Charred & engulfed victim tile shrinking as the fire consumes it
              if (tileOpacity > 0.01)
                Opacity(
                  opacity: tileOpacity,
                  child: Transform.scale(
                    scale: tileScale,
                    child: Container(
                      width: tileSize,
                      height: tileSize,
                      decoration: BoxDecoration(
                        color: charFill,
                        borderRadius: BorderRadius.circular(radius),
                        border: Border.all(
                          color: const Color(0xFFFB923C),
                          width: 2.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.fire
                                .withValues(alpha: tileOpacity * 0.65),
                            blurRadius: 14,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(radius - 1),
                        child: Stack(
                          children: [
                            Center(
                              child: Text(
                                widget.event.letter,
                                style: TextStyle(
                                  fontSize: letterSize,
                                  fontWeight: FontWeight.w800,
                                  color: Color.lerp(
                                    AppColors.textPrimary,
                                    const Color(0xFFFEF08A),
                                    tilePhase,
                                  ),
                                ),
                              ),
                            ),
                            // Flame curtain sweeping top-to-bottom as fire eats the tile
                            Positioned(
                              left: 0,
                              right: 0,
                              top: 0,
                              height: tileSize *
                                  Curves.easeOut.transform(tilePhase),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      const Color(0xFFEF4444)
                                          .withValues(alpha: 0.85),
                                      const Color(0xFFF97316)
                                          .withValues(alpha: 0.72),
                                      const Color(0xFFFEF08A)
                                          .withValues(alpha: 0.55),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              // Burst of fiery embers & scorch ring radiating outward/upward
              Positioned.fill(
                child: CustomPaint(
                  painter: _ConsumeBurstPainter(
                    progress: t,
                    seed: widget.event.eventId,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ConsumeBurstPainter extends CustomPainter {
  final double progress;
  final int seed;

  const _ConsumeBurstPainter({
    required this.progress,
    required this.seed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Quick expanding heat ring
    if (progress < 0.65) {
      final ringT = Curves.easeOutCubic.transform(progress / 0.65);
      final ringAlpha = (1.0 - ringT) * 0.65;
      final ringPaint = Paint()
        ..color = const Color(0xFFFB923C).withValues(alpha: ringAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (1.0 - ringT) * 4.0 + 1.0;
      canvas.drawCircle(
        center,
        size.width * (0.28 + ringT * 0.48),
        ringPaint,
      );
    }

    // 14 glowing ember particles bursting outward & drifting upward
    final rng = Random(seed * 97 + 5);
    const particleCount = 14;
    final ease = Curves.easeOutCubic.transform(progress);

    for (var i = 0; i < particleCount; i++) {
      final angle = (i / particleCount) * 2.0 * pi + (rng.nextDouble() - 0.5) * 0.4;
      final speed = size.width * (0.42 + rng.nextDouble() * 0.45);
      final dx = cos(angle) * speed * ease;
      // Bias slightly upward like real rising embers
      final dy = sin(angle) * speed * ease - size.height * 0.34 * progress;

      final pos = Offset(center.dx + dx, center.dy + dy);
      final alpha = (1.0 - Curves.easeIn.transform(progress)).clamp(0.0, 1.0);
      if (alpha <= 0.02) continue;

      final radius = (size.width * (0.042 + rng.nextDouble() * 0.032)) *
          (1.0 - progress * 0.55);

      final color = i % 3 == 0
          ? const Color(0xFFFEF08A)
          : (i % 3 == 1 ? const Color(0xFFFB923C) : const Color(0xFFEF4444));

      final glow = Paint()
        ..color = color.withValues(alpha: alpha * 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
      canvas.drawCircle(pos, radius * 1.8, glow);

      final core = Paint()..color = color.withValues(alpha: alpha * 0.95);
      canvas.drawCircle(pos, radius, core);
    }
  }

  @override
  bool shouldRepaint(covariant _ConsumeBurstPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.seed != seed;
  }
}

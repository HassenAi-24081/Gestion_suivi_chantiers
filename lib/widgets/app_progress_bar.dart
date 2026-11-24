import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Thin pill progress bar matching the reference design (replaces
/// build-track's ad-hoc `LinearProgressIndicator` usages).
class AppProgressBar extends StatelessWidget {
  final int value;
  // Nullable + résolus dans build() plutôt qu'en valeur par défaut de
  // paramètre : `AppColors.muted`/`AppColors.brand` sont maintenant des
  // getters dynamiques (voir app_colors.dart, fix mode sombre), donc ne
  // sont plus des expressions constantes — Dart interdit une valeur non
  // constante comme défaut de paramètre ("Constant evaluation error").
  final Color? trackColor;
  final Color? barColor;

  AppProgressBar({
    super.key,
    required this.value,
    this.trackColor,
    this.barColor,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0, 100);
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: 6,
        color: trackColor ?? AppColors.muted,
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: clamped / 100,
          child: Container(
            decoration: BoxDecoration(color: barColor ?? AppColors.brand, borderRadius: BorderRadius.circular(999)),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final double stroke;
  final Color track;
  final Color indicator;

  _RingPainter({required this.value, required this.stroke, required this.track, required this.indicator});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;

    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, trackPaint);

    final indicatorPaint = Paint()
      ..color = indicator
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    final sweep = 2 * math.pi * (value.clamp(0, 100) / 100);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      indicatorPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.indicator != indicator || oldDelegate.track != track;
}

/// Circular progress ring — used on hero/summary cards (splash, dashboard).
class ProgressRing extends StatelessWidget {
  final int value;
  final double size;
  final double stroke;
  final Color trackColor;
  final Color indicatorColor;
  final Widget? child;

  const ProgressRing({
    super.key,
    required this.value,
    this.size = 68,
    this.stroke = 7,
    this.trackColor = const Color(0x40FFFFFF),
    this.indicatorColor = Colors.white,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(value: value.toDouble(), stroke: stroke, track: trackColor, indicator: indicatorColor),
          ),
          if (child != null) child!,
        ],
      ),
    );
  }
}

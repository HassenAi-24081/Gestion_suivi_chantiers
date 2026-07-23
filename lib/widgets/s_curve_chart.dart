import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Courbe en S : avancement planifié (pointillés) vs avancement réel (plein).
class SCurveChart extends StatelessWidget {
  final List<double> planifie;
  final List<double> reel;

  const SCurveChart({super.key, required this.planifie, required this.reel});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: CustomPaint(
        painter: _SCurvePainter(planifie: planifie, reel: reel),
        child: Container(),
      ),
    );
  }
}

class _SCurvePainter extends CustomPainter {
  final List<double> planifie;
  final List<double> reel;

  _SCurvePainter({required this.planifie, required this.reel});

  Offset _point(Size size, int i, int n, double value) {
    final x = (i / (n - 1)) * size.width;
    final y = size.height - (value / 100) * size.height;
    return Offset(x, y);
  }

  void _drawSeries(Canvas canvas, Size size, List<double> series, Paint paint, {bool dashed = false}) {
    if (series.length < 2) return;
    final path = Path();
    for (int i = 0; i < series.length; i++) {
      final p = _point(size, i, series.length, series[i]);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    if (!dashed) {
      canvas.drawPath(path, paint);
      return;
    }
    // Ligne pointillée simple.
    const dashWidth = 6.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = distance + dashWidth;
        canvas.drawPath(metric.extractPath(distance, next.clamp(0, metric.length)), paint);
        distance = next + dashSpace;
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Grille horizontale (0/25/50/75/100%).
    final gridPaint = Paint()
      ..color = AppColors.divider
      ..strokeWidth = 1;
    for (int pct = 0; pct <= 100; pct += 25) {
      final y = size.height - (pct / 100) * size.height;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: '$pct%',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(2, y - 12));
    }

    _drawSeries(
      canvas,
      size,
      planifie,
      Paint()
        ..color = AppColors.textSecondary
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
      dashed: true,
    );
    _drawSeries(
      canvas,
      size,
      reel,
      Paint()
        ..color = AppColors.orange
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    // Point final réel.
    if (reel.isNotEmpty) {
      final p = _point(size, reel.length - 1, reel.length, reel.last);
      canvas.drawCircle(p, 4, Paint()..color = AppColors.orange);
    }
  }

  @override
  bool shouldRepaint(covariant _SCurvePainter oldDelegate) => true;
}

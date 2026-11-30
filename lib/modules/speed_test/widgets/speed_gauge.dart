import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';

/// Semi-circular gauge. [value] is mapped onto a log scale up to [max].
class SpeedGauge extends StatelessWidget {
  const SpeedGauge({super.key, required this.value, required this.unit, required this.caption, this.max = 500});

  final double? value;
  final String unit;
  final String caption;
  final double max;

  double get _fraction {
    final v = value;
    if (v == null || v <= 0) return 0;
    return (math.log(1 + v) / math.log(1 + max)).clamp(0, 1);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AspectRatio(
      aspectRatio: 1.6,
      child: CustomPaint(
        painter: _GaugePainter(_fraction),
        child: Align(
          alignment: const Alignment(0, 0.55),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value == null ? '--' : (value! >= 100 ? value!.round().toString() : value!.toStringAsFixed(1)),
                style: text.headlineMedium!.copyWith(fontSize: 44, height: 1),
              ),
              Text(unit, style: text.labelLarge!.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 4),
              Text(caption, style: text.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.fraction);

  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 14.0;
    final radius = math.min(size.width / 2, size.height) - stroke;
    final center = Offset(size.width / 2, size.height - stroke / 2 - 8);
    final rect = Rect.fromCircle(center: center, radius: radius);
    const start = math.pi * 0.9;
    const sweep = math.pi * 1.2;

    canvas.drawArc(
      rect,
      start,
      sweep,
      false,
      Paint()
        ..color = AppColors.paleTeal
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke,
    );
    if (fraction > 0) {
      canvas.drawArc(
        rect,
        start,
        sweep * fraction,
        false,
        Paint()
          ..shader = const SweepGradient(
            colors: [AppColors.teal, AppColors.navy],
            startAngle: start,
            endAngle: start + sweep,
          ).createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) => old.fraction != fraction;
}

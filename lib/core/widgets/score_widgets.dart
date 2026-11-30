import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../data/models/enums.dart';
import '../constants/rating_config.dart';

extension ScoreBandStyle on ScoreBand {
  Color get color => switch (this) {
    ScoreBand.good => AppColors.success,
    ScoreBand.fair => AppColors.warning,
    ScoreBand.poor => AppColors.error,
    ScoreBand.insufficient => AppColors.insufficient,
  };

  Color get softColor => switch (this) {
    ScoreBand.good => AppColors.successSoft,
    ScoreBand.fair => AppColors.warningSoft,
    ScoreBand.poor => AppColors.errorSoft,
    ScoreBand.insufficient => AppColors.insufficientSoft,
  };

  String get label => switch (this) {
    ScoreBand.good => 'Reliable',
    ScoreBand.fair => 'Fair',
    ScoreBand.poor => 'Poor',
    ScoreBand.insufficient => 'Not enough data',
  };
}

/// Compact square score, e.g. on list rows. Shows "--" when there is no score.
class ScoreBadge extends StatelessWidget {
  const ScoreBadge({super.key, required this.score, this.isSample = false, this.size = 52});

  final int? score;
  final bool isSample;
  final double size;

  @override
  Widget build(BuildContext context) {
    final band = RatingConfig.bandFor(score);
    final text = Theme.of(context).textTheme;
    return Semantics(
      label: score == null
          ? 'WiFi score: not enough data'
          : 'WiFi score $score out of 100${isSample ? ', sample data' : ''}',
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: band.softColor, borderRadius: AppRadius.mdRadius),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                score?.toString() ?? '--',
                style: text.titleLarge!.copyWith(color: score == null ? AppColors.textMuted : band.color, height: 1.1),
              ),
              Text(
                isSample && score != null ? 'SAMPLE' : '/100',
                style: text.labelSmall!.copyWith(
                  fontSize: 9,
                  color: isSample && score != null ? AppColors.sampleText : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Large circular score for dashboard headers.
class ScoreRing extends StatelessWidget {
  const ScoreRing({super.key, required this.score, this.size = 104});

  final int? score;
  final double size;

  @override
  Widget build(BuildContext context) {
    final band = RatingConfig.bandFor(score);
    final text = Theme.of(context).textTheme;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(fraction: (score ?? 0) / 100, color: band.color),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                score?.toString() ?? '--',
                style: text.headlineMedium!.copyWith(
                  color: score == null ? AppColors.textMuted : AppColors.navy,
                  fontSize: size * 0.3,
                  height: 1,
                ),
              ),
              const SizedBox(height: 2),
              Text('/ 100', style: text.labelSmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.fraction, required this.color});

  final double fraction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 9.0;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);
    final track = Paint()
      ..color = AppColors.insufficientSoft
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(arcRect, 0, 2 * math.pi, false, track);
    if (fraction <= 0) return;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas.drawArc(arcRect, -math.pi / 2, 2 * math.pi * fraction.clamp(0, 1), false, fill);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.fraction != fraction || old.color != color;
}

/// Confidence is always shown separately from the score.
class ConfidenceChip extends StatelessWidget {
  const ConfidenceChip({super.key, required this.level, this.dense = false});

  final ConfidenceLevel level;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final (bars, color) = switch (level) {
      ConfidenceLevel.high => (3, AppColors.teal),
      ConfidenceLevel.medium => (2, AppColors.teal),
      ConfidenceLevel.low => (1, AppColors.warning),
      ConfidenceLevel.insufficient => (0, AppColors.insufficient),
    };
    final text = Theme.of(context).textTheme.labelSmall!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Container(
            margin: const EdgeInsets.only(right: 2),
            width: 4,
            height: 6.0 + i * 3,
            decoration: BoxDecoration(
              color: i < bars ? color : AppColors.border,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            dense ? level.shortLabel : level.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// Marks values that come from the bundled sample dataset.
class SampleTag extends StatelessWidget {
  const SampleTag({super.key, this.label = 'SAMPLE'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: AppColors.sampleSoft, borderRadius: BorderRadius.circular(4)),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall!
            .copyWith(color: AppColors.sampleText, fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 0.5),
      ),
    );
  }
}
